import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/streak.dart';
import 'data/database.dart';
import 'services/notification_service.dart';

final prefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());
final notificationServiceProvider =
    Provider<NotificationService>((_) => throw UnimplementedError());

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final lessonsProvider =
    StreamProvider<List<Lesson>>((ref) => ref.watch(databaseProvider).watchLessons());

final topicsProvider = StreamProvider.family<List<Topic>, int>(
    (ref, lessonId) => ref.watch(databaseProvider).watchTopics(lessonId));

final cardsProvider = StreamProvider.family<List<FlashCard>, int>(
    (ref, topicId) => ref.watch(databaseProvider).watchCards(topicId));

final topicCardCountsProvider = StreamProvider<Map<int, int>>(
    (ref) => ref.watch(databaseProvider).watchTopicCardCounts());

final lessonCardCountsProvider = StreamProvider<Map<int, int>>(
    (ref) => ref.watch(databaseProvider).watchLessonCardCounts());

final lessonDueCountsProvider = StreamProvider<Map<int, int>>(
    (ref) => ref.watch(databaseProvider).watchLessonDueCounts());

final statsProvider =
    StreamProvider<Stats>((ref) => ref.watch(databaseProvider).watchStats());

// ───────────── استریک روزانه ─────────────
final streakStoreProvider =
    Provider<StreakStore>((ref) => StreakStore(ref.watch(prefsProvider)));

final streakProvider = StreamProvider<StreakInfo>((ref) {
  final store = ref.watch(streakStoreProvider);
  return ref
      .watch(databaseProvider)
      .watchDailyCounts()
      .map((counts) => store.evaluate(counts, DateTime.now()));
});

/// هدف روزانه (تعداد کارت)
class GoalNotifier extends StateNotifier<int> {
  GoalNotifier(this._prefs) : super(_prefs.getInt('daily_goal') ?? 10);
  final SharedPreferences _prefs;

  Future<void> set(int v) async {
    state = v;
    await _prefs.setInt('daily_goal', v);
  }
}

final dailyGoalProvider =
    StateNotifierProvider<GoalNotifier, int>((ref) => GoalNotifier(ref.watch(prefsProvider)));

// ───────────── تنظیمات یادآوری ─────────────
class ReminderSettings {
  const ReminderSettings({required this.enabled, required this.time});
  final bool enabled;
  final TimeOfDay time;
}

class SettingsNotifier extends StateNotifier<ReminderSettings> {
  SettingsNotifier(this._prefs)
      : super(ReminderSettings(
          enabled: _prefs.getBool('rem_enabled') ?? false,
          time: TimeOfDay(
            hour: _prefs.getInt('rem_h') ?? 20,
            minute: _prefs.getInt('rem_m') ?? 0,
          ),
        ));

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool v) async {
    await _prefs.setBool('rem_enabled', v);
    state = ReminderSettings(enabled: v, time: state.time);
  }

  Future<void> setTime(TimeOfDay t) async {
    await _prefs.setInt('rem_h', t.hour);
    await _prefs.setInt('rem_m', t.minute);
    state = ReminderSettings(enabled: state.enabled, time: t);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, ReminderSettings>(
    (ref) => SettingsNotifier(ref.watch(prefsProvider)));

/// زمان‌بندی مجدد اعلان با تعداد کارت‌های آماده‌ی مرور تا زمان اعلان بعدی.
class ReminderService {
  ReminderService(this._ref);
  final Ref _ref;

  Future<void> sync() async {
    try {
      final s = _ref.read(settingsProvider);
      final n = _ref.read(notificationServiceProvider);
      final prefs = _ref.read(prefsProvider);
      if (!s.enabled) {
        // فقط اگر قبلاً اعلانی زمان‌بندی شده بود، لغو کن (از کار سنگین در شروع برنامه پرهیز می‌کنیم)
        if (prefs.getBool('rem_scheduled') ?? false) {
          await n.cancel();
          await prefs.setBool('rem_scheduled', false);
        }
        return;
      }
      await n.init();
      final when = n.nextFire(s.time);
      final db = _ref.read(databaseProvider);
      final count = await db.countDueBefore(when);
      var streak = 0;
      var doneToday = false;
      try {
        final info = _ref
            .read(streakStoreProvider)
            .peek(await db.dailyCounts(), DateTime.now());
        streak = info.current;
        doneToday = info.doneToday;
      } catch (_) {}
      await n.schedule(when, count, streak: streak, doneToday: doneToday);
      await prefs.setBool('rem_scheduled', true);
    } catch (_) {
      // اعلان‌ها نباید باعث خطا در برنامه شوند.
    }
  }
}

final reminderServiceProvider = Provider<ReminderService>((ref) => ReminderService(ref));
