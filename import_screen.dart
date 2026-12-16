import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/json_import.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key, this.lessonId, this.topicId});
  final int? lessonId;
  final int? topicId;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _text = TextEditingController();
  ImportResult? _result;
  int? _lessonId;
  int? _topicId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lessonId = widget.lessonId;
    _topicId = widget.topicId;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text;
    if (t == null || t.trim().isEmpty) {
      if (mounted) toast(context, 'کلیپ‌بورد خالی است.');
      return;
    }
    setState(() {
      _text.text = t;
      _result = parseImport(t);
    });
  }

  Future<void> _save() async {
    final r = _result;
    if (r == null || !r.ok || _topicId == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(databaseProvider).importCards(_topicId!, r.cards);
      ref.read(reminderServiceProvider).sync();
      if (!mounted) return;
      toast(context, '${faNum(r.cards.length)} کارت ذخیره شد.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, 'ذخیره ناموفق بود: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessons = ref.watch(lessonsProvider).valueOrNull ?? const [];
    final topics = _lessonId == null
        ? const []
        : (ref.watch(topicsProvider(_lessonId!)).valueOrNull ?? const []);
    final r = _result;
    final canSave = r != null && r.ok && _topicId != null && !_saving;

    return SubScaffold(
      title: 'ورود گروهی JSON',
      subtitle: 'افزودن یکجای چندین کارت',
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
        children: [
          TextField(
            controller: _text,
            minLines: 8,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(hintText: '{ "version": 1, "cards": [ { "front": "...", "back": "..." } ] }'),
            onChanged: (_) => setState(() => _result = null),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: _paste,
                icon: const Icon(Icons.content_paste_rounded),
                label: const Text('چسباندن'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: () => setState(() => _result = parseImport(_text.text)),
                icon: const Icon(Icons.fact_check_rounded),
                label: const Text('بررسی کد'),
              ),
            ),
          ]),
          if (r != null) ...[
            const SizedBox(height: 16),
            if (r.errors.isNotEmpty)
              Panel(
                color: AppColors.bad.withOpacity(0.12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${faNum(r.errors.length)} خطا یافت شد (ذخیره تا رفع خطاها ممکن نیست):',
                      style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  for (final e in r.errors.take(30))
                    Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $e', style: const TextStyle(height: 1.5))),
                  if (r.errors.length > 30)
                    Text('و ${faNum(r.errors.length - 30)} خطای دیگر…', style: const TextStyle(color: AppColors.muted)),
                ]),
              ),
            if (r.errors.isEmpty && r.cards.isNotEmpty) ...[
              Text('${faNum(r.cards.length)} کارت معتبر — پیش‌نمایش:',
                  style: const TextStyle(color: AppColors.good, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final c in r.cards.take(30))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.front, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(c.back, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                ),
              if (r.cards.length > 30)
                Text('و ${faNum(r.cards.length - 30)} کارت دیگر…', style: const TextStyle(color: AppColors.muted)),
            ],
          ],
          const SizedBox(height: 20),
          const SectionTitle('مقصد ذخیره'),
          if (lessons.isEmpty)
            const Text('ابتدا از بخش «درس‌ها» یک درس و مبحث بسازید.', style: TextStyle(color: AppColors.muted))
          else ...[
            DropdownButtonFormField<int>(
              isExpanded: true, // نام بلند درس سرریز نکند
              value: lessons.any((l) => l.id == _lessonId) ? _lessonId : null,
              decoration: const InputDecoration(labelText: 'درس'),
              items: [
                for (final l in lessons)
                  DropdownMenuItem(
                      value: l.id, child: Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis))
              ],
              onChanged: (v) => setState(() {
                _lessonId = v;
                _topicId = null;
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              isExpanded: true,
              value: topics.any((t) => t.id == _topicId) ? _topicId : null,
              decoration: InputDecoration(
                labelText: 'مبحث',
                helperText: (_lessonId != null && topics.isEmpty) ? 'این درس مبحثی ندارد؛ ابتدا یک مبحث بسازید.' : null,
              ),
              items: [
                for (final t in topics)
                  DropdownMenuItem(
                      value: t.id, child: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis))
              ],
              onChanged: (v) => setState(() => _topicId = v),
            ),
          ],
          const SizedBox(height: 20),
          GradientButton(
            icon: Icons.save_alt_rounded,
            gradient: AppColors.goodGradient,
            onPressed: canSave ? _save : null,
            label: r != null && r.ok ? 'ذخیره‌ی ${faNum(r.cards.length)} کارت' : 'ذخیره',
          ),
          if (r == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('ابتدا کد را بررسی کنید تا پیش‌نمایش نمایش داده شود.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
