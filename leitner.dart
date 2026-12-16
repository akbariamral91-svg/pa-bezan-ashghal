/// منطق سیستم جعبه لایتنر.
class Leitner {
  static const List<int> intervals = [1, 3, 7, 14, 30, 60];
  static const int boxCount = 6;

  /// پاسخ درست: جعبه بعدی (جعبه ششم همان‌جا می‌ماند). پاسخ اشتباه: جعبه اول.
  static int nextBox(int box, bool correct) {
    if (!correct) return 1;
    return box >= boxCount ? boxCount : box + 1;
  }

  /// زمان مرور بعدی: ابتدای روزِ (امروز + فاصله‌ی جعبه).
  static DateTime nextDue(DateTime from, int box) {
    final index = box.clamp(1, boxCount).toInt() - 1;
    return DateTime(from.year, from.month, from.day + intervals[index]);
  }

  /// ابتدای امروز؛ کارت جدید از همین لحظه آماده مرور است.
  static DateTime todayStart([DateTime? now]) {
    final n = now ?? DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}
