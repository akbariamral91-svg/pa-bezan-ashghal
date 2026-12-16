import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

String faNum(num n) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  var s = n.toString();
  for (var i = 0; i < en.length; i++) {
    s = s.replaceAll(en[i], fa[i]);
  }
  return s;
}

String faTime(TimeOfDay t) =>
    faNum('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');

void toast(BuildContext context, String message) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(message)));
}

/// اجرای ایمن یک عملیات async؛ خطا به‌جای استثنای کنترل‌نشده، به‌صورت پیام نمایش داده می‌شود.
Future<void> runGuarded(
  BuildContext context,
  Future<void> Function() action, {
  String failMessage = 'عملیات ناموفق بود',
}) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) toast(context, '$failMessage: $e');
  }
}

Widget _dialogShell({required IconData icon, required List<Color> colors, required String title, required Widget content, required List<Widget> actions}) {
  return Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: colors.first.withOpacity(0.25), blurRadius: 50)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Icon(icon, color: Colors.white, size: 30),
        ),
        const SizedBox(height: 16),
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        content,
        const SizedBox(height: 22),
        Row(children: actions),
      ]),
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String okLabel = 'حذف',
}) async {
  HapticFeedback.mediumImpact();
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => _dialogShell(
      icon: Icons.delete_outline_rounded,
      colors: const [Color(0xFFFF5E7A), Color(0xFFFFA06B)],
      title: title,
      content: Text(message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.8)),
      actions: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50), backgroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(okLabel),
          ),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(title: title, initial: initial, hint: hint),
  );
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({required this.title, required this.initial, required this.hint});
  final String title, initial, hint;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final v = _c.text.trim();
    if (v.isEmpty) {
      setState(() => _error = 'نام نمی‌تواند خالی باشد');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _dialogShell(
        icon: Icons.edit_rounded,
        colors: const [Color(0xFF8B7CFF), Color(0xFF5CC8FF)],
        title: widget.title,
        content: TextField(
          controller: _c,
          autofocus: true,
          // ستون name در دیتابیس حداکثر ۱۰۰ نویسه است؛ بیشتر از آن باعث خطای CHECK می‌شد.
          inputFormatters: [LengthLimitingTextInputFormatter(100)],
          decoration: InputDecoration(hintText: widget.hint, errorText: _error),
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: _submit,
              child: const Text('ذخیره'),
            ),
          ),
        ],
      ),
    );
  }
}
