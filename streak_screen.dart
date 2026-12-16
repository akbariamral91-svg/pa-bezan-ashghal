import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/streak.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/flame.dart';
import 'streak_widgets.dart';

class StreakScreen extends ConsumerWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(streakProvider).valueOrNull ?? StreakInfo.empty;
    final goal = ref.watch(dailyGoalProvider);
    final due = ref.watch(statsProvider).valueOrNull?.due ?? 0;

    return SubScaffold(
      title: 'استریک روزانه',
      subtitle: 'نظم کوچک، تغییر بزرگ',
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 40),
        children: [
          FadeSlideIn(child: _Hero(info: info)),
          const SectionTitle('تقویم ۵ هفتهٔ اخیر'),
          FadeSlideIn(index: 1, child: _HeatGrid(cells: info.grid)),
          const SectionTitle('هدف روزانه'),
          FadeSlideIn(index: 2, child: _GoalPicker(goal: goal, today: info.todayCount, due: due)),
          const SectionTitle('نشان‌ها'),
          FadeSlideIn(index: 3, child: _Badges(best: info.best)),
          const SectionTitle('سپر استریک'),
          FadeSlideIn(index: 4, child: _ShieldInfo(count: info.freezes)),
        ],
      ),
    );
  }
}

// ───────────────────────── کارت اصلی ─────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.info});
  final StreakInfo info;

  @override
  Widget build(BuildContext context) {
    final lit = info.current > 0 || info.doneToday;
    final tier = streakTier(info.current);
    final glow = FlameColors.tiers[tier][4];

    final next = info.nextMilestone;
    var prev = 0;
    for (final m in kMilestones) {
      if (m.days <= info.current) prev = m.days;
    }
    final frac = next == null ? 1.0 : ((info.current - prev) / (next - prev)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            glow.withOpacity(lit ? 0.34 : 0.12),
            const Color(0xFF16152B).withOpacity(0.96),
          ],
        ),
        border: Border.all(color: glow.withOpacity(lit ? 0.4 : 0.15)),
        boxShadow: [
          BoxShadow(color: glow.withOpacity(lit ? 0.28 : 0.08), blurRadius: 40, offset: const Offset(0, 16)),
        ],
      ),
      child: Column(children: [
        FlameView(size: 164, lit: lit, tier: tier),
        AnimatedCount(
          info.current,
          style: TextStyle(
            fontSize: 72,
            fontWeight: FontWeight.w900,
            height: 1.0,
            color: lit ? Colors.white : AppColors.muted,
          ),
        ),
        const SizedBox(height: 4),
        const Text('روز پیاپی',
            style: TextStyle(color: AppColors.muted, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Pill('سطح: ${streakLevelName(info.current)}', color: AppColors.amber, icon: Icons.whatshot_rounded),
        const SizedBox(height: 14),
        Text(
          StreakText.headline(info, DateTime.now()),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.7),
        ),
        const SizedBox(height: 18),
        if (next != null) ...[
          Row(children: [
            Text('تا نشان ${faNum(next)} روزه',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const Spacer(),
            Text('${faNum(next - info.current)} روز مانده',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
          ]),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: frac),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(children: [
                Container(height: 10, color: Colors.white.withOpacity(0.08)),
                FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        FlameColors.tiers[tier][0],
                        FlameColors.tiers[tier][1],
                      ]),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Row(children: [
          Expanded(child: _MiniStat(icon: Icons.emoji_events_rounded, value: info.best, label: 'بهترین رکورد', color: AppColors.amber)),
          const SizedBox(width: 10),
          Expanded(child: _MiniStat(icon: Icons.event_available_rounded, value: info.totalDays, label: 'کل روزهای فعال', color: AppColors.good)),
          const SizedBox(width: 10),
          Expanded(child: _MiniStat(icon: Icons.shield_rounded, value: info.freezes, label: 'سپر موجود', color: AppColors.primary2)),
        ]),
      ]),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.value, required this.label, required this.color});
  final IconData icon;
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          AnimatedCount(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      );
}

// ───────────────────────── تقویم ─────────────────────────

class _HeatGrid extends StatelessWidget {
  const _HeatGrid({required this.cells});
  final List<DayCell> cells;

