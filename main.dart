import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/database.dart';
import 'providers.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // فقط کار ضروری پیش از اولین فریم: خواندن تنظیمات (چند میلی‌ثانیه).
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();
  final notifications = NotificationService();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Color(0xFF080A12),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      notificationServiceProvider.overrideWithValue(notifications),
    ],
    child: const FlashMindApp(),
  ));

  // گرم‌کردن دیتابیس هم‌زمان با ساخته شدن اولین فریم (در isolate جدا باز می‌شود).
  unawaited(db.customSelect('SELECT 1').get().then((_) {}, onError: (_) {}));
}
