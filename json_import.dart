import 'dart:convert';

class ImportCard {
  const ImportCard(this.front, this.back);
  final String front;
  final String back;
}

class ImportResult {
  const ImportResult(this.cards, this.errors);
  final List<ImportCard> cards;
  final List<String> errors;
  bool get ok => errors.isEmpty && cards.isNotEmpty;
}

String? _asText(dynamic v) {
  if (v is String) return v.trim();
  if (v is num) return v.toString();
  return null;
}

/// اعتبارسنجی و تبدیل متن JSON به لیست کارت.
ImportResult parseImport(String input) {
  var text = input.trim();
  if (text.isEmpty) {
    return const ImportResult([], ['کدی وارد نشده است.']);
  }
  // حذف ``` اگر کد از یک چت کپی شده باشد.
  if (text.startsWith('```')) {
    text = text.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
    if (text.endsWith('```')) text = text.substring(0, text.length - 3);
    text = text.trim();
  }

  dynamic data;
  try {
    data = jsonDecode(text);
  } on FormatException catch (e) {
    final where = e.offset != null ? ' (نزدیک کاراکتر ${e.offset})' : '';
    return ImportResult([], ['ساختار JSON معتبر نیست$where. ویرگول‌ها، گیومه‌ها و آکولادها را بررسی کنید.']);
  }

  final errors = <String>[];
  final cards = <ImportCard>[];
  List<dynamic>? list;

  if (data is Map) {
    final v = data['version'];
    if (v != null && v != 1) errors.add('نسخه‌ی «$v» پشتیبانی نمی‌شود (فقط نسخه ۱).');
    final c = data['cards'];
    if (c is List) {
      list = c;
    } else {
      errors.add('کلید «cards» وجود ندارد یا آرایه نیست.');
    }
  } else if (data is List) {
    list = data;
  } else {
    errors.add('ریشه‌ی JSON باید یک شیء شامل «cards» باشد.');
  }

  if (list != null) {
    if (list.isEmpty) errors.add('فهرست کارت‌ها خالی است.');
    for (var i = 0; i < list.length; i++) {
      final n = i + 1;
      final item = list[i];
      if (item is! Map) {
        errors.add('کارت $n: باید یک شیء با فیلدهای front و back باشد.');
        continue;
      }
      // عدد (مثلاً "front": 2024) هم به‌عنوان متن پذیرفته می‌شود.
      final f = _asText(item['front']);
      final b = _asText(item['back']);
      var bad = false;
      if (f == null || f.isEmpty) {
        errors.add('کارت $n: فیلد «front» خالی یا نامعتبر است.');
        bad = true;
      }
      if (b == null || b.isEmpty) {
        errors.add('کارت $n: فیلد «back» خالی یا نامعتبر است.');
        bad = true;
      }
      if (!bad) cards.add(ImportCard(f!, b!));
    }
  }
  return ImportResult(cards, errors);
}
