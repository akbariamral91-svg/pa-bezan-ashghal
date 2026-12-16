import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../core/streak.dart';
import '../import_json/import_screen.dart';
import '../review/review_session_screen.dart';
import '../streak/streak_screen.dart';
import '../streak/streak_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onGoTo});
  final void Function(int index) onGoTo;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'شب بخیر';
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'ظهر بخیر';
    if (h < 20) return 'عصر بخیر';
    return 'شب بخیر';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final streak = ref.watch(streakProvider).valueOrNull ?? StreakInfo.empty;
    final goal = ref.watch(dailyGoalProvider);
    void openStreak() => Navigator.push(
        context, MaterialPageRoute(builder: (_) => const StreakScreen()));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: asyncBody(stats, (s) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
            physics: const BouncingScrollPhysics(),
            children: [
              FadeSlideIn(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 10, 2, 18),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_greeting(), style: const TextStyle(color: AppColors.muted, fontSize: 15)),
                        const SizedBox(height: 2),
                        ShaderMask(
                          shaderCallback: (r) => AppColors.brandGradient.createShader(r),
                          child: const Text('FlashMind',
                              style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.8,
                                  color: Colors.white)),
                        ),
                      ]),
                    ),
                    StreakChip(info: streak, onTap: openStreak),
                    GlassIconButton(
                      icon: Icons.data_object_rounded,
                      tooltip: 'ورود گروهی JSON',
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const ImportScreen())),
                    ),
                  ]),
                ),
              ),
              FadeSlideIn(index: 1, child: _Hero(s: s, onGoTo: onGoTo)),
              const SizedBox(height: 14),
              if (s.total > 0) ...[
                FadeSlideIn(
                  index: 2,
                  child: StreakCard(info: streak, goal: goal, due: s.due, onTap: openStreak),
                ),
                const SizedBox(height: 14),
              ],
              FadeSlideIn(
                index: 3,
                child: Row(children: [
                  Expanded(
                    child: _StatBox(
                        label: 'کل کارت‌ها',
                        value: s.total,
                        icon: Icons.style_rounded,
                        colors: const [AppColors.primary, AppColors.primary2]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                        label: 'یادگرفته‌شده',
                        value: s.learned,
                        icon: Icons.verified_rounded,
                        colors: const [AppColors.good, AppColors.primary2]),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 4,
                child: Row(children: [
                  Expanded(
                    child: _StatBox(
                        label: 'مرور امروز',
                        value: s.today,
                        icon: Icons.bolt_rounded,
                        colors: const [AppColors.amber, AppColors.accent]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                        label: 'کل مرورها',
                        value: s.reviews,
                        icon: Icons.replay_rounded,
                        colors: const [AppColors.accent, AppColors.primary]),
                  ),
                ]),
              ),
              if (s.total > 0) ...[
                FadeSlideIn(index: 5, child: _BoxStrip(stats: s)),
              ],
              const SectionTitle('تنظیمات'),
              const FadeSlideIn(index: 6, child: _ReminderCard()),
            ],
          );
        }, loading: const _HomeSkeleton()),
      ),
    );
  }
}

// ───────────────────────── اسکلت بارگذاری (فوری، بدون انیمیشن سنگین) ─────────────────────────

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  Widget _block(double h, {double r = 28}) => Container(
        height: h,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
        children: [
          const SizedBox(height: 10),
          _block(54, r: 18),
          const SizedBox(height: 18),
          _block(250, r: 32),
          const SizedBox(height: 14),
          _block(180, r: 32),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _block(110)),
            const SizedBox(width: 12),
            Expanded(child: _block(110)),
          ]),
        ],
      );
}

