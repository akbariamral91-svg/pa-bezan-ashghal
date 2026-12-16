import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../providers.dart';
import 'home/home_screen.dart';
import 'lessons/lessons_screen.dart';
import 'review/review_tab.dart';
import 'stats/stats_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with SingleTickerProviderStateMixin {
  int _index = 0;
  // تب‌ها فقط بار اول که باز می‌شوند ساخته می‌شوند و بعد زنده می‌مانند (جابه‌جایی آنی، بدون ساخت دوباره).
  final Set<int> _visited = {0};
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);
  late final Animation<double> _opacity = Tween<double>(begin: 0.4, end: 1)
      .animate(CurvedAnimation(parent: _fade, curve: Curves.easeOut));

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = i;
      _visited.add(i);
    });
    _fade.forward(from: 0);
  }

  Widget _page(int i) {
    switch (i) {
      case 0:
        return HomeScreen(onGoTo: _go);
      case 1:
        return const LessonsScreen();
      case 2:
        return const ReviewTab();
      default:
        return const StatsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final due = ref.watch(statsProvider.select((v) => v.valueOrNull?.due ?? 0));
    // دکمهٔ بازگشت: از تب‌های دیگر اول به «خانه» برمی‌گردد و بعد از برنامه خارج می‌شود.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: FadeTransition(
        opacity: _opacity,
        child: IndexedStack(
          index: _index,
          sizing: StackFit.expand,
          children: [
            for (var i = 0; i < 4; i++)
              _visited.contains(i)
                  ? TickerMode(enabled: i == _index, child: _page(i))
                  : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: _GlassNav(index: _index, onTap: _go, dueBadge: due),
      ),
    );
  }
}

class _GlassNav extends StatelessWidget {
  const _GlassNav({required this.index, required this.onTap, required this.dueBadge});
  final int index;
  final ValueChanged<int> onTap;
  final int dueBadge;

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'خانه'),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'درس‌ها'),
    (Icons.style_outlined, Icons.style_rounded, 'مرور'),
    (Icons.insights_outlined, Icons.insights_rounded, 'آمار'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: RepaintBoundary(
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF14172A).withOpacity(0.96),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: Row(children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  // آیتم انتخاب‌شده (آیکون + برچسب) جای بیشتری می‌گیرد؛ قبلاً در صفحه‌های باریک سرریز می‌کرد.
                  flex: i == index ? 3 : 2,
                  child: _NavItem(
                    selected: i == index,
                    icon: _items[i].$1,
                    selectedIcon: _items[i].$2,
                    label: _items[i].$3,
                    badge: i == 2 ? dueBadge : 0,
                    onTap: () => onTap(i),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.badge,
    required this.onTap,
  });
  final bool selected;
  final IconData icon, selectedIcon;
  final String label;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          height: 50,
          padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 8),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.brandGradient : null,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? [BoxShadow(color: AppColors.primary.withOpacity(0.45), blurRadius: 18, offset: const Offset(0, 6))]
                : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              Icon(selected ? selectedIcon : icon,
                  size: 24, color: selected ? Colors.white : AppColors.muted),
              if (badge > 0 && !selected)
                PositionedDirectional(
                  top: -5,
                  end: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(badge > 99 ? '+۹۹' : faNum(badge),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
            ]),
            AnimatedSize(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: Text(label,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    )
                  : const SizedBox.shrink(),
            ),
          ]),
        ),
      ),
    );
  }
}
