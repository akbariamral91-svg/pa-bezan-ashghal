import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../import_json/import_screen.dart';
import 'lesson_form.dart';
import 'lesson_screen.dart';

class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = ref.watch(lessonsProvider);
    final counts = ref.watch(lessonCardCountsProvider).valueOrNull ?? const <int, int>{};
    final due = ref.watch(lessonDueCountsProvider).valueOrNull ?? const <int, int>{};

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _NewFab(label: 'درس جدید', onTap: () => showLessonForm(context)),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          ScreenHeader(
            title: 'درس‌ها',
            subtitle: 'کتابخانهٔ شخصی شما',
            trailing: GlassIconButton(
              icon: Icons.data_object_rounded,
              tooltip: 'ورود گروهی JSON',
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ImportScreen())),
            ),
          ),
          Expanded(
            child: asyncBody(lessons, (list) {
              if (list.isEmpty) {
                return const EmptyState(
                    icon: Icons.auto_stories_rounded,
                    text: 'هنوز درسی نساخته‌اید.\nبا دکمهٔ «درس جدید» شروع کنید.');
              }
              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 170),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final l = list[i];
                  return FadeSlideIn(
                    index: i,
                    child: _LessonCard(
                      lesson: l,
                      cards: counts[l.id] ?? 0,
                      due: due[l.id] ?? 0,
                      onOpen: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => LessonScreen(lesson: l))),
                      onMenu: (v) async {
                        if (v == 'edit') {
                          showLessonForm(context, lesson: l);
                        } else {
                          final ok = await confirmDialog(context,
                              title: 'حذف درس',
                              message:
                                  'درس «${l.name}» همراه با همهٔ مباحث و کارت‌هایش حذف می‌شود. ادامه می‌دهید؟');
                          if (ok && context.mounted) {
                            await runGuarded(
                                context, () => ref.read(databaseProvider).deleteLesson(l.id),
                                failMessage: 'حذف ناموفق بود');
                          }
                        }
                      },
                    ),
                  );
                },
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class _NewFab extends StatelessWidget {
  const _NewFab({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GradientButton(
        label: label,
        icon: Icons.add_rounded,
        compact: true,
        height: 56,
        onPressed: onTap,
      );
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.cards,
    required this.due,
    required this.onOpen,
    required this.onMenu,
  });
  final Lesson lesson;
  final int cards, due;
  final VoidCallback onOpen;
  final void Function(String) onMenu;

  @override
  Widget build(BuildContext context) {
    final pal = AppColors.paletteFor(lesson.id);
    final r = BorderRadius.circular(28);
    return Pressable(
      onTap: onOpen,
      scale: 0.975,
      child: Container(
        height: 132,
        decoration: BoxDecoration(
          borderRadius: r,
          border: Border.all(color: Colors.white.withOpacity(0.12)),
          boxShadow: [BoxShadow(color: pal.first.withOpacity(0.28), blurRadius: 28, offset: const Offset(0, 12))],
        ),
        child: ClipRRect(
          borderRadius: r,
          child: Stack(fit: StackFit.expand, children: [
            // پس‌زمینهٔ تصویر یا گرادیان
            if (lesson.imagePath != null)
              AppImage(lesson.imagePath!, cacheWidth: 800)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [pal.first.withOpacity(0.85), pal.last.withOpacity(0.55)],
                  ),
                ),
              ),
            if (lesson.imagePath == null)
              PositionedDirectional(
                start: -24,
                bottom: -34,
                child: Icon(Icons.auto_stories_rounded,
                    size: 150, color: Colors.white.withOpacity(0.12)),
              ),
            // لایهٔ تیره برای خوانایی
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(lesson.imagePath != null ? 0.15 : 0.0),
                    Colors.black.withOpacity(0.62),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (due > 0)
                    _Chip(text: '${faNum(due)} موعددار', icon: Icons.bolt_rounded, color: AppColors.amber),
                  const Spacer(),
                  Theme(
                    data: Theme.of(context).copyWith(iconTheme: const IconThemeData(color: Colors.white)),
                    child: MoreMenu(
                      onSelected: onMenu,
                      items: const [
                        ('edit', 'ویرایش', Icons.edit_rounded, false),
                        ('delete', 'حذف', Icons.delete_outline_rounded, true),
                      ],
                    ),
                  ),
                ]),
                const Spacer(),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: Text(lesson.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.3,
                              shadows: [Shadow(blurRadius: 8, color: Colors.black45)])),
                    ),
                    const SizedBox(width: 8),
                    _Chip(text: '${faNum(cards)} کارت', icon: Icons.style_rounded, color: Colors.white),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.icon, required this.color});
  final String text;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.38),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w800)),
        ]),
      );
}
