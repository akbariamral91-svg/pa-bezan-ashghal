import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../import_json/import_screen.dart';
import '../review/review_session_screen.dart';
import 'topic_screen.dart';

class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lesson});
  final Lesson lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topics = ref.watch(topicsProvider(lesson.id));
    final counts = ref.watch(topicCardCountsProvider).valueOrNull ?? const <int, int>{};
    final db = ref.read(databaseProvider);
    final pal = AppColors.paletteFor(lesson.id);

    return SubScaffold(
      title: lesson.name,
      subtitle: 'مباحث درس',
      actions: [
        GlassIconButton(
          icon: Icons.play_arrow_rounded,
          tooltip: 'مرور این درس',
          color: AppColors.good,
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ReviewSessionScreen(lessonId: lesson.id))),
        ),
        GlassIconButton(
          icon: Icons.data_object_rounded,
          tooltip: 'ورود گروهی JSON',
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ImportScreen(lessonId: lesson.id))),
        ),
      ],
      fab: GradientButton(
        label: 'مبحث جدید',
        icon: Icons.add_rounded,
        compact: true,
        height: 56,
        onPressed: () async {
          final name = await promptText(context, title: 'مبحث جدید', hint: 'نام مبحث');
          if (name != null && context.mounted) {
            await runGuarded(context, () => db.addTopic(lesson.id, name),
                failMessage: 'ساخت مبحث ناموفق بود');
          }
        },
      ),
      body: asyncBody(topics, (list) {
        if (list.isEmpty) {
          return const EmptyState(
              icon: Icons.account_tree_rounded, text: 'این درس هنوز مبحثی ندارد.\nیک مبحث بسازید.');
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final t = list[i];
            return FadeSlideIn(
              index: i,
              child: Panel(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => TopicScreen(topic: t))),
                padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
                child: Row(children: [
                  GradientIcon(Icons.bookmark_rounded, colors: pal, size: 46, iconSize: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${faNum(counts[t.id] ?? 0)} فلش‌کارت',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  MoreMenu(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        final name = await promptText(context, title: 'ویرایش مبحث', initial: t.name);
                        if (name != null && context.mounted) {
                          await runGuarded(context, () => db.renameTopic(t.id, name),
                              failMessage: 'تغییر نام ناموفق بود');
                        }
                      } else {
                        final ok = await confirmDialog(context,
                            title: 'حذف مبحث',
                            message: 'مبحث «${t.name}» و همهٔ کارت‌هایش حذف می‌شود. ادامه می‌دهید؟');
                        if (ok && context.mounted) {
                          await runGuarded(context, () => db.deleteTopic(t.id),
                              failMessage: 'حذف ناموفق بود');
                        }
                      }
                    },
                    items: const [
                      ('edit', 'ویرایش نام', Icons.edit_rounded, false),
                      ('delete', 'حذف', Icons.delete_outline_rounded, true),
                    ],
                  ),
                ]),
              ),
            );
          },
        );
      }),
    );
  }
}
