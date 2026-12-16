import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/leitner.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const ScreenHeader(title: 'آمار', subtitle: 'پیشرفت شما در یک نگاه'),
          Expanded(
            child: asyncBody(stats, (s) {
              final percent = (s.accuracy * 100).round();
              final mastery = s.total == 0 ? 0.0 : s.learned / s.total;
              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
                children: [
                  FadeSlideIn(
                    child: Panel(
                      padding: const EdgeInsets.all(20),
                      child: Row(children: [
                        Expanded(
                          child: _RingStat(
                            title: 'دقت پاسخ‌ها',
                            value: s.accuracy,
                            label: '${faNum(percent)}٪',
                            gradient: AppColors.goodGradient,
                          ),
                        ),
                        Container(width: 1, height: 110, color: AppColors.border),
                        Expanded(
                          child: _RingStat(
                            title: 'تسلط کلی',
                            value: mastery,
                            label: '${faNum((mastery * 100).round())}٪',
                            gradient: AppColors.brandGradient,
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    index: 1,
                    child: Row(children: [
                      Expanded(
                          child: _Box(
                              label: 'کل کارت‌ها',
                              value: s.total,
                              icon: Icons.style_rounded,
                              colors: const [AppColors.primary, AppColors.primary2])),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _Box(
                              label: 'موعددار',
                              value: s.due,
                              icon: Icons.alarm_rounded,
                              colors: const [AppColors.amber, AppColors.accent])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    index: 2,
                    child: Row(children: [
                      Expanded(
                          child: _Box(
                              label: 'مرور امروز',
                              value: s.today,
                              icon: Icons.bolt_rounded,
                              colors: const [AppColors.accent, AppColors.primary])),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _Box(
                              label: 'کل مرورها',
                              value: s.reviews,
                              icon: Icons.replay_rounded,
                              colors: const [AppColors.primary2, AppColors.good])),
                    ]),
                  ),
                  const SectionTitle('توزیع کارت‌ها در جعبه‌ها'),
                  FadeSlideIn(
                    index: 3,
                    child: Panel(
                      child: Column(children: [
                        for (var b = 1; b <= Leitner.boxCount; b++)
                          _BoxRow(
                            box: b,
                            count: s.boxes[b - 1],
                            total: s.total,
                            color: AppColors.boxColors[b - 1],
                          ),
                      ]),
                    ),
                  ),
                ],
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class _RingStat extends StatelessWidget {
  const _RingStat({required this.title, required this.value, required this.label, required this.gradient});
  final String title, label;
  final double value;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) => Column(children: [
        ProgressRing(
          value: value,
          size: 108,
          stroke: 11,
          gradient: gradient,
          child: Text(label, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w600)),
      ]);
}

class _BoxRow extends StatelessWidget {
  const _BoxRow({required this.box, required this.count, required this.total, required this.color});
  final int box, count, total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final frac = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withOpacity(0.16),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Text(faNum(box), style: TextStyle(color: color, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('هر ${faNum(Leitner.intervals[box - 1])} روز',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: frac),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(children: [
                  Container(height: 10, color: Colors.white.withOpacity(0.06)),
                  FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [color.withOpacity(0.6), color]),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        SizedBox(
          width: 42,
          child: Text(faNum(count),
              textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ]),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.label, required this.value, required this.icon, required this.colors});
  final String label;
  final int value;
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Panel(
        child: Row(children: [
          GradientIcon(icon, colors: colors, size: 42, iconSize: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedCount(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.1)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
        ]),
      );
}
