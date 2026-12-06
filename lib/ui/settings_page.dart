import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/user.dart';
import '../services/auth_service.dart';
import '../services/parcel_repository.dart';
import '../services/sms_service.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _editName(BuildContext context, AppUser? user) {
    if (user == null) return;
    final controller = TextEditingController(text: user.name);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(
          controller: controller,
          maxLength: 16,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '输入 1-16 个字符',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await AuthService.instance.updateName(controller.text);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('ArgumentError: ', ''),
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('退出登录？'),
        content: const Text(
          '包裹记录仍保留在本机，下次用同一账号登录即可看到。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              await AuthService.instance.signOut();
            },
            child: const Text('退出'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ParcelRepository.instance;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 116),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '我的',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<AppUser?>(
              valueListenable: AuthService.instance.currentUser,
              builder: (context, user, _) => Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: user?.avatarColor.withOpacity(0.14) ?? AppColors.greenSoft,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Center(
                        child: Text(
                          user?.avatarText ?? '别',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: user?.avatarColor ?? AppColors.green,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? '未登录',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user?.accountLabel ?? '数据仅存本机',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _editName(context, user),
                      child: const Text(
                        '编辑',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.green2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const _GroupTitle('偏好设置'),
            _Group(
              children: [
                _ToggleRow(
                  icon: Icons.notifications_none_rounded,
                  title: '派送 / 签收提醒',
                  subtitle: '状态更新时发送本地通知',
                  notifier: repo.notifyEnabled,
                  onChanged: repo.setNotify,
                ),
                _ToggleRow(
                  icon: Icons.sms_outlined,
                  title: '自动识别快递短信',
                  subtitle: 'Android 自动监听，iOS 快捷指令 / 粘贴导入',
                  notifier: repo.autoImport,
                  onChanged: repo.setAutoImport,
                ),
                _ToggleRow(
                  icon: Icons.archive_outlined,
                  title: '签收后自动归档',
                  subtitle: '仅清理 App 内记录，不删除手机短信',
                  notifier: repo.archiveOnSigned,
                  onChanged: repo.setArchiveOnSigned,
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _GroupTitle('短信接入'),
            _Group(
              children: [
                _ActionRow(
                  icon: Icons.android_rounded,
                  title: 'Android 短信权限',
                  subtitle: '用于自动监听快递短信',
                  action: '授权',
                  onTap: () async {
                    final ok = await SmsService.instance.requestPermission();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? '短信权限已授权' : '未获得短信权限')),
                      );
                    }
                  },
                ),
                _ActionRow(
                  icon: Icons.bolt_outlined,
                  title: 'iOS 自动导入（推荐）',
                  subtitle: '快捷指令「信息」自动化，设置一次即可',
                  action: '设置',
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('一次设置，后续自动入库'),
                      content: const SingleChildScrollView(
                        child: Text(
                          '1. 打开「快捷指令」App →「自动化」→ 新建自动化\n'
                          '2. 触发条件选「信息」，条件填「信息包含：快递」\n'
                          '   （可再加一条包含「取件」的自动化）\n'
                          '3. 运行方式选「立即运行」，关闭「运行前询问」\n'
                          '4. 个人免费版：对「快捷指令输入」做「URL 编码」，\n'
                          '   拼接 biewangna://import?text= 后「打开 URL」\n'
                          '   完整签名版：添加动作 → 搜索「别忘拿」→「导入快递短信」\n\n'
                          '详细配置见仓库 IOS_PERSONAL_INSTALL.md。iOS 不开放短信读取权限，快捷指令是苹果官方支持的自动化通道。',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('知道了'),
                        ),
                      ],
                    ),
                  ),
                ),
                _ActionRow(
                  icon: Icons.content_paste_rounded,
                  title: 'iOS 粘贴导入',
                  subtitle: '复制短信全文 → 首页「导入短信」→ 粘贴导入',
                  action: '说明',
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('手动导入'),
                      content: const Text(
                        '复制快递短信全文，回到首页点「导入短信」→「粘贴导入」，App 会自动识别取件码或运单号并入库，重复导入会去重。个人免费版无需分享扩展即可使用。',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('知道了'),
                        ),
                      ],
                    ),
                  ),
                ),
                _ActionRow(
                  icon: Icons.download_outlined,
                  title: '从收件箱批量补录',
                  subtitle: '读取最近的快递短信并解析',
                  action: '开始',
                  onTap: () async {
                    final granted = await SmsService.instance.requestPermission();
                    if (!granted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('需要短信读取权限')),
                      );
                      return;
                    }
                    final count = await repo.importFromInbox();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            count == 0 ? '没有发现新的快递短信' : '已补录 $count 个包裹',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _GroupTitle('数据管理'),
            _Group(
              children: [
                _ActionRow(
                  icon: Icons.auto_awesome_outlined,
                  title: '载入演示数据',
                  subtitle: '用于预览界面效果',
                  action: '载入',
                  onTap: () async {
                    await repo.seedDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('演示数据已载入')),
                      );
                    }
                  },
                ),
                _ActionRow(
                  icon: Icons.delete_sweep_outlined,
                  title: '清空已归档记录',
                  subtitle: '只清理 App 数据库，不动手机短信',
                  action: '清空',
                  onTap: () async {
                    final n = await repo.clearArchived();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('已清理 $n 条归档记录')),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _GroupTitle('账号'),
            _Group(
              children: [
                _ActionRow(
                  icon: Icons.logout_rounded,
                  title: '退出登录',
                  subtitle: '数据保留在本机，重新登录即可继续查看',
                  action: '退出',
                  onTap: () => _confirmSignOut(context),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F2EE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                '隐私说明：所有快递数据仅保存在你的手机本地 SQLite 中，并按账号隔离，不上传服务器。当前仅支持微信授权登录，且为本地演示授权，不拉起微信、不调用微信 SDK。App 不读取通讯录、定位或短信以外的任何内容，也不会删除你手机里的短信。',
                style: TextStyle(fontSize: 11, height: 1.8, color: AppColors.ink2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final String text;
  const _GroupTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.hint,
            letterSpacing: 0.6,
          ),
        ),
      );
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 17, endIndent: 17),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final ValueNotifier<bool> notifier;
  final Future<void> Function(bool) onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.notifier,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, value, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.green2),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              activeColor: AppColors.green2,
              onChanged: (v) => onChanged(v),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.green2),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            Text(
              action,
              style: const TextStyle(fontSize: 12, color: AppColors.green2),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded,
                size: 16, color: Color(0xFFB8BDBA)),
          ],
        ),
      ),
    );
  }
}
