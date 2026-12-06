import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';
import '../data/models.dart';
import '../data/sms_parser.dart';
import 'auth_service.dart';
import 'notification_service.dart';
import 'sms_service.dart';

/// 全局仓库：负责短信入库、去重、轨迹更新、签收归档与偏好设置。
/// 包裹数据按本地登录账号隔离，切换账号后只看到当前账号的包裹。
class ParcelRepository {
  ParcelRepository._();
  static final instance = ParcelRepository._();

  final ValueNotifier<List<Parcel>> parcels = ValueNotifier<List<Parcel>>([]);
  final ValueNotifier<bool> autoImport = ValueNotifier<bool>(true);
  final ValueNotifier<bool> notifyEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> archiveOnSigned = ValueNotifier<bool>(true);

  late SharedPreferences _prefs;

  String? get _userId => AuthService.instance.currentUser.value?.id;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    autoImport.value = _prefs.getBool('auto_import') ?? true;
    notifyEnabled.value = _prefs.getBool('notify') ?? true;
    archiveOnSigned.value = _prefs.getBool('archive_on_signed') ?? true;

    // 登录/退出后自动刷新列表；旧库数据归到首次登录的账号。
    AuthService.instance.currentUser.addListener(_onAuthChanged);
    final uid = _userId;
    if (uid != null) {
      await DatabaseHelper.instance.claimLegacy(uid);
    }
    await refresh();

    SmsService.instance.onSms.listen((body) => ingestAll(body));

