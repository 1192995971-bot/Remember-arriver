import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 登录方式。两种都是本地演示实现，不依赖服务端。
enum AuthProvider { phone, wechat }

extension AuthProviderX on AuthProvider {
  String get label => switch (this) {
        AuthProvider.phone => '手机号登录',
        AuthProvider.wechat => '微信登录',
      };

  static AuthProvider fromString(String value) => switch (value) {
        'wechat' => AuthProvider.wechat,
        _ => AuthProvider.phone,
      };
}

/// 本地账号。真实系统中 id 应来自服务端，这里用本地微信标识生成；
/// phone 字段仅用于兼容早期版本的本地会话，新登录只走微信。
class AppUser {
  final String id;
  final String name;
  final String? phone;
  final AuthProvider provider;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.name,
    this.phone,
    required this.provider,
    required this.createdAt,
  });

  String get avatarText {
    if (name.isEmpty) return '别';
    return name.characters.first.toUpperCase();
  }

  /// 列表/个人中心展示的账号标识。
  String get accountLabel {
    if (phone != null && phone!.isNotEmpty) {
      final tail = phone!.length >= 4 ? phone!.substring(phone!.length - 4) : phone!;
      return '手机 ****$tail';
    }
    return '微信账号 · 本地演示';
  }

  Color get avatarColor => provider == AuthProvider.wechat
      ? const Color(0xFF07C160)
      : AppColors.green;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone ?? '',
        'provider': provider.name,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        name: map['name'] as String? ?? '别忘拿用户',
        phone: (map['phone'] as String?)?.isEmpty ?? true ? null : map['phone'] as String,
        provider: AuthProviderX.fromString(map['provider'] as String? ?? 'phone'),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
}