  @override
  Widget build(BuildContext context) {
    if (cells.isEmpty) return const SizedBox.shrink();
    final rows = cells.length ~/ 7;
    final today = dayOnly(DateTime.now());
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(children: [
        Row(children: [
          for (final l in persianWeekdayShort)
            Expanded(
              child: Center(
                child: Text(l,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Row(children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: _HeatCell(cell: cells[r * 7 + c], isToday: dayOnly(cells[r * 7 + c].date) == today),
                ),
              ),
          ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _legend(FlameColors.tiers[0][0], 'مرور شده'),
          const SizedBox(width: 16),
          _legend(AppColors.primary2, 'سپر'),
          const SizedBox(width: 16),
          _legend(Colors.white24, 'بدون مرور'),
        ]),
      ]),
    );
  }

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      ]);
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.cell, required this.isToday});
  final DayCell cell;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    Color? fill;
    Widget? child;
    switch (cell.status) {
      case DayStatus.active:
        final k = math.min(cell.count, 20) / 20.0;
        fill = FlameColors.tiers[0][0].withOpacity(0.38 + 0.62 * k);
        child = Text(faNum(cell.count),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white));
        break;
      case DayStatus.frozen:
        fill = AppColors.primary2.withOpacity(0.55);
        child = const Icon(Icons.ac_unit_rounded, size: 15, color: Colors.white);
        break;
      case DayStatus.pending:
        fill = AppColors.amber.withOpacity(0.10);
        break;
      case DayStatus.missed:
        fill = Colors.white.withOpacity(0.05);
        break;
      case DayStatus.future:
        fill = null;
        break;
    }
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isToday
                ? AppColors.amber
                : (cell.status == DayStatus.future ? Colors.white.withOpacity(0.05) : Colors.transparent),
            width: isToday ? 2 : 1,
          ),
        ),
        child: child,
      ),
    );
  }
}

// ───────────────────────── هدف روزانه ─────────────────────────

class _GoalPicker extends ConsumerWidget {
  const _GoalPicker({required this.goal, required this.today, required this.due});
  final int goal, today, due;

  static const options = [5, 10, 20, 30, 50];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const GradientIcon(Icons.flag_rounded,
              colors: [AppColors.amber, AppColors.accent], size: 42, iconSize: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('هر روز چند کارت؟', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 2),
              Text('امروز ${faNum(today)} کارت مرور کرده‌ای',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (final o in options)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Pressable(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref.read(dailyGoalProvider.notifier).set(o);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: goal == o ? AppColors.brandGradient : null,
                      color: goal == o ? null : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: goal == o ? Colors.transparent : AppColors.border),
                    ),
                    child: Text(faNum(o),
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: goal == o ? Colors.white : AppColors.muted)),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        const Text(
          'استریک با همان یک مرور در روز ثبت می‌شود؛ هدف فقط برای انگیزه‌ی بیشتر است.',
          style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.8),
        ),
      ]),
    );
  }
}

// ───────────────────────── نشان‌ها ─────────────────────────

IconData _badgeIcon(int days) {
  switch (days) {
    case 3:
      return Icons.local_fire_department_rounded;
    case 7:
      return Icons.whatshot_rounded;
    case 14:
      return Icons.bolt_rounded;
    case 30:
      return Icons.workspace_premium_rounded;
    case 60:
      return Icons.military_tech_rounded;
    case 100:
      return Icons.emoji_events_rounded;
    case 200:
      return Icons.diamond_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}

class _Badges extends StatelessWidget {
  const _Badges({required this.best});
  final int best;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.74,
      children: [
        for (var i = 0; i < kMilestones.length; i++)
          _BadgeTile(m: kMilestones[i], unlocked: best >= kMilestones[i].days, index: i),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.m, required this.unlocked, required this.index});
  final Milestone m;
  final bool unlocked;
  final int index;

  @override
  Widget build(BuildContext context) {
    final pal = AppColors.paletteFor(index + 3);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: unlocked ? pal.first.withOpacity(0.14) : Colors.white.withOpacity(0.04),
        border: Border.all(color: unlocked ? pal.first.withOpacity(0.45) : AppColors.border),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        unlocked
            ? GradientIcon(_badgeIcon(m.days), colors: pal, size: 46, iconSize: 24)
            : Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white.withOpacity(0.06),
                ),
                child: const Icon(Icons.lock_rounded, color: AppColors.muted, size: 20),
              ),
        const SizedBox(height: 8),
        Text('${faNum(m.days)} روز',
            style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: unlocked ? Colors.white : AppColors.muted)),
        const SizedBox(height: 2),
        Text(m.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
      ]),
    );
  }
}

// ───────────────────────── سپر ─────────────────────────

class _ShieldInfo extends StatelessWidget {
  const _ShieldInfo({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < StreakStore.maxFreezes; i++) ...[
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                gradient: i < count ? AppColors.brandGradient : null,
                color: i < count ? null : Colors.white.withOpacity(0.06),
                boxShadow: i < count
                    ? [BoxShadow(color: AppColors.primary2.withOpacity(0.4), blurRadius: 16)]
                    : null,
              ),
              child: Icon(Icons.shield_rounded,
                  color: i < count ? Colors.white : AppColors.muted, size: 26),
            ),
            const SizedBox(width: 10),
          ],
          const Spacer(),
          Pill('${faNum(count)} از ${faNum(StreakStore.maxFreezes)}',
              color: AppColors.primary2, icon: Icons.ac_unit_rounded),
        ]),
        const SizedBox(height: 14),
        const Text(
          'اگر یک روز نتوانستی مرور کنی، سپر به‌طور خودکار استریکت را نگه می‌دارد.\n'
          'به‌ازای هر ۷ روز استریک یک سپر هدیه می‌گیری (حداکثر ۲ سپر).',
          style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.9),
        ),
      ]),
    );
  }
}
