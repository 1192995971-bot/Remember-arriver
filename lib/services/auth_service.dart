import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/user.dart';

/// 本地账号服务：登录页只提供微信授权登录。
///
/// 当前为「演示模式」：微信授权直接创建本地账号，不调用微信开放平台、不接服务端。
/// 后续接真实授权时只需替换 [signInWithWeChat] 的实现，上层界面与数据层无需改动。
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  static const String _sessionKey = 'local_session';

  /// 当前登录用户。null 表示未登录，界面会切到登录页。
  final ValueNotifier<AppUser?> currentUser = ValueNotifier<AppUser?>(null);

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString(_sessionKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        currentUser.value = AppUser.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (e) {
        debugPrint('恢复本地会话失败: $e');
        await _prefs.remove(_sessionKey);
      }
    }
  }

  /// 演示模式：模拟微信授权成功，生成一个固定的本地微信账号。
  /// 真实微信登录需要微信开放平台 SDK + 服务端换取 openid，见 README。
  Future<AppUser> signInWithWeChat() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final existing = currentUser.value;
    final user = AppUser(
      id: 'wx_local_demo',
      name: existing?.name ?? '微信用户',
      phone: null,
      provider: AuthProvider.wechat,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    await _save(user);
    return user;
  }

  Future<void> updateName(String name) async {
    final user = currentUser.value;
    if (user == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 16) {
      throw ArgumentError('昵称需为 1-16 个字符');
    }
    await _save(AppUser(
      id: user.id,
      name: trimmed,
      phone: user.phone,
      provider: user.provider,
      createdAt: user.createdAt,
    ));
  }

  Future<void> signOut() async {
    await _prefs.remove(_sessionKey);
    currentUser.value = null;
  }

  Future<void> _save(AppUser user) async {
    await _prefs.setString(_sessionKey, jsonEncode(user.toMap()));
    currentUser.value = user;
  }
}