    // iOS：分享扩展 / 快捷指令自动化暂存的短信，全部取走。
    final shared = await SmsService.instance.consumeSharedTexts();
    for (final text in shared) {
      await ingestAll(text);
    }
  }

  void _onAuthChanged() {
    final uid = _userId;
    if (uid != null) {
      DatabaseHelper.instance.claimLegacy(uid);
    }
    refresh();
  }

  Future<void> refresh() async {
    final uid = _userId;
    if (uid == null) {
      parcels.value = <Parcel>[];
      return;
    }
    parcels.value = await DatabaseHelper.instance.getAll(
      userId: uid,
      includeArchived: true,
    );
  }

  Future<void> setAutoImport(bool value) async {
    autoImport.value = value;
    await _prefs.setBool('auto_import', value);
  }

  Future<void> setNotify(bool value) async {
    notifyEnabled.value = value;
    await _prefs.setBool('notify', value);
  }

  Future<void> setArchiveOnSigned(bool value) async {
    archiveOnSigned.value = value;
    await _prefs.setBool('archive_on_signed', value);
  }

  /// 解析一条短信并入库，返回第一个包裹（兼容旧调用）。
  Future<Parcel?> ingest(String body, {String? sender, DateTime? receivedAt}) async {
    final results = await ingestAll(body, sender: sender, receivedAt: receivedAt);
    return results.isEmpty ? null : results.first;
  }

  /// 解析一条短信并入库，支持一条短信里多个取件码 → 多个包裹。
  Future<List<Parcel>> ingestAll(
    String body, {
    String? sender,
    DateTime? receivedAt,
    bool force = false,
  }) async {
    // force：用户主动粘贴导入时忽略「自动识别」开关。
    final uid = _userId;
    if (uid == null || (!autoImport.value && !force)) return const [];

    final parsedList = SmsParser.parseAll(
      body,
      sender: sender,
      receivedAt: receivedAt,
    );
    if (parsedList.isEmpty) return const [];

    final results = <Parcel>[];
    for (final parsed in parsedList) {
      final result = await _persist(parsed, body, uid);
      if (result != null) results.add(result);
    }
    return results;
  }

  Future<Parcel?> _persist(ParsedSms parsed, String rawSms, String userId) async {
    final existing = await DatabaseHelper.instance.findByDedupKey(
      parsed.dedupKey,
      userId: userId,
    );
    final now = parsed.receivedAt;
    late Parcel result;

    if (existing == null) {
      result = Parcel(
        id: '${parsed.dedupKey}_${now.millisecondsSinceEpoch}',
        company: parsed.company,
        companyCode: parsed.companyCode,
        identifierType: parsed.identifierType,
        number: parsed.number,
        pickupCode: parsed.pickupCode,
        pickupLocation: parsed.pickupLocation,
        dedupKey: parsed.dedupKey,
        status: parsed.status,
        description: parsed.description,
        createdAt: now,
        updatedAt: now,
        events: SmsParser.buildTimeline(parsed),
        rawSms: rawSms,
      );
    } else {
      if (existing.rawSms == rawSms && existing.status == parsed.status) return null;
      final events = List<TrackingEvent>.from(existing.events);
      if (existing.status != parsed.status) {
        events.insert(
          0,
          TrackingEvent(
            title: parsed.status.label,
            detail: parsed.statusLine,
            time: _shortTime(now),
          ),
        );
      }
      result = existing.copyWith(
        company: parsed.company,
        companyCode: parsed.companyCode,
        identifierType: parsed.identifierType,
        number: parsed.number,
        pickupCode: parsed.pickupCode,
        pickupLocation: parsed.pickupLocation,
        dedupKey: parsed.dedupKey,
        status: parsed.status,
        description: parsed.description,
        updatedAt: now,
        events: events,
        rawSms: rawSms,
      );
    }

    await DatabaseHelper.instance.upsert(result, userId: userId);
    await refresh();

    if (notifyEnabled.value &&
        (result.status == ParcelStatus.delivering ||
            result.status == ParcelStatus.awaitingPickup ||
            result.status == ParcelStatus.signed)) {
      await NotificationService.instance.showParcelUpdate(
        company: result.company,
        status: result.status.label,
        detail: result.pickupCode != null
            ? '取件码 ${result.pickupCode} · ${result.description}'
            : result.description,
        payload: result.dedupKey,
      );
    }

    if (result.status == ParcelStatus.signed && archiveOnSigned.value) {
      await archive(result.id, notify: false);
    }
    return result;
  }

  /// 签收归档：只清理 App 数据库，绝不删除手机短信。
  Future<void> archive(String id, {bool notify = true}) async {
    final uid = _userId;
    if (uid == null) return;
    Parcel? target;
    for (final p in parcels.value) {
      if (p.id == id) {
        target = p;
        break;
      }
    }
    await DatabaseHelper.instance.archive(id, now: DateTime.now(), userId: uid);
    await refresh();
    if (notify && notifyEnabled.value && target != null) {
      await NotificationService.instance.showParcelUpdate(
        company: target.company,
        status: '已归档',
        detail: '${target.displayTitle} 已签收，已从 App 库归档（短信未删除）',
        payload: target.dedupKey,
      );
    }
  }

  Future<int> clearArchived() async {
    final uid = _userId;
    if (uid == null) return 0;
    final n = await DatabaseHelper.instance.clearArchived(userId: uid);
    await refresh();
    return n;
  }

  Future<int> countAll() async {
    final uid = _userId;
    if (uid == null) return 0;
    return DatabaseHelper.instance.countAll(userId: uid);
  }

  /// 首次安装后批量补录历史短信（需 Android READ_SMS 权限）。
  Future<int> importFromInbox() async {
    final messages = await SmsService.instance.queryRecent(limit: 200);
    var count = 0;
    for (final sms in messages) {
      final results = await ingestAll(sms);
      count += results.length;
    }
    return count;
  }

  /// 供原型/调试使用的演示数据，直接走真实解析链路。
  Future<void> seedDemoData() async {
    final now = DateTime.now();
    final demos = [
      '【顺丰速运】您的快件SF1378294056123正在派送，请保持电话畅通',
      '【中通快递】包裹已到小董新南四街五羊本田路口弯进来，请凭1-4-30047领取。',
      '【京东物流】您的订单JDVA2938475612正在配送，预计14:00前送达',
      '【圆通速递】您的快件YT9384756201934已从广州白云集散点发出，运输中',
    ];
    for (var i = 0; i < demos.length; i++) {
      await ingest(demos[i], receivedAt: now.subtract(Duration(hours: i * 3)));
    }
  }

  String _shortTime(DateTime dt) =>
      '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
