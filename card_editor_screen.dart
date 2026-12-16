import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../data/image_store.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class CardEditorScreen extends ConsumerStatefulWidget {
  const CardEditorScreen({super.key, required this.topicId, this.card});
  final int topicId;
  final FlashCard? card;

  @override
  ConsumerState<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends ConsumerState<CardEditorScreen> {
  late final TextEditingController _front;
  late final TextEditingController _back;
  String? _fImg;
  String? _bImg;
  final Set<String> _created = {};
  bool _saved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _front = TextEditingController(text: widget.card?.front ?? '');
    _back = TextEditingController(text: widget.card?.back ?? '');
    _fImg = widget.card?.frontImage;
    _bImg = widget.card?.backImage;
  }

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    if (!_saved) {
      for (final p in _created) {
        ImageStore.delete(p);
      }
    }
    super.dispose();
  }

  void _release(String? p) {
    if (p != null && _created.remove(p)) ImageStore.delete(p);
  }

  Future<void> _pick(bool isFront) async {
    try {
      final path = await ImageStore.pick();
      if (path == null) return;
      setState(() {
        _release(isFront ? _fImg : _bImg);
        if (isFront) {
          _fImg = path;
        } else {
          _bImg = path;
        }
        _created.add(path);
      });
    } catch (e) {
      if (mounted) toast(context, 'انتخاب تصویر ناموفق بود: $e');
    }
  }

  void _remove(bool isFront) {
    setState(() {
      _release(isFront ? _fImg : _bImg);
      if (isFront) {
        _fImg = null;
      } else {
        _bImg = null;
      }
    });
  }

  Future<void> _save() async {
    final f = _front.text.trim();
    final b = _back.text.trim();
    if (f.isEmpty && _fImg == null) {
      toast(context, 'سؤال را بنویسید یا تصویر اضافه کنید.');
      return;
    }
    if (b.isEmpty && _bImg == null) {
      toast(context, 'پاسخ را بنویسید یا تصویر اضافه کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      if (widget.card == null) {
        await db.addCard(widget.topicId, f, b, frontImage: _fImg, backImage: _bImg);
      } else {
        await db.updateCard(widget.card!, f, b, frontImage: _fImg, backImage: _bImg);
      }
      _saved = true;
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, 'ذخیره ناموفق بود: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.card != null;
    return SubScaffold(
      title: editing ? 'ویرایش کارت' : 'کارت جدید',
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(18),
        children: [
          _Side(
            title: 'سؤال',
            controller: _front,
            image: _fImg,
            onPick: () => _pick(true),
            onRemove: () => _remove(true),
          ),
          const SizedBox(height: 20),
          _Side(
            title: 'پاسخ',
            controller: _back,
            image: _bImg,
            onPick: () => _pick(false),
            onRemove: () => _remove(false),
          ),
          const SizedBox(height: 24),
          GradientButton(
              label: 'ذخیره', icon: Icons.check_rounded, onPressed: _saving ? null : _save),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.title,
    required this.controller,
    required this.image,
    required this.onPick,
    required this.onRemove,
  });
  final String title;
  final TextEditingController controller;
  final String? image;
  final VoidCallback onPick, onRemove;

  @override
  Widget build(BuildContext context) {
    final isQ = title == 'سؤال';
    final color = isQ ? AppColors.primary : AppColors.primary2;
    return Panel(
      padding: const EdgeInsets.all(16),
      borderColor: color.withOpacity(0.3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          GradientIcon(isQ ? Icons.help_rounded : Icons.lightbulb_rounded,
              colors: [color, isQ ? AppColors.accent : AppColors.good], size: 36, iconSize: 18),
          const SizedBox(width: 10),
          Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          minLines: 2,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(hintText: 'متن $title'),
        ),
        const SizedBox(height: 10),
        if (image == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.add_photo_alternate_rounded, size: 20),
              label: const Text('افزودن تصویر'),
            ),
          )
        else
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: AppImage(image!, fit: BoxFit.cover, cacheWidth: 900),
              ),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: Row(children: [
                IconButton.filledTonal(
                    onPressed: onPick, icon: const Icon(Icons.swap_horiz_rounded), tooltip: 'تغییر'),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                    onPressed: onRemove, icon: const Icon(Icons.delete_outline_rounded), tooltip: 'حذف تصویر'),
              ]),
            ),
          ]),
      ]),
    );
  }
}
