import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils.dart';

class NotificationService {
  static const _id = 1001; // اعلان یک‌بارهٔ نزدیک‌ترین زمان (متن دقیق: استریک/تعداد کارت)
  static const _repeatId = 1002; // اعلان تکرارشونده با متن عمومی؛ اگر برنامه چند روز باز نشد هم یادآوری ادامه دارد
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void>? _initFuture;

  /// راه‌اندازی تنبل و یک‌باره؛ از مسیر راه‌اندازی برنامه حذف شده تا باز شدن سریع باشد.
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
    }
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_flashmind'),
    ));
    _ready = true;
  }

  Future<bool> requestPermission() async {
    try {
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      // خطای راه‌اندازی اعلان نباید به استثنای کنترل‌نشده در رابط تبدیل شود.
      return false;
    }
  }

  /// نزدیک‌ترین زمان آینده‌ی اعلان.
  DateTime nextFire(TimeOfDay t) {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, t.hour, t.minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  Future<void> schedule(DateTime when, int dueCount,
      {int streak = 0, bool doneToday = false}) async {
    await init();
    if (!_ready) return;
    await _plugin.cancel(_id);
    await _plugin.cancel(_repeatId);
    final now = DateTime.now();
    final firesToday =
        when.year == now.year && when.month == now.month && when.day == now.day;
    String body;
    if (streak > 0 && firesToday && !doneToday) {
      body = '🔥 استریک ${faNum(streak)} روزه‌ات در خطره! یک مرور کوتاه کافیه.';
    } else if (streak > 0) {
      body = dueCount > 0
          ? '🔥 استریک ${faNum(streak)} روزه‌ات رو ادامه بده؛ ${faNum(dueCount)} کارت منتظرته.'
          : '🔥 استریک ${faNum(streak)} روزه‌ات رو ادامه بده!';
    } else {
      body = dueCount > 0
          ? '${faNum(dueCount)} کارت آماده‌ی مرور دارید.'
          : 'وقت مرور فلش‌کارت‌هاست!';
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_review',
        'یادآوری مرور روزانه',
        channelDescription: 'یادآوری روزانه برای مرور فلش‌کارت‌ها',
        icon: 'ic_stat_flashmind', // آیکون تک‌رنگ سفید (ساختهٔ setup_android.py)
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    final first = tz.TZDateTime.from(when, tz.local);

    // ۱) اعلان یک‌بارهٔ نوبت بعدی با متن دقیق.
    // پیش‌تر یک اعلان تکرارشونده با «متن ثابت» زمان‌بندی می‌شد؛ از روز دوم به بعد
    // متن کهنه می‌ماند (مثلاً «استریک ۵ روزه‌ات در خطره» برای استریک‌ای که دیگر وجود ندارد).
    await _plugin.zonedSchedule(
      _id,
      'FlashMind',
      body,
      first,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    // ۲) از فردا هر روز همان ساعت، با متن عمومی (که هیچ‌وقت کهنه نمی‌شود).
    // با هر بار باز شدن برنامه، هر دو دوباره زمان‌بندی می‌شوند.
    await _plugin.zonedSchedule(
      _repeatId,
      'FlashMind',
      'وقت مرور فلش‌کارت‌هاست! یک مرور کوتاه، استریکت را نگه می‌دارد.',
      first.add(const Duration(days: 1)),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel() async {
    await init();
    if (!_ready) return;
    await _plugin.cancel(_id);
    await _plugin.cancel(_repeatId);
  }
}
