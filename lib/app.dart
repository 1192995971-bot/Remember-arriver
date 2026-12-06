import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/user.dart';
import 'services/auth_service.dart';
import 'ui/home_page.dart';
import 'ui/login_page.dart';
import 'ui/parcel_list_page.dart';
import 'ui/settings_page.dart';
import 'ui/stats_page.dart';

class BiewangnaApp extends StatelessWidget {
  const BiewangnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '别忘拿',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: ValueListenableBuilder<AppUser?>(
        valueListenable: AuthService.instance.currentUser,
        builder: (context, user, _) {
          if (user == null) return const LoginPage();
          return const MainShell();
        },
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _items = [
    (Icons.home_rounded, '首页'),
    (Icons.inventory_2_outlined, '包裹'),
    (Icons.bar_chart_rounded, '统计'),
    (Icons.person_outline_rounded, '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomePage(onTab: (index) => setState(() => _index = index)),
          const ParcelListPage(),
          const StatsPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: EdgeInsets.fromLTRB(18, 0, 18, bottom + 10),
        height: 66,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(
              color: AppColors.green.withOpacity(0.12),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (var i = 0; i < _items.length; i++)
              _TabItem(
                icon: _items[i].$1,
                label: _items[i].$2,
                selected: i == _index,
                onTap: () => setState(() => _index = i),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? AppColors.green : const Color(0xFFA6AAA8),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: selected ? AppColors.green : const Color(0xFFA6AAA8),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
