import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// ذخیره‌ی تصاویر در حافظه‌ی اختصاصی برنامه.
class ImageStore {
  /// انتخاب از گالری و کپی در پوشه‌ی برنامه. در صورت انصراف null برمی‌گرداند.
  static Future<String?> pick() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (x == null) return null;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'images'));
    await dir.create(recursive: true);
    var ext = p.extension(x.path);
    if (ext.isEmpty) ext = '.jpg';
    final dest = p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}$ext');
    await File(x.path).copy(dest);
    return dest;
  }

  static void delete(String? path) {
    if (path == null) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}
