import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../services/parcel_repository.dart';

class ParcelDetailPage extends StatelessWidget {
  final String parcelId;

  const ParcelDetailPage({super.key, required this.parcelId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('物流详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded, size: 19),
            onPressed: () => _copy(context, null),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ValueListenableBuilder<List<Parcel>>(
        valueListenable: ParcelRepository.instance.parcels,
        builder: (context, parcels, _) {
          Parcel? parcel;
          for (final p in parcels) {
            if (p.id == parcelId) {
              parcel = p;
              break;
            }
          }
          if (parcel == null) {
            return const Center(child: Text('该记录已不存在', style: TextStyle(color: AppColors.ink2)));
          }
          final p = parcel!;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.status.label,
                  style: const TextStyle(
                    fontSize: 31,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  p.pickupLocation ?? p.description,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: AppColors.ink2,
                  ),
                ),
                if (p.pickupLocation != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      p.description,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.hint,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  '来源：快递短信自动识别 · 更新于 ${_time(p.updatedAt)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.hint),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.green,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.inventory_2_outlined,
                            color: Colors.white, size: 21),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.company,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.pickupCode != null
                                  ? '取件码 ${p.pickupCode}'
                                  : p.number,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.ink2,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (p.pickupLocation != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  '地点：${p.pickupLocation}',
                                  maxLines: 2,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.hint,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _copy(context, p.number),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 9),
                          decoration: BoxDecoration(
                            color: AppColors.greenSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Text(
                            '复制',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.green,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  '物流轨迹',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                ...List.generate(p.events.length, (index) {
                  final e = p.events[index];
                  final isLast = index == p.events.length - 1;
                  return _TimelineItem(event: e, isLast: isLast);
                }),
                const SizedBox(height: 12),
                if (p.archived || p.status == ParcelStatus.signed)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Center(
                      child: Text(
                        '已从 App 库归档 · 手机短信保持不变',
                        style: TextStyle(fontSize: 12, color: AppColors.ink2),
                      ),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: () async {
                      await ParcelRepository.instance.archive(parcelId);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('已签收归档 · 手机短信未删除'),
                          ),
                        );
                      }
                    },
                    child: Text(
                      p.pickupCode != null || p.status == ParcelStatus.awaitingPickup
                          ? '标记已取件并归档'
                          : '标记签收并归档',
                    ),
                  ),
                const SizedBox(height: 14),
                const Text(
                  '隐私提示：归档只会清理 App 内的包裹记录，不会删除你手机里的任何短信。',
                  style: TextStyle(fontSize: 11, height: 1.7, color: AppColors.hint),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _copy(BuildContext context, String? number) async {
    final text = number ?? '';
    if (text.isNotEmpty) await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text.isEmpty ? '物流详情' : '已复制单号 $text')),
      );
    }
  }

  String _time(DateTime dt) =>
      '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

class _TimelineItem extends StatelessWidget {
  final TrackingEvent event;
  final bool isLast;

  const _TimelineItem({required this.event, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final grey = event.isFuture;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: grey ? AppColors.surface : AppColors.green2,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: grey ? AppColors.greenLine : AppColors.green2,
                      width: grey ? 2 : 0,
                    ),
                    boxShadow: grey
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.green.withOpacity(0.12),
                              blurRadius: 0,
                              spreadRadius: 4,
                            ),
                          ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      color: AppColors.greenLine,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: grey ? FontWeight.w500 : FontWeight.w600,
                      color: grey ? AppColors.hint : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    event.detail,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: AppColors.ink2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.hint,
                      fontFeatures: [FontFeature.tabularFigures()],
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
