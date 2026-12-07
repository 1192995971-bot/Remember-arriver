import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../services/parcel_repository.dart';
import 'parcel_detail_page.dart';
import 'widgets.dart';

class ParcelListPage extends StatefulWidget {
  const ParcelListPage({super.key});

  @override
  State<ParcelListPage> createState() => _ParcelListPageState();
}

class _ParcelListPageState extends State<ParcelListPage> {
  final _controller = TextEditingController();
  String _filter = '全部';

  static const _filters = ['全部', '运输中', '派送中', '待取件', '已签收'];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<List<Parcel>>(
        valueListenable: ParcelRepository.instance.parcels,
        builder: (context, parcels, _) {
          final query = _controller.text.trim().toLowerCase();
          final list = parcels.where((p) {
            final matchFilter = _filter == '全部' || p.status.label == _filter;
            final matchQuery = query.isEmpty ||
                p.number.toLowerCase().contains(query) ||
                p.displayTitle.toLowerCase().contains(query) ||
                (p.pickupCode?.toLowerCase().contains(query) ?? false) ||
                (p.pickupLocation?.contains(query) ?? false) ||
                p.company.contains(query);
            return matchFilter && matchQuery;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Text(
                  '我的包裹',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 10),
                child: TextField(
                  controller: _controller,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: '搜索单号、快递公司',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.hint),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.hint),
                            onPressed: () {
                              _controller.clear();
                              setState(() {});
                            },
                          ),
                  ),
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final f = _filters[index];
                    final on = f == _filter;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                        decoration: BoxDecoration(
                          color: on ? AppColors.green : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: on ? AppColors.green : AppColors.line,
                          ),
                        ),
                        child: Text(
                          f,
                          style: TextStyle(
                            fontSize: 12,
                            color: on ? Colors.white : AppColors.ink2,
                            fontWeight: on ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: list.isEmpty
                    ? const EmptyView('没有匹配的包裹')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 120),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final p = list[index];
                          return ParcelCard(
                            parcel: p,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ParcelDetailPage(parcelId: p.id),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
