import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/streak.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/common.dart';
import '../../widgets/flame.dart';

const Color _orange = Color(0xFFFF8A3D);
const Color _hotRed = Color(0xFFFF5A2A);

Widget _pop(int index, Widget child) => TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 70),
      curve: Curves.elasticOut,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );

// ───────────────────────── نوار هفته ─────────────────────────

class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.cells});
  final List<DayCell> cells;

  @override
  Widget build(BuildContext context) {
    if (cells.isEmpty) return const SizedBox.shrink();
    return Row(children: [
      for (var i = 0; i < cells.length; i++)
        Expanded(child: _DayDot(cell: cells[i], index: i)),
    ]);
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.cell, required this.index});
  final DayCell cell;
  final int index;

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    final isToday = dayOnly(cell.date) == today;
    final tier0 = FlameColors.tiers[0];

    Widget dot;
    switch (cell.status) {
      case DayStatus.active:
        dot = _pop(
          index,
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tier0[0], tier0[1]],
              ),
              boxShadow: [BoxShadow(color: tier0[4].withOpacity(0.5), blurRadius: 14)],
            ),
            child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 22),
          ),
        );
        break;
      case DayStatus.frozen:
        dot = _pop(
          index,
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.brandGradient,
              boxShadow: [BoxShadow(color: AppColors.primary2.withOpacity(0.4), blurRadius: 12)],
            ),
            child: const Icon(Icons.ac_unit_rounded, color: Colors.white, size: 20),
          ),
        );
        break;
      case DayStatus.pending:
        dot = Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.amber, width: 2),
            color: AppColors.amber.withOpacity(0.10),
          ),
          child: Icon(Icons.local_fire_department_outlined,
              color: AppColors.amber.withOpacity(0.8), size: 20),
        );
        break;
      case DayStatus.missed:
        dot = Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.05),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: Colors.white.withOpacity(0.18)),
          ),
        );
        break;
      case DayStatus.future:
        dot = Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
        );
        break;
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(
        persianWeekdayShort[index],
        style: TextStyle(
          fontSize: 12,
          fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
          color: isToday ? AppColors.amber : AppColors.muted,
        ),
      ),
      const SizedBox(height: 6),
      dot,
    ]);
  }
}

// ───────────────────────── چیپ بالای صفحهٔ خانه ─────────────────────────

