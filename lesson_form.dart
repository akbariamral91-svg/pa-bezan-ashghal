import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../data/image_store.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

Future<void> showLessonForm(BuildContext context, {Lesson? lesson}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface2,
    builder: (_) => _LessonForm(lesson: lesson),
  );
}

class _LessonForm extends ConsumerStatefulWidget {
  const _LessonForm({this.lesson});
  final Lesson? lesson;

  @override
  ConsumerState<_LessonForm> createState() => _LessonFormState();
}

class _LessonFormState extends ConsumerState<_LessonForm> {
  late final TextEditingController _name;
  String? _image;
  final Set<String> _created = {};
  bool _saved = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.lesson?.name ?? '');
    _image = widget.lesson?.imagePath;
  }

  @override
  void dispose() {
    _name.dispose();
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

  Future<void> _pick() async {
    try {
      final path = await ImageStore.pick();
      if (path == null) return;
      setState(() {
        _release(_image);
        _image = path;
        _created.add(path);
      });
    } catch (e) {
      if (mounted) toast(context, 'انتخاب تصویر ناموفق بود: $e');
    }
  }

  Future<void> _save() async {
    if (_saving) return; // جلوگیری از ساخت درس تکراری با دوبار لمس / Enter
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'نام درس را وارد کنید');
      return;
    }
    _saving = true;
    try {
      final db = ref.read(databaseProvider);
      if (widget.lesson == null) {
        await db.addLesson(name, _image);
      } else {
        await db.updateLesson(widget.lesson!.id, name, _image);
      }
      _saved = true;
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _saving = false;
      if (mounted) toast(context, 'ذخیره ناموفق بود: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.lesson != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(editing ? 'ویرایش درس' : 'درس جدید',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text('یک نام و (اختیاری) یک تصویر زیبا انتخاب کنید',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: _pick,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.border),
                gradient: _image == null
                    ? LinearGradient(colors: [
                        AppColors.primary.withOpacity(0.25),
                        AppColors.primary2.withOpacity(0.12),
                      ])
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: _image != null
                    ? Stack(fit: StackFit.expand, children: [
                        AppImage(_image!, cacheWidth: 900),
                        Container(color: Colors.black.withOpacity(0.25)),
                        Center(
                          child: Pill('تغییر تصویر', color: Colors.white, icon: Icons.swap_horiz_rounded),
                        ),
                      ])
                    : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_photo_alternate_rounded, size: 40, color: Colors.white),
                        SizedBox(height: 8),
                        Text('انتخاب تصویر از گالری', style: TextStyle(color: AppColors.muted)),
                      ]),
              ),
            ),
          ),
          if (_image != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _release(_image);
                  _image = null;
                }),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('حذف تصویر'),
              ),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            autofocus: !editing,
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            decoration: InputDecoration(labelText: 'نام درس', errorText: _error),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 20),
          GradientButton(label: 'ذخیره', icon: Icons.check_rounded, onPressed: _save),
        ]),
      ),
    );
  }
}
