import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'review_session_screen.dart';

class ReviewTab extends ConsumerWidget {
  const ReviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final lessons = ref.watch(lessonsProvider).valueOrNull ?? const [];
    final dueByLesson = ref.watch(lessonDueCountsProvider).valueOrNull ?? const <int, int>{};

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const ScreenHeader(title: 'مرور', subtitle: 'تمرین امروز، یادگیری فردا'),
          Expanded(
            child: asyncBody(stats, (s) {
              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
                children: [
                  FadeSlideIn(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            (s.due == 0 ? AppColors.good : AppColors.primary).withOpacity(0.45),
                            const Color(0xFF161A2E).withOpacity(0.95),
                          ],
                        ),
                        border: Border.all(color: Colors.white.withOpacity(0.13)),
                        boxShadow: [
                          BoxShadow(
                              color: (s.due == 0 ? AppColors.good : AppColors.primary).withOpacity(0.25),
                              blurRadius: 36,
                              offset: const Offset(0, 14)),
                        ],
                      ),
                      child: Column(children: [
                        AnimatedCount(s.due,
                            style: TextStyle(
                              fontSize: 72,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                              color: s.due == 0 ? AppColors.good : Colors.white,
                            )),
                        const SizedBox(height: 2),
                        const Text('کارت آمادهٔ مرور', style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 22),
                        GradientButton(
                          label: s.total == 0
                              ? 'هنوز کارتی ندارید'
                              : (s.due == 0 ? 'همه‌چیز مرور شده است' : 'مرور همه'),
                          icon: s.due == 0 ? Icons.check_circle_rounded : Icons.play_arrow_rounded,
                          gradient: s.due == 0 ? AppColors.goodGradient : AppColors.brandGradient,
                          onPressed: s.due == 0
                              ? null
                              : () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => const ReviewSessionScreen())),
                        ),
                      ]),
                    ),
                  ),
                  if (lessons.isNotEmpty) const SectionTitle('مرور بر اساس درس'),
                  for (var i = 0; i < lessons.length; i++) ...[
                    FadeSlideIn(
                      index: i + 1,
                      child: Builder(builder: (_) {
                        final l = lessons[i];
                        final d = dueByLesson[l.id] ?? 0;
                        final pal = AppColors.paletteFor(l.id);
                        return Panel(
                          onTap: d == 0
                              ? null
                              : () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => ReviewSessionScreen(lessonId: l.id))),
                          child: Row(children: [
                            GradientIcon(Icons.auto_stories_rounded, colors: pal, size: 44, iconSize: 21),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(l.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                            ),
                            if (d > 0)
                              Pill('${faNum(d)} کارت', color: AppColors.primary2, icon: Icons.bolt_rounded)
                            else
                              const Pill('انجام شد', color: AppColors.good, icon: Icons.check_rounded),
                          ]),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            }),
          ),
        ]),
      ),
    );
  }
}
