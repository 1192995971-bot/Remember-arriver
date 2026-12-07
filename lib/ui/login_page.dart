import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';

/// 登录页：只保留微信授权登录。
/// 当前为本地演示授权，不调用微信 SDK、不连接服务端。
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _agreed = false;
  bool _loading = false;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _submitWeChat() async {
    if (!_agreed) {
      _toast('请先阅读并同意用户协议与隐私政策');
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.signInWithWeChat();
    } catch (e) {
      _toast('微信登录失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showAgreement(String title) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(
            title == '用户协议'
                ? '别忘拿是一款本地优先的快递整理工具。你使用本 App 即表示同意：仅将快递短信内容用于本机解析与展示；不利用本 App 从事违法活动。当前版本只支持微信授权登录，且为本地演示实现，不连接服务器。'
                : '隐私政策\n\n1. 数据去向：包裹记录、取件码、短信原文只保存在你的设备本地 SQLite 中，不上传服务器。\n\n2. 权限范围：Android 端仅在授权后读取短信用于识别快递；iOS 端通过快捷指令或分享获取你主动提供的短信文本。\n\n3. 短信安全：App 永远不会删除、修改或发送你的短信。\n\n4. 账号信息：当前为本地微信演示授权，账号仅存于本机偏好设置，可随时退出并清除。',
            style: const TextStyle(fontSize: 13, height: 1.8, color: AppColors.ink2),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned(
            top: -110,
            right: -90,
            child: Container(
              width: 290,
              height: 290,
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: -130,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(28, 46, 28, bottom + 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Transform.translate(
                    offset: const Offset(0, 10),
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.circular(21),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.green.withOpacity(0.24),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          '别',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '欢迎回来',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '用微信登录，包裹记录只属于你自己。',
                    style: TextStyle(fontSize: 13, color: AppColors.ink2),
                  ),
                  const SizedBox(height: 34),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: const Color(0xFF07C160),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.chat_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 11),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '微信授权登录',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  '唯一登录方式 · 本地演示授权',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.line),
                        const SizedBox(height: 14),
                        const _Benefit(Icons.lock_outline_rounded, '数据仅存本机，不上传服务器'),
                        SizedBox(height: 10),
                        const _Benefit(Icons.sms_outlined, '快递短信自动识别并整理'),
                        SizedBox(height: 10),
                        const _Benefit(Icons.archive_outlined, '签收只归档 App 记录，不删短信'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _agreed,
                          onChanged: (v) => setState(() => _agreed = v ?? false),
                          activeColor: AppColors.green,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(fontSize: 11, color: AppColors.ink2),
                            children: [
                              const TextSpan(text: '我已阅读并同意'),
                              TextSpan(
                                text: '《用户协议》',
                                style: const TextStyle(color: AppColors.green),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _showAgreement('用户协议'),
                              ),
                              const TextSpan(text: '与'),
                              TextSpan(
                                text: '《隐私政策》',
                                style: const TextStyle(color: AppColors.green),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _showAgreement('隐私政策'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submitWeChat,
                      icon: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.chat_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      label: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              '微信一键登录',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF07C160),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            const Color(0xFF07C160).withOpacity(0.55),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Center(
                    child: Text(
                      '数据仅存本机 · 不上传服务器 · 不删除短信',
                      style: TextStyle(fontSize: 10, color: AppColors.hint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Benefit(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.green2),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.ink2),
          ),
        ),
      ],
    );
  }
}