// ───────────────────────── کارت اصلی ─────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.s, required this.onGoTo});
  final Stats s;
  final void Function(int) onGoTo;

  @override
  Widget build(BuildContext context) {
    final empty = s.total == 0;
    final planned = s.today + s.due;
    final progress = planned == 0 ? (empty ? 0.0 : 1.0) : s.today / planned;
    final allDone = !empty && s.due == 0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primary.withOpacity(0.55),
            const Color(0xFF1B1F38).withOpacity(0.92),
            AppColors.primary2.withOpacity(0.35),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.30), blurRadius: 40, offset: const Offset(0, 16)),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(children: [
        if (empty) ...[
          const SizedBox(height: 6),
          const GradientIcon(Icons.rocket_launch_rounded, size: 72, iconSize: 36),
          const SizedBox(height: 18),
          const Text('شروع یک سفر یادگیری',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text(
            'یک درس و مبحث بسازید و کارت اضافه کنید\nیا کارت‌ها را یکجا با JSON وارد کنید.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.9),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: 'رفتن به درس‌ها',
            icon: Icons.auto_stories_rounded,
            onPressed: () => onGoTo(1),
          ),
        ] else ...[
          Row(children: [
            ProgressRing(
              value: progress,
              size: 128,
              stroke: 13,
              gradient: allDone ? AppColors.goodGradient : AppColors.brandGradient,
              child: allDone
                  ? const Icon(Icons.check_rounded, size: 52, color: AppColors.good)
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedCount(s.due,
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.1)),
                      const Text('کارت', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(allDone ? 'عالی بود!' : 'آماده‌ی مرور',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  allDone
                      ? 'امروز همه‌ی کارت‌ها را مرور کردید. فردا دوباره می‌بینیمتان.'
                      : s.today > 0
                          ? '${faNum(s.today)} کارت را امروز مرور کرده‌اید؛ ادامه دهید.'
                          : 'هر روز چند دقیقه مرور، حافظه را ماندگار می‌کند.',
                  style: const TextStyle(color: AppColors.muted, height: 1.7, fontSize: 13.5),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 22),
          GradientButton(
            label: allDone ? 'همه‌چیز مرور شده است' : 'شروع مرور',
            icon: allDone ? Icons.check_circle_rounded : Icons.play_arrow_rounded,
            gradient: allDone ? AppColors.goodGradient : AppColors.brandGradient,
            onPressed: s.due == 0
                ? null
                : () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ReviewSessionScreen())),
          ),
        ],
      ]),
    );
  }
}

// ───────────────────────── کارت آمار ─────────────────────────

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, required this.icon, required this.colors});
  final String label;
  final int value;
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GradientIcon(icon, colors: colors, size: 40, iconSize: 20),
        const SizedBox(height: 14),
        AnimatedCount(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.1)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      ]),
    );
  }
}

/// نوار رنگی توزیع کارت‌ها در جعبه‌ها
class _BoxStrip extends StatelessWidget {
  const _BoxStrip({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final total = stats.total == 0 ? 1 : stats.total;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مسیر یادگیری', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Row(children: [
                for (var i = 0; i < stats.boxes.length; i++)
                  if (stats.boxes[i] > 0)
                    Expanded(
                      flex: stats.boxes[i],
                      child: Container(
                        margin: const EdgeInsetsDirectional.only(end: 2),
                        decoration: BoxDecoration(
                          color: AppColors.boxColors[i],
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('تازه', style: TextStyle(color: AppColors.muted, fontSize: 12)),
            Text('${faNum((stats.learned / total * 100).round())}٪ تسلط',
                style: const TextStyle(color: AppColors.good, fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ]),
      ),
    );
  }
}

// ───────────────────────── یادآوری ─────────────────────────

class _ReminderCard extends ConsumerWidget {
  const _ReminderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    Future<void> toggle(bool v) async {
      if (v) {
        final ok = await ref.read(notificationServiceProvider).requestPermission();
        if (!ok) {
          if (context.mounted) toast(context, 'برای یادآوری، دسترسی اعلان را در تنظیمات گوشی فعال کنید.');
          return;
        }
      }
      await notifier.setEnabled(v);
    }

    Future<void> pickTime() async {
      final t = await showTimePicker(context: context, initialTime: s.time);
      if (t != null) await notifier.setTime(t);
    }

    return Panel(
      child: Column(children: [
        Row(children: [
          GradientIcon(
            s.enabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
            colors: s.enabled
                ? const [AppColors.amber, AppColors.accent]
                : const [AppColors.surface3, AppColors.surface2],
            size: 44,
            iconSize: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('یادآوری روزانه', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 2),
              Text(s.enabled ? 'هر روز ساعت ${faTime(s.time)}' : 'خاموش است',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
          Switch(value: s.enabled, onChanged: toggle),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: s.enabled
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 19),
                    label: Text('تغییر ساعت: ${faTime(s.time)}'),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}
