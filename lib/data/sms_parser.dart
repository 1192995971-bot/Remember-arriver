import 'models.dart';

/// 快递公司识别规则。顺序即优先级，越具体的放越前面。
class CourierRule {
  final String name;
  final String code;
  final List<String> keywords;
  final RegExp pattern;

  /// 驿站 / 快递柜等代收渠道。真实快递公司被提及时优先级更高。
  final bool isStation;

  const CourierRule({
    required this.name,
    required this.code,
    required this.keywords,
    required this.pattern,
    this.isStation = false,
  });
}

// RegExp() 不是 const 构造函数，因此这里用 final 而非 const。
final List<CourierRule> courierRules = [
  // ---------- 真实快递公司：正文里被提及时优先采用 ----------
  CourierRule(
    name: '顺丰速运',
    code: 'SF',
    keywords: ['顺丰', 'sf express'],
    pattern: RegExp(r'SF\d{12,15}', caseSensitive: false),
  ),
  CourierRule(
    name: '京东物流',
    code: 'JD',
    keywords: ['京东物流', '京东快递', '京东配送'],
    pattern: RegExp(r'JD[A-Z0-9]{10,18}', caseSensitive: false),
  ),
  CourierRule(
    name: 'EMS',
    code: 'EMS',
    keywords: ['ems', '中国邮政', '邮政速递', '邮政'],
    // 兼容 EM277477401CS（2+9+2）与 EJ7820812345（2+10）两种邮政单号。
    pattern: RegExp(r'[A-Z]{2}\d{9,10}[A-Z]{0,2}', caseSensitive: false),
  ),
  CourierRule(
    name: '极兔速递',
    code: 'JT',
    keywords: ['极兔', 'j&t'],
    pattern: RegExp(r'JT\d{10,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '德邦快递',
    code: 'DB',
    keywords: ['德邦'],
    pattern: RegExp(r'DPK\d{10,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '圆通速递',
    code: 'YT',
    keywords: ['圆通', 'yto'],
    pattern: RegExp(r'YT\d{12,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '申通快递',
    code: 'ST',
    keywords: ['申通', 'sto'],
    pattern: RegExp(r'ST\d{12,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '韵达快递',
    code: 'YD',
    keywords: ['韵达', 'yunda'],
    pattern: RegExp(r'YD\d{12,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '中通快递',
    code: 'ZT',
    keywords: ['中通', 'zto'],
    pattern: RegExp(r'\d{12,15}'),
  ),
  CourierRule(
    name: '百世快递',
    code: 'BS',
    keywords: ['百世', '百世汇通'],
    pattern: RegExp(r'BS\d{10,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '丹鸟快递',
    code: 'DN',
    keywords: ['丹鸟'],
    pattern: RegExp(r'DN\d{10,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '天天快递',
    code: 'TT',
    keywords: ['天天快递'],
    pattern: RegExp(r'TT\d{10,16}', caseSensitive: false),
  ),
  CourierRule(
    name: '宅急送',
    code: 'ZJS',
    keywords: ['宅急送'],
    pattern: RegExp(r'ZJS\d{10,16}', caseSensitive: false),
  ),

  // ---------- 代收渠道：只有找不到真实快递公司时才使用 ----------
  CourierRule(
    name: '菜鸟驿站',
    code: 'CN',
    keywords: ['菜鸟驿站', '菜鸟裹裹', '菜鸟'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
  CourierRule(
    name: '丰巢',
    code: 'FC',
    keywords: ['丰巢', 'fcbox'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
  CourierRule(
    name: '速递易',
    code: 'SDY',
    keywords: ['速递易'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
  CourierRule(
    name: '快递超市',
    code: 'KJCS',
    keywords: ['快递超市', '兔喜', '多多代收点', '代收点'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
  CourierRule(
    name: '妈妈驿站',
    code: 'MMYZ',
    keywords: ['妈妈驿站'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
  CourierRule(
    name: '驿站',
    code: 'YZ',
    keywords: ['驿站', '驿收发', '欢猫驿站'],
    pattern: RegExp(r'^\b$'),
    isStation: true,
  ),
];

final genericCourierRule = CourierRule(
  name: '其他快递',
  code: 'OTHER',
  keywords: [],
  pattern: RegExp(r'^\b$'),
);

const List<String> courierSenseWords = [
  '快递', '快件', '包裹', '运单', '单号', '派送', '签收',
  '揽收', '寄递', '到件', '领取', '取件', '提货', '驿站', '取货',
];

/// 营销 / 非物流通知。没有单号也没有取件码时直接忽略。
const List<String> marketingWords = [
  '累计收件超', '为您寄', '抽中', '核销码', '优惠券', '积分兑换', '活动已结束',
];

const List<String> signedWords = [
  '已签收', '签收成功', '本人签收', '已妥投', '妥投', '已取件', '取件成功',
  '已领取', '派送完成', '投递完成', '已送达',
];

/// 真正的异常，优先于「待取件」判断。
const List<String> strongExceptionWords = [
  '派送失败', '异常', '破损', '丢失', '联系不上收件人', '地址不详', '无法派送', '快件遗失',
];

/// 超时、退回类提醒不是异常，仍然算待取件。
const List<String> weakExceptionWords = ['退回', '延误', '延迟', '滞留'];

const List<String> deliveringWords = [
  '正在派送', '派送中', '派件中', '正在配送', '即将送达', '快递员', '配送员', '安排派送',
];
const List<String> pickedUpWords = ['已揽收', '已收取', '已收件', '揽收成功'];
const List<String> transitWords = [
  '运输中', '已发出', '到达', '转运', '在途', '已装车', '离开', '已发车',
];

/// 表示「件已到某个点、等用户去拿」的信号。注意：单纯的「已到达转运中心」不算。
const List<String> softPickupSignals = [
  '代签收保管', '代签收', '代收', '已放在', '已存放', '放至',
  '待取', '未取', '请凭', '凭码', '取件码', '取货码', '提货码', '提取码',
  '验证码', '请及时取', '请尽快取', '尽快领取', '及时领取', '请速取', '速来取',
  '超时未取', '即将超过', '逾期', '自提', '扫码取', '及时取出',
];

/// 注意不要把「已到 / 到站」单独放在这里：快件到达转运中心并不等于待取件。
/// 那种情况由 _detectStatus 里的 arrivedButPickup 结合取件动作判断。
const List<String> pickupWords = [
  '请凭', '领取', '取件', '自提', '提货', '待取件',
  '取货', '未取', '超时', '代收',
];

class ParsedSms {
  final String company;
  final String companyCode;
  final IdentifierType identifierType;
  final String number;
  final String? pickupCode;
  final String? pickupLocation;
  final String dedupKey;
  final String description;
  final String statusLine;
  final ParcelStatus status;
  final DateTime receivedAt;

  const ParsedSms({
    required this.company,
    required this.companyCode,
    required this.identifierType,
    required this.number,
    required this.pickupCode,
    required this.pickupLocation,
    required this.dedupKey,
    required this.description,
    required this.statusLine,
    required this.status,
    required this.receivedAt,
  });
}

class SmsParser {
  SmsParser._();

  /// 解析一条短信，只返回第一个包裹。需要支持一条短信多件时请用 [parseAll]。
  static ParsedSms? parse(String body, {DateTime? receivedAt, String? sender}) {
    final all = parseAll(body, receivedAt: receivedAt, sender: sender);
    return all.isEmpty ? null : all.first;
  }

  /// 解析一条短信，返回其中所有包裹。
  ///
  /// 支持两类真实短信：
  /// 1. 带运单号的状态短信：SF123... 已揽收 / 正在派送
  /// 2. 只有取件码和地址的到站短信：
  ///    【中通快递】包裹已到小董新南四街五羊本田路口弯进来，请凭1-4-30047领取。
  /// 3. 一条短信多个取件码（驿站常见）：取货码20756、67985 → 拆成两个包裹。
  static List<ParsedSms> parseAll(
    String body, {
    DateTime? receivedAt,
    String? sender,
  }) {
    if (body.trim().isEmpty) return const [];
    final text = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    final lower = text.toLowerCase();

    final brandTag = RegExp(r'[【\[]([^】\]]{2,16})[】\]]').firstMatch(text)?.group(1);
    final hasSense = courierSenseWords.any((w) => text.contains(w)) || brandTag != null;
    if (!hasSense) return const [];

    final explicitTracking = _extractLabeledTracking(text);
    final codes = _extractPickupCodes(text);
    final location = _extractLocation(text);
    final hasPickupSignal = codes.isNotEmpty ||
        softPickupSignals.any((w) => text.contains(w)) ||
        pickupWords.any((w) => text.contains(w)) ||
        _hasPickupInstruction(text);

    if (marketingWords.any((w) => text.contains(w)) &&
        explicitTracking == null &&
        codes.isEmpty) {
      return const [];
    }

    final rule = _detectRule(text, lower, brandTag, sender) ??
        ((explicitTracking != null || codes.isNotEmpty || (location != null && hasPickupSignal))
            ? genericCourierRule
            : null);
    if (rule == null) return const [];

    final tracking = explicitTracking ?? _extractTrackingNumber(text, rule);
    final received = receivedAt ?? DateTime.now();
    final status = _detectStatus(
      text,
      hasPickupCode: codes.isNotEmpty,
      hasLocation: location != null,
      hasPickupSignal: hasPickupSignal,
    );

    // 一条短信里多个取件码：按码拆成独立包裹，各自独立去重。
    if (tracking == null && codes.length > 1) {
      return codes
          .map((code) => _build(
                rule: rule,
                identifierType: IdentifierType.pickupCode,
                number: code,
                pickupCode: code,
                pickupLocation: location,
                dedupKey: 'P:${rule.code}:$code',
                text: text,
                status: status,
                received: received,
              ))
          .toList();
    }

    final IdentifierType identifierType;
    final String number;
    final String dedupKey;
    if (tracking != null) {
      identifierType = IdentifierType.tracking;
      number = tracking;
      dedupKey = 'T:$tracking';
    } else if (codes.isNotEmpty) {
      identifierType = IdentifierType.pickupCode;
      number = codes.first;
      dedupKey = 'P:${rule.code}:${codes.first}';
    } else {
      identifierType = IdentifierType.fingerprint;
      final hash = _fingerprint(lower);
      // 指纹为 8 位十六进制，展示用的 number 取前 8 位即可，避免越界。
      number = hash.length >= 12 ? hash.substring(0, 12) : hash;
      dedupKey = 'F:$hash';
    }

    return [
      _build(
        rule: rule,
        identifierType: identifierType,
        number: number,
        pickupCode: codes.isEmpty ? null : codes.first,
        pickupLocation: location,
        dedupKey: dedupKey,
        text: text,
        status: status,
        received: received,
      ),
    ];
  }

  static ParsedSms _build({
    required CourierRule rule,
    required IdentifierType identifierType,
    required String number,
    required String? pickupCode,
    required String? pickupLocation,
    required String dedupKey,
    required String text,
    required ParcelStatus status,
    required DateTime received,
  }) {
    return ParsedSms(
      company: rule.name,
      companyCode: rule.code,
      identifierType: identifierType,
      number: number,
      pickupCode: pickupCode,
      pickupLocation: pickupLocation,
      dedupKey: dedupKey,
      description: _cleanDescription(text),
      statusLine: _buildStatusLine(
        status: status,
        text: text,
        pickupCode: pickupCode,
        location: pickupLocation,
      ),
      status: status,
      receivedAt: received,
    );
  }

  /// 真实快递公司优先于驿站品牌：
  /// 【菜鸟驿站】您的中通包裹... → 中通快递；【丰巢】取邮政包裹 → EMS。
  static CourierRule? _detectRule(
    String text,
    String lower,
    String? brandTag,
    String? sender,
  ) {
    for (final r in courierRules) {
      if (r.isStation) continue;
      if (r.keywords.any((k) => lower.contains(k.toLowerCase()))) return r;
    }

    if (brandTag != null) {
      final tag = brandTag.toLowerCase();
      for (final r in courierRules) {
        if (r.keywords.any((k) => tag.contains(k.toLowerCase()))) return r;
      }
    }

    for (final r in courierRules) {
      if (!r.isStation) continue;
      if (r.keywords.any((k) => lower.contains(k.toLowerCase()))) return r;
    }

    for (final r in courierRules) {
      if (sender == null || r.code.length <= 2) continue;
      if (sender.toLowerCase().contains(r.code.toLowerCase())) return r;
    }
    return null;
  }

  /// 显式写出的单号：运单号 / 快递单号 / 快件编号 / 编号 等。
  /// 兼容 YT123456、快件编号102 这类短单号；「运单后六位」「订单号」不算。
  static final _labeledTrackingPattern = RegExp(
    r'(?:运单号|快递单号|物流单号|运单编号|快件编号|快递编号|(?<![订寄])单号|编号)\s*[:：为是]{0,2}\s*([A-Za-z0-9]{3,24})',
  );

  static String? _extractLabeledTracking(String text) {
    final match = _labeledTrackingPattern.firstMatch(text);
    if (match == null) return null;
    final value = match.group(1)?.toUpperCase();
    if (value == null || value.length < 3) return null;
    if (_isPhoneLike(value)) return null;
    return value;
  }

  /// 公司专属正则优先，其次从文本里找长数字串。手机号 / 取件码不算单号。
  static String? _extractTrackingNumber(String text, CourierRule rule) {
    final specific = rule.pattern.firstMatch(text);
    if (specific != null) {
      final value = specific.group(0)?.toUpperCase();
      if (value != null && !_isPhoneLike(value)) return value;
    }

    final candidates = RegExp(r'[A-Za-z0-9]{10,22}').allMatches(text);
    for (final m in candidates) {
      final c = m.group(0)!;
      final digits = c.codeUnits.where((u) => u >= 48 && u <= 57).length;
      if (digits < 9) continue;
      if (_isPhoneLike(c)) continue;

      final before = text.substring(0, m.start);
      if (RegExp(
              r'(?:取件码|取货码|提货码|提取码|验证码|货码|取件号|编码|凭)\s*[:：为是]{0,2}\s*[『「\[【]?\s*$')
          .hasMatch(before)) {
        continue;
      }
      // 紧跟在「详询 / 客服电话 / 联系」等语境后的号码是联系电话，不是运单号。
      if (_contactContextPattern.hasMatch(before)) continue;
      final after = text.substring(m.end);
      if (RegExp(r'^\s*[』」\]】]?\s*(?:领取|取件|取货|提取|提货|取)').hasMatch(after) &&
          RegExp(r'(?:凭|取件码|取货码|提货码|提取码|验证码)[^，,。；;]{0,10}$')
              .hasMatch(before)) {
        continue;
      }
      return c.toUpperCase();
    }
    return null;
  }

  static bool _isPhoneLike(String value) {
    if (RegExp(r'^1\d{9,10}$').hasMatch(value)) return true;
    if (RegExp(r'^[48]00\d{7}$').hasMatch(value)) return true;
    if (RegExp(r'^0\d{2,3}\d{7,8}$').hasMatch(value)) return true;
    return false;
  }

  /// 候选数字出现在客服 / 联系电话语境时，一定不是运单号。
  static final _contactContextPattern = RegExp(
    r'(?:详询|咨询|客服|电话|联系|热线|致电|拨打|Tel|tel|TEL)[^0-9A-Za-z]{0,6}$',
  );

  static final _codeToken = RegExp(r'[A-Za-z0-9]+(?:[-—_－][A-Za-z0-9]+)*');

  /// 取件码常见形态：
  /// 1-4-30047 / A1-2345 / 取件码：3821 / 取件码『57276710』 /
  /// 凭300173到XX取 / 取货码20756、67985（多件）
  static final _labeledCodePattern = RegExp(
    r'(?:取件验证码|取件码|取货码|提货码|提取码|领取码|验证码|货码|取件号)\s*[:：为是]{0,2}\s*[『「\[【]?\s*([A-Za-z0-9]+(?:[-—_－][A-Za-z0-9]+)*)',
  );
  static final _pingCodePattern = RegExp(
    r'凭\s*([A-Za-z0-9]+(?:[-—_－][A-Za-z0-9]+)*)\s*(?:领取|取件|提取|提货|取货|取|到|至)',
  );
  static final List<RegExp> _bareCodePatterns = [
    // 1-4-30047 / 5-7-155 / 13-2-5692
    RegExp(r'([A-Za-z]?\d{1,3}-\d{1,3}-\d{3,6})'),
    // A1-2345 / B2-1108（驿站模板常见的两位分区码）
    RegExp(r'([A-Za-z]\d{1,2}-\d{3,6})'),
  ];

  static List<String> _extractPickupCodes(String text) {
    final result = <String>[];

    void add(String? raw) {
      if (raw == null) return;
      final code = raw
          .replaceAll(RegExp(r'[—_－]'), '-')
          .replaceAll(RegExp(r'[^A-Za-z0-9-]'), '')
          .toUpperCase();
      if (code.length < 3) return;
      if (!code.contains(RegExp(r'\d'))) return;
      if (_isPhoneLike(code)) return;
      if (!result.contains(code)) result.add(code);
    }

    for (final match in _labeledCodePattern.allMatches(text)) {
      add(match.group(1));
      // 同一条短信里用顿号/逗号列出的多个取件码。
      var rest = text
          .substring(match.end)
          .replaceFirst(RegExp(r'^[』」\]】]\s*'), '');
      while (RegExp(r'^\s*[、,，/]\s*').hasMatch(rest)) {
        rest = rest.replaceFirst(RegExp(r'^\s*[、,，/]\s*'), '');
        final next = _codeToken.firstMatch(rest);
        if (next == null) break;
        add(next.group(0));
        rest = rest.substring(next.end);
      }
    }

    if (result.isEmpty) {
      for (final match in _pingCodePattern.allMatches(text)) {
        add(match.group(1));
      }
    }
    if (result.isEmpty) {
      for (final pattern in _bareCodePatterns) {
        for (final match in pattern.allMatches(text)) {
          add(match.group(1));
        }
      }
    }
    return result;
  }

  /// 从「包裹已到XXX，请凭……」/「至XXX快递柜取件」中提取地址。
  static final List<RegExp> _locationPatterns = [
    RegExp(
      r'包裹(?:已经|已)?(?:到|到达|抵达|送至|放至|放在|到站)\s*[:：为]?\s*([^，,。；;！!\n]{2,60}(?:[，,](?!请|凭|电|详|联|如)[^，,。；;！!\n]{1,40})?)',
    ),
    RegExp(
      r'(?:取件地点|自提点|提货点|取件地址|驿站|网点|地址|位于)\s*[:：为]?\s*([^，,。；;！!\n]{2,60})',
    ),
    RegExp(
      r'(?:请|请您)?(?:前往|到|至)\s*([^，,。；;！!\n]{2,60})(?:领取|取件|取货|自提|及时取出)',
    ),
    RegExp(
      r'(?:至|到)\s*([^，,。；;！!\n]{2,60}?)(?:取|领取|取件|取货|自提|及时取出)',
    ),
    RegExp(r'(?:已)?(?:存放|放)在\s*([^，,。；;！!\n]{2,60})'),
  ];

  static String? _extractLocation(String text) {
    for (final pattern in _locationPatterns) {
      final match = pattern.firstMatch(text);
      if (match == null) continue;
      // 先用一个 final 非空变量承接，避免在循环体中重新赋值时丢失类型提升。
      final raw = match.group(1)?.trim();
      if (raw == null || raw.length < 3) continue;
      if (['领取', '取件', '请凭', '提货', '取货', '及时', '尽快', '前']
          .any(raw.startsWith)) {
        continue;
      }
      var location = raw.replaceAll(RegExp(r'[【】\[\]]'), '').trim();
      while (RegExp(r'(?:尽快|及时|马上|请|即可|前)$').hasMatch(location)) {
        location = location.replaceFirst(RegExp(r'(?:尽快|及时|马上|请|即可|前)$'), '').trim();
      }
      if (location.length > 60) location = location.substring(0, 60);
      if (location.length >= 3) return location;
    }
    return null;
  }

  static bool _hasPickupInstruction(String text) => RegExp(
        r'(?:请|请您)?(?:到|前往|至)[^，,。；;]{0,60}(?:领取|取件|取货|自提|取包裹|取快递|扫码取)',
      ).hasMatch(text);

  static ParcelStatus _detectStatus(
    String text, {
    required bool hasPickupCode,
    required bool hasLocation,
    required bool hasPickupSignal,
  }) {
    if (strongExceptionWords.any((w) => text.contains(w))) return ParcelStatus.exception;

    final arrivedButPickup = (text.contains('已到达') ||
            text.contains('已到') ||
            text.contains('到站')) &&
        (text.contains('取货') ||
            text.contains('领取') ||
            text.contains('取件') ||
            text.contains('自提') ||
            _hasPickupInstruction(text));

    if (hasPickupSignal || arrivedButPickup) return ParcelStatus.awaitingPickup;
    if (signedWords.any((w) => text.contains(w))) return ParcelStatus.signed;
    if (deliveringWords.any((w) => text.contains(w))) return ParcelStatus.delivering;
    if (pickedUpWords.any((w) => text.contains(w))) return ParcelStatus.pickedUp;
    if (weakExceptionWords.any((w) => text.contains(w))) return ParcelStatus.exception;
    if (transitWords.any((w) => text.contains(w)) || hasLocation) return ParcelStatus.transit;
    return ParcelStatus.transit;
  }

  static String _buildStatusLine({
    required ParcelStatus status,
    required String text,
    required String? pickupCode,
    required String? location,
  }) {
    if (status == ParcelStatus.awaitingPickup) {
      final buffer = StringBuffer();
      if (pickupCode != null) {
        buffer.write('请凭取件码 $pickupCode 领取');
      } else {
        buffer.write('请尽快取件');
      }
      if (location != null && location.isNotEmpty) buffer.write(' · $location');
      return buffer.toString();
    }

    final words = switch (status) {
      ParcelStatus.signed => signedWords,
      ParcelStatus.exception => [...strongExceptionWords, ...weakExceptionWords],
      ParcelStatus.delivering => deliveringWords,
      ParcelStatus.pickedUp => pickedUpWords,
      ParcelStatus.transit => transitWords,
      ParcelStatus.awaitingPickup => const <String>[],
    };
    for (final word in words) {
      final idx = text.indexOf(word);
      if (idx == -1) continue;
      final start = idx > 14 ? idx - 14 : 0;
      final end = (idx + word.length + 24 < text.length)
          ? idx + word.length + 24
          : text.length;
      return text.substring(start, end).trim();
    }
    return status.label;
  }

  static String _cleanDescription(String text) {
    var cleaned = text.replaceAll(RegExp(r'【[^】]*】'), '').trim();
    if (cleaned.length > 100) cleaned = '${cleaned.substring(0, 100)}…';
    return cleaned;
  }

  /// 无单号无取件码时，用正文内容生成稳定指纹（FNV-1a）。
  static String _fingerprint(String text) {
    var hash = 0x811C9DC5;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// 根据状态生成完整时间轴（未来节点置灰）。
  static List<TrackingEvent> buildTimeline(ParsedSms parsed) {
    final time = _formatTime(parsed.receivedAt);
    final stages = parsed.identifierType == IdentifierType.pickupCode
        ? [
            ParcelStatus.signed,
            ParcelStatus.awaitingPickup,
            ParcelStatus.transit,
            ParcelStatus.pickedUp,
          ]
        : [
            ParcelStatus.signed,
            ParcelStatus.awaitingPickup,
            ParcelStatus.delivering,
            ParcelStatus.transit,
            ParcelStatus.pickedUp,
          ];

    final currentIndex = stages.indexOf(parsed.status);
    final safeIndex = currentIndex < 0 ? stages.length - 1 : currentIndex;

    return stages.asMap().entries.map((entry) {
      final status = entry.value;
      final index = entry.key;
      if (index < safeIndex) {
        return TrackingEvent(
          title: status.label,
          detail: '等待更新',
          time: '待更新',
          isFuture: true,
        );
      }
      if (index > safeIndex) {
        return TrackingEvent(title: status.label, detail: '已完成', time: '较早');
      }
      final detail = status == ParcelStatus.awaitingPickup &&
              parsed.pickupCode != null
          ? '请凭 ${parsed.pickupCode} 到${parsed.pickupLocation ?? '网点'}领取'
          : parsed.statusLine;
      return TrackingEvent(title: status.label, detail: detail, time: time);
    }).toList();
  }

  static String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.month}月${dt.day}日 $h:$m';
  }
}
