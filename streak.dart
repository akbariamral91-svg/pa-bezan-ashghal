import 'package:shared_preferences/shared_preferences.dart';

/// کلید روز به‌صورت yyyy-MM-dd (وقت محلی)
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// اندیس روز در هفتهٔ فارسی (شنبه = ۰ ... جمعه = ۶)
int persianWeekIndex(DateTime d) => (d.weekday % 7 + 1) % 7;

const List<String> persianWeekdayShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const List<String> persianWeekdayFull = [
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

enum DayStatus { active, frozen, missed, pending, future }

class DayCell {
  const DayCell(this.date, this.status, this.count);
  final DateTime date;
  final DayStatus status;
  final int count;
}

/// نشان‌های استریک
class Milestone {
  const Milestone(this.days, this.title);
  final int days;
  final String title;
}

const List<Milestone> kMilestones = [
  Milestone(3, 'جرقه'),
  Milestone(7, 'یک هفته'),
  Milestone(14, 'دو هفته'),
  Milestone(30, 'یک ماه'),
  Milestone(60, 'دو ماه'),
  Milestone(100, 'صد روز'),
  Milestone(200, 'دویست روز'),
  Milestone(365, 'یک سال'),
];

String streakLevelName(int days) {
  if (days <= 0) return 'خاموش';
  if (days < 3) return 'جرقه';
  if (days < 7) return 'شعله';
  if (days < 14) return 'آتش';
  if (days < 30) return 'مشعل';
  if (days < 60) return 'کوره';
  if (days < 100) return 'ققنوس';
  return 'خورشید';
}

/// ۰ = نارنجی، ۱ = قرمز-نارنجیِ پرقدرت، ۲ = شعلهٔ بنفش-آبی (۳۰ روز به بالا)
int streakTier(int days) {
  if (days >= 30) return 2;
  if (days >= 7) return 1;
  return 0;
}

class StreakInfo {
  const StreakInfo({
    required this.current,
    required this.best,
    required this.totalDays,
    required this.freezes,
    required this.todayCount,
    required this.doneToday,
    required this.week,
    required this.grid,
  });

  final int current, best, totalDays, freezes, todayCount;
  final bool doneToday;
  final List<DayCell> week; // ۷ روز هفتهٔ جاری (شنبه تا جمعه)
  final List<DayCell> grid; // ۵ هفته

  bool get atRisk => current > 0 && !doneToday;
  bool get broken => current == 0 && best > 0 && !doneToday;

  int? get nextMilestone {
    for (final m in kMilestones) {
      if (m.days > current) return m.days;
    }
    return null;
  }

  /// آیا امروز به یکی از نشان‌ها رسیده‌ایم؟
  bool get hitMilestoneToday =>
      doneToday && kMilestones.any((m) => m.days == current);

  static const empty = StreakInfo(
    current: 0,
    best: 0,
    totalDays: 0,
    freezes: 0,
    todayCount: 0,
    doneToday: false,
    week: [],
    grid: [],
  );
}

/// محاسبهٔ خالص (بدون اثر جانبی)
class StreakCalc {
  static StreakInfo compute({
    required Map<String, int> counts,
    required Set<String> frozen,
    required int freezes,
    required int storedBest,
    required DateTime now,
  }) {
    final today = dayOnly(now);
    bool active(DateTime d) => (counts[dayKey(d)] ?? 0) > 0;
    bool covered(DateTime d) => active(d) || frozen.contains(dayKey(d));

    // استریک جاری
    var cursor = covered(today) ? today : addDays(today, -1);
    var current = 0;
    while (covered(cursor)) {
      if (active(cursor)) current++;
      cursor = addDays(cursor, -1);
    }

    // بهترین استریک (از کل تاریخچه)
    final keys = <String>{
      for (final e in counts.entries)
        if (e.value > 0) e.key,
      ...frozen,
    }.toList()
      ..sort();
    var best = storedBest;
    var run = 0;
    DateTime? prev;
    for (final k in keys) {
      final d = DateTime.tryParse(k);
      if (d == null) continue;
      final day = dayOnly(d);
      if (prev == null || addDays(prev, 1) != day) run = 0;
      if (active(day)) run++;
      if (run > best) best = run;
      prev = day;
    }
    if (current > best) best = current;

    final totalDays = counts.values.where((v) => v > 0).length;

    DayCell cell(DateTime d) {
      final n = counts[dayKey(d)] ?? 0;
      if (d.isAfter(today)) return DayCell(d, DayStatus.future, 0);
      if (n > 0) return DayCell(d, DayStatus.active, n);
      if (frozen.contains(dayKey(d))) return DayCell(d, DayStatus.frozen, 0);
      if (d == today) return DayCell(d, DayStatus.pending, 0);
      return DayCell(d, DayStatus.missed, 0);
    }

    final weekStart = addDays(today, -persianWeekIndex(today));
    final week = [for (var i = 0; i < 7; i++) cell(addDays(weekStart, i))];
    final gridStart = addDays(weekStart, -28);
    final grid = [for (var i = 0; i < 35; i++) cell(addDays(gridStart, i))];

    return StreakInfo(
      current: current,
      best: best,
      totalDays: totalDays,
      freezes: freezes,
      todayCount: counts[dayKey(today)] ?? 0,
      doneToday: active(today),
      week: week,
      grid: grid,
    );
  }
}

/// ذخیرهٔ سپرها (روز یخ‌زده) و رکورد در حافظهٔ ساده
class StreakStore {
  StreakStore(this._p);
  final SharedPreferences _p;

  static const maxFreezes = 2;

  int get freezes => _p.getInt('st_freezes') ?? 0;
  int get _awarded => _p.getInt('st_awarded') ?? 0;
  int get _best => _p.getInt('st_best') ?? 0;
  Set<String> get _frozen => (_p.getStringList('st_frozen') ?? const <String>[]).toSet();

  /// بدون اثر جانبی؛ برای اعلان‌ها و پیش‌نمایش
  StreakInfo peek(Map<String, int> counts, DateTime now) => StreakCalc.compute(
        counts: counts,
        frozen: _frozen,
        freezes: freezes,
        storedBest: _best,
        now: now,
      );

  /// با اثر جانبی (مصرف سپر، اعطای سپر جدید، ثبت رکورد). چندبار اجرا شود نتیجه یکسان است.
  StreakInfo evaluate(Map<String, int> counts, DateTime now) {
    final today = dayOnly(now);
    final frozen = _frozen;
    var fr = freezes;
    var awarded = _awarded;
    var changed = false;

    bool active(DateTime d) => (counts[dayKey(d)] ?? 0) > 0;
    bool covered(DateTime d) => active(d) || frozen.contains(dayKey(d));

    // سپر خودکار: روزهای از دست‌رفته‌ی پیش از امروز، اگر زنجیره‌ای پشتشان باشد.
    // (بدون شرط «امروز مرور نشده»: اگر برنامه از شب قبل باز مانده بود و اولین مرورِ روز
    // پیش از این محاسبه ثبت می‌شد، سپر هرگز مصرف نمی‌شد و استریک بی‌دلیل می‌پرید.)
    {
      var gap = 0;
      var d = addDays(today, -1);
      while (!covered(d) && gap <= fr) {
        gap++;
        d = addDays(d, -1);
      }
      if (gap > 0 && gap <= fr && covered(d)) {
        for (var i = 1; i <= gap; i++) {
          frozen.add(dayKey(addDays(today, -i)));
        }
        fr -= gap;
        changed = true;
      }
    }

    var info = StreakCalc.compute(
      counts: counts,
      frozen: frozen,
      freezes: fr,
      storedBest: _best,
      now: now,
    );

    // اعطای سپر: به‌ازای هر هفته استریک (حداکثر ۲ سپر)
    final weeks = info.current ~/ 7;
    if (info.current < awarded * 7) {
      awarded = weeks;
      changed = true;
    }
    if (weeks > awarded) {
      fr = (fr + (weeks - awarded)).clamp(0, maxFreezes);
      awarded = weeks;
      changed = true;
      info = StreakCalc.compute(
        counts: counts,
        frozen: frozen,
        freezes: fr,
        storedBest: _best,
        now: now,
      );
    }

    if (changed || info.best != _best) {
      final keep = frozen.toList()..sort();
      final trimmed = keep.length > 60 ? keep.sublist(keep.length - 60) : keep;
      _p.setStringList('st_frozen', trimmed);
      _p.setInt('st_freezes', fr);
      _p.setInt('st_awarded', awarded);
      _p.setInt('st_best', info.best);
    }
    return info;
  }
}

/// پیام‌های انگیزشی (بر اساس روز سال ثابت می‌مانند تا مدام عوض نشوند)
class StreakText {
  static String _pick(List<String> list, DateTime now) {
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays;
    return list[doy % list.length];
  }

  static String headline(StreakInfo s, DateTime now) {
    if (s.doneToday) {
      return _pick(const [
        'آتش امروزت روشنه!',
        'امروز هم تمام کردی. عالی!',
        'یک روز دیگه به زنجیره اضافه شد.',
        'همین نظم، آدم رو قوی می‌کنه.',
      ], now);
    }
    if (s.atRisk) {
      return _pick(const [
        'استریکت منتظرته؛ فقط یک کارت!',
        'نذار آتش خاموش بشه.',
        'یک مرور کوتاه، زنجیره رو نجات می‌ده.',
      ], now);
    }
    if (s.broken) {
      return 'رکوردت ${s.best} روز بود. بیا دوباره بسازیمش.';
    }
    return _pick(const [
      'امروز بهترین روز برای شروعه.',
      'یک مرور کوتاه، اولین جرقه رو می‌زنه.',
      'هر زنجیره‌ی بزرگی با یک روز شروع می‌شه.',
    ], now);
  }
}
