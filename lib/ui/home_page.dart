import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../services/parcel_repository.dart';
import '../services/sms_service.dart';
import 'parcel_detail_page.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  final ValueChanged<int> onTab;

  const HomePage({super.key, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final repo = ParcelRepository.instance;
    return SafeArea(
      child: ValueListenableBuilder<List<Parcel>>(
        valueListenable: repo.parcels,
        builder: (context, parcels, _) {
          final active = parcels
              .where((p) => !p.archived && p.status != ParcelStatus.signed)
              .toList();
          final signed = parcels
              .where((p) => p.status == ParcelStatus.signed)
              .take(2)
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 116),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.green, AppColors.green2],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.green.withOpacity(0.20),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                '别',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Positioned(
                              right: 6,
                              bottom: 6,
                              child: SizedBox(
                                width: 5,
                                height: 5,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFFA7D8BE),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '别忘拿',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                            Text(
                              '快递都在这里',
                              style: TextStyle(fontSize: 11, color: AppColors.hint),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.green.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.notifications_none_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '下午好，今天有 ${active.length} 个包裹在路上',
                  style: const TextStyle(fontSize: 13, color: AppColors.ink2),
                ),
                const SizedBox(height: 12),
                _HeroCard(count: active.length, latest: active.isEmpty ? null : active.first),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.search_rounded,
                      label: '查快递',
                      onTap: () => onTab(1),
                    ),
                    const SizedBox(width: 12),
                    _QuickAction(
                      icon: Icons.sms_outlined,
                      label: '导入短信',
                      onTap: () => _importSms(context),
                    ),
                    const SizedBox(width: 12),
                    _QuickAction(
                      icon: Icons.insights_outlined,
                      label: '本月统计',
                      onTap: () => onTab(2),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                SectionHeader(
                  title: '正在路上',
                  action: '查看全部 ›',
                  onAction: () => onTab(1),
                ),
                if (active.isEmpty)
                  const EmptyView('暂无在途包裹')
                else
                  ...active.map(
                    (p) => ParcelCard(
                      parcel: p,
                      onTap: () => _openDetail(context, p),
                    ),
                  ),
                const SizedBox(height: 14),
                const SectionHeader(title: '最近签收'),
                if (signed.isEmpty)
                  const EmptyView('暂无签收记录')
                else
                  ...signed.map(
                    (p) => ParcelCard(
                      parcel: p,
                      onTap: () => _openDetail(context, p),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openDetail(BuildContext context, Parcel parcel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParcelDetailPage(parcelId: parcel.id),
      ),
    );
  }

  Future<void> _importSms(BuildContext context) async {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('从短信导入'),
          content: const Text(
            '推荐在「快捷指令」里设置一次「信息」自动化，短信到达后通过打开 URL 自动入库。\n\n也可以直接复制短信全文，再点下面的「粘贴导入」。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _pasteImport(context);
              },
              child: const Text('粘贴导入'),
            ),
          ],
        ),
      );
      return;
    }

    final granted = await SmsService.instance.requestPermission();
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('需要短信读取权限才能批量导入')),
      );
      return;
    }
    final count = await ParcelRepository.instance.importFromInbox();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(count == 0 ? '没有发现新的快递短信' : '已导入 $count 个快递包裹')),
      );
    }
  }

  /// iOS 个人免费版：不依赖 App Group / Share Extension，直接读剪贴板入库。
  Future<void> _pasteImport(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!context.mounted) return;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('剪贴板里没有文字')),
      );
      return;
    }
    final results = await ParcelRepository.instance.ingestAll(text, force: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          results.isEmpty ? '未识别到快递短信' : '已导入 ${results.length} 个包裹',
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final int count;
  final Parcel? latest;

  const _HeroCard({required this.count, required this.latest});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A32), Color(0xFF2C5446)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.green.withOpacity(0.24),
                blurRadius: 38,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'IN TRANSIT · 在途包裹',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 52,
                      height: 1.08,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -2.4,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    '件',
                    style: TextStyle(fontSize: 15, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                latest == null
                    ? '暂无在途包裹，享受清静吧'
                    : '最近更新：${latest!.company} · ${_time(latest!.updatedAt)}\n点开卡片查看完整物流轨迹',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.7,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 18,
          bottom: 12,
          child: Icon(
            Icons.inventory_2_outlined,
            size: 74,
            color: Colors.white.withOpacity(0.18),
          ),
        ),
      ],
    );
  }

  String _time(DateTime dt) =>
      '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.green.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 19, color: AppColors.green),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
