import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../import_json/import_screen.dart';
import '../review/review_session_screen.dart';
import 'card_editor_screen.dart';

class TopicScreen extends ConsumerWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider(topic.id));

    return SubScaffold(
      title: topic.name,
      subtitle: 'فلش‌کارت‌ها',
      actions: [
        GlassIconButton(
          icon: Icons.play_arrow_rounded,
          tooltip: 'مرور این مبحث',
          color: AppColors.good,
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ReviewSessionScreen(topicId: topic.id))),
        ),
        GlassIconButton(
          icon: Icons.data_object_rounded,
          tooltip: 'ورود گروهی JSON',
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ImportScreen(lessonId: topic.lessonId, topicId: topic.id))),
        ),
      ],
      fab: GradientButton(
        label: 'کارت جدید',
        icon: Icons.add_rounded,
        compact: true,
        height: 56,
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => CardEditorScreen(topicId: topic.id))),
      ),
      body: asyncBody(cards, (list) {
        if (list.isEmpty) {
          return const EmptyState(
              icon: Icons.style_rounded, text: 'هنوز کارتی نیست.\nیک کارت بسازید یا با JSON وارد کنید.');
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final c = list[i];
            final boxColor = AppColors.boxColors[(c.box.clamp(1, 6)) - 1];
            return FadeSlideIn(
              index: i,
              child: Panel(
                padding: EdgeInsets.zero,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => CardEditorScreen(topicId: topic.id, card: c))),
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // نوار رنگی جعبه
                    Container(
                      width: 5,
                      decoration: BoxDecoration(
                        color: boxColor,
                        borderRadius: const BorderRadiusDirectional.horizontal(
                            start: Radius.circular(24)),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                        child: Row(children: [
                          if (c.frontImage != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: AppImage(c.frontImage!, cacheWidth: 160)),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(c.front.isEmpty ? '(سؤال تصویری)' : c.front,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, height: 1.5)),
                              const SizedBox(height: 4),
                              Text(c.back.isEmpty ? '(پاسخ تصویری)' : c.back,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              const SizedBox(height: 8),
                              Pill('جعبه ${faNum(c.box)}', color: boxColor),
                            ]),
                          ),
                          MoreMenu(
                            onSelected: (v) async {
                              if (v == 'edit') {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => CardEditorScreen(topicId: topic.id, card: c)));
                              } else {
                                final ok = await confirmDialog(context,
                                    title: 'حذف کارت', message: 'این کارت حذف شود؟');
                                if (ok && context.mounted) {
                                  await runGuarded(
                                      context, () => ref.read(databaseProvider).deleteCard(c),
                                      failMessage: 'حذف ناموفق بود');
                                }
                              }
                            },
                            items: const [
                              ('edit', 'ویرایش', Icons.edit_rounded, false),
                              ('delete', 'حذف', Icons.delete_outline_rounded, true),
                            ],
                          ),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
