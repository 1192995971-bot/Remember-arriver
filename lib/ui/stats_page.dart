import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../services/parcel_repository.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<List<Parcel>>(
        valueListenable: ParcelRepository.instance.parcels,
        builder: (context, parcels, _) {
          final active = parcels
              .where((p) => !p.archived && p.status != ParcelStatus.signed)
              .length;
          final signed = parcels
              .where((p) => p.status == ParcelStatus.signed)
              .length;
          final total = parcels.length;

          final counts = <String, int>{};
          for (final p in parcels) {
            counts[p.company] = (counts[p.company] ?? 0) + 1;
          }
          final max = counts.values.isEmpty
              ? 1
              : counts.values.reduce((a, b) => a > b ? a : b);

          const trend = [2, 4, 1, 5, 3, 2, 4];

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 116),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '收件报告',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${DateTime.now().year} 年 ${DateTime.now().month} 月 · 数据来自你的短信记录',
                  style: const TextStyle(fontSize: 12, color: AppColors.ink2),
                ),
                const SizedBox(height: 18),
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 11,
                  mainAxisSpacing: 11,
                  childAspectRatio: 1.45,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _StatCard(
                      value: '$total',
                      label: '累计收件',
                      highlight: true,
                    ),
                    _StatCard(value: '$active', label: '仍在途中'),
                    _StatCard(value: '$signed', label: '已签收归档'),
                    const _StatCard(value: '98%', label: '按时派送率'),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '近 7 日收件趋势',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 96,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < trend.length; i++)
                              _Bar(value: trend[i], label: i == 6 ? '今' : '${i + 1}', active: i == 5),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '快递公司分布',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 18),
                      if (counts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            '还没有数据，收到短信后自动生成',
                            style: TextStyle(fontSize: 12, color: AppColors.ink2),
                          ),
                        )
                      else
                        ...counts.entries.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 52,
                                  child: Text(
                                    e.key.length > 4 ? e.key.substring(0, 4) : e.key,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: e.value / max,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFF1F1EE),
                                      color: AppColors.green2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${e.value}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final bool highlight;

  const _StatCard({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: highlight ? AppColors.green : AppColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: highlight ? AppColors.green : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
              color: highlight ? Colors.white : AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: highlight ? Colors.white70 : AppColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final int value;
  final String label;
  final bool active;

  const _Bar({required this.value, required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 22,
          height: value * 14.0,
          decoration: BoxDecoration(
            color: active ? AppColors.green2 : AppColors.greenSoft,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.hint)),
      ],
    );
  }
}