class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.info, required this.onTap});
  final StreakInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lit = info.current > 0 || info.doneToday;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.7),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
                color: lit ? _orange.withOpacity(0.45) : AppColors.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            FlameView(size: 26, lit: lit, tier: streakTier(info.current)),
            const SizedBox(width: 4),
            Text(
              faNum(info.current),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: lit ? AppColors.amber : AppColors.muted,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────── کارت استریک (خانه) ─────────────────────────

class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.info,
    required this.goal,
    required this.due,
    required this.onTap,
  });
  final StreakInfo info;
  final int goal, due;
  final VoidCallback onTap;

  String _timeLeft() {
    final now = DateTime.now();
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    if (left.inHours >= 1) return '${faNum(left.inHours)} ساعت تا پایان امروز';
    return '${faNum(math.max(left.inMinutes, 1))} دقیقه تا پایان امروز';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final lit = info.current > 0 || info.doneToday;
    final tier = streakTier(info.current);
    final accent = info.atRisk ? _hotRed : (info.doneToday ? _orange : AppColors.primary);
    final target = math.min(goal, info.todayCount + due);

    return Pressable(
      onTap: onTap,
      scale: 0.985,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              accent.withOpacity(info.doneToday || info.atRisk ? 0.40 : 0.22),
              const Color(0xFF1A1730).withOpacity(0.95),
              (info.doneToday ? AppColors.accent : accent).withOpacity(0.14),
            ],
          ),
          border: Border.all(color: accent.withOpacity(lit ? 0.42 : 0.18)),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(lit ? 0.26 : 0.10),
              blurRadius: 34,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(children: [
          Row(children: [
            FlameView(size: 88, lit: lit, tier: tier),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  AnimatedCount(
                    info.current,
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      color: lit ? Colors.white : AppColors.muted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text('روز پیاپی',
                        style: TextStyle(color: AppColors.muted, fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(
                  StreakText.headline(info, now),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.6),
                ),
                if (info.atRisk) ...[
                  const SizedBox(height: 8),
                  Pill(_timeLeft(), color: AppColors.amber, icon: Icons.timer_outlined),
                ],
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: AppColors.muted),
          ]),
          const SizedBox(height: 18),
          WeekStrip(cells: info.week),
          if (target > 0) ...[
            const SizedBox(height: 18),
            _GoalBar(done: info.todayCount, target: target),
          ],
          const SizedBox(height: 14),
          // Wrap: در صفحه‌های باریک یا فونت بزرگ سیستم سرریز نمی‌کند.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Pill('رکورد ${faNum(info.best)} روز', color: AppColors.amber, icon: Icons.emoji_events_rounded),
              Pill('${faNum(info.freezes)} سپر', color: AppColors.primary2, icon: Icons.shield_rounded),
              Pill(streakLevelName(info.current), color: accent, icon: Icons.whatshot_rounded),
            ],
          ),
        ]),
      ),
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.done, required this.target});
  final int done, target;

  @override
  Widget build(BuildContext context) {
    final complete = done >= target;
    final frac = (done / target).clamp(0.0, 1.0);
    return Column(children: [
      Row(children: [
        Icon(complete ? Icons.check_circle_rounded : Icons.flag_rounded,
            size: 16, color: complete ? AppColors.good : AppColors.muted),
        const SizedBox(width: 6),
        Text(complete ? 'هدف امروز کامل شد!' : 'هدف امروز',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: complete ? AppColors.good : AppColors.muted)),
        const Spacer(),
        Text('${faNum(math.min(done, target))} از ${faNum(target)}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
      const SizedBox(height: 8),
      TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: frac),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(children: [
            Container(height: 9, color: Colors.white.withOpacity(0.08)),
            FractionallySizedBox(
              widthFactor: v.clamp(0.0, 1.0),
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                height: 9,
                decoration: BoxDecoration(
                  gradient: complete
                      ? AppColors.goodGradient
                      : const LinearGradient(colors: [AppColors.amber, _hotRed]),
                ),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}

// ───────────────────────── جشن استریک (پایان مرور) ─────────────────────────

class StreakCelebration extends StatelessWidget {
  const StreakCelebration({super.key, required this.info, required this.before});
  final StreakInfo info;
  final int before;

  @override
  Widget build(BuildContext context) {
    final String title;
    if (info.hitMilestoneToday) {
      title = 'نشان ${faNum(info.current)} روزه مال توئه!';
    } else if (before == 0 && info.current == 1) {
      title = 'اولین جرقه زده شد!';
    } else {
      title = 'استریک امروز ثبت شد!';
    }
    final sub = info.current > 0 && info.current % 7 == 0 && info.freezes > 0
        ? 'یک سپر استریک هم هدیه گرفتی.'
        : 'فردا هم بیا تا زنجیره بزرگ‌تر بشه.';

    return Panel(
      padding: const EdgeInsets.all(18),
      borderColor: _orange.withOpacity(0.45),
      glow: _orange,
      child: Column(children: [
        Row(children: [
          FlameView(size: 96, tier: streakTier(info.current)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: before.toDouble(), end: info.current.toDouble()),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text(
                  '${faNum(v.round())} روز پیاپی',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.amber),
                ),
              ),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        WeekStrip(cells: info.week),
      ]),
    );
  }
}

/// نسخهٔ جمع‌وجور وقتی امروز قبلاً ثبت شده بود
class StreakCompact extends StatelessWidget {
  const StreakCompact({super.key, required this.info});
  final StreakInfo info;

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        borderColor: _orange.withOpacity(0.35),
        child: Row(children: [
          FlameView(size: 46, tier: streakTier(info.current)),
          const SizedBox(width: 10),
          Expanded(
            child: Text('استریک ${faNum(info.current)} روزه‌ات همچنان روشنه!',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}
