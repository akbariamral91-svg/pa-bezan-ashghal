import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../core/leitner.dart';
import 'json_import.dart';

part 'database.g.dart';

class Lessons extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Topics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get lessonId =>
      integer().references(Lessons, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 100)();
}

@DataClassName('FlashCard')
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get front => text().withDefault(const Constant(''))();
  TextColumn get back => text().withDefault(const Constant(''))();
  TextColumn get frontImage => text().nullable()();
  TextColumn get backImage => text().nullable()();
  IntColumn get box => integer().withDefault(const Constant(1))();
  DateTimeColumn get nextReview => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  // عمداً بدون کلید خارجی (FK): با حذف کارت/مبحث/درس، تاریخچهٔ مرور (استریک، دقت، آمار)
  // نباید پاک شود. با FK+cascade، حذف یک درس روزهای فعال و استریک را از بین می‌برد.
  IntColumn get cardId => integer()();
  BoolColumn get correct => boolean()();
  DateTimeColumn get reviewedAt => dateTime().withDefault(currentDateAndTime)();
}

class Stats {
  const Stats({
    required this.total,
    required this.due,
    required this.reviews,
    required this.correct,
    required this.today,
    required this.boxes,
  });
  final int total, due, reviews, correct, today;
  final List<int> boxes; // طول ۶
  int get learned => boxes[5];
  double get accuracy => reviews == 0 ? 0 : correct / reviews;
}

@DriftDatabase(tables: [Lessons, Topics, Cards, ReviewLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'flashmind'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // حذف کلید خارجی review_logs.card_id (بازسازی جدول با همان داده‌ها)
            await m.alterTable(TableMigration(reviewLogs));
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // ایندکس‌ها برای سرعت: جست‌وجوی کارت‌های موعددار و آمار
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_cards_next_review ON cards(next_review)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_cards_topic ON cards(topic_id)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_cards_box ON cards(box)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_topics_lesson ON topics(lesson_id)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_logs_reviewed ON review_logs(reviewed_at)');
        },
      );

  void _removeFiles(Iterable<String?> paths) {
    for (final p in paths) {
      if (p == null) continue;
      try {
        final f = File(p);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
  }

  // ───────────── درس‌ها ─────────────
  Stream<List<Lesson>> watchLessons() => (select(lessons)
        ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
      .watch();

  Future<int> addLesson(String name, String? imagePath) => into(lessons)
      .insert(LessonsCompanion.insert(name: name, imagePath: Value(imagePath)));

  Future<void> updateLesson(int id, String name, String? imagePath) async {
    final old =
        await (select(lessons)..where((t) => t.id.equals(id))).getSingleOrNull();
    await (update(lessons)..where((t) => t.id.equals(id))).write(
      LessonsCompanion(name: Value(name), imagePath: Value(imagePath)),
    );
    if (old?.imagePath != null && old!.imagePath != imagePath) {
      _removeFiles([old.imagePath]);
    }
  }

  Future<void> deleteLesson(int id) async {
    final lesson =
        await (select(lessons)..where((t) => t.id.equals(id))).getSingleOrNull();
    final files = <String?>[lesson?.imagePath];
    final q = select(cards).join(
        [innerJoin(topics, topics.id.equalsExp(cards.topicId))])
      ..where(topics.lessonId.equals(id));
    for (final row in await q.get()) {
      final c = row.readTable(cards);
      files..add(c.frontImage)..add(c.backImage);
    }
    await (delete(lessons)..where((t) => t.id.equals(id))).go();
    _removeFiles(files);
  }

  // ───────────── مباحث ─────────────
  Stream<List<Topic>> watchTopics(int lessonId) => (select(topics)
        ..where((t) => t.lessonId.equals(lessonId))
        ..orderBy([(t) => OrderingTerm.asc(t.id)]))
      .watch();

  Future<int> addTopic(int lessonId, String name) =>
      into(topics).insert(TopicsCompanion.insert(lessonId: lessonId, name: name));

  Future<void> renameTopic(int id, String name) =>
      (update(topics)..where((t) => t.id.equals(id)))
          .write(TopicsCompanion(name: Value(name)));

  Future<void> deleteTopic(int id) async {
    final list = await (select(cards)..where((t) => t.topicId.equals(id))).get();
    await (delete(topics)..where((t) => t.id.equals(id))).go();
    _removeFiles([for (final c in list) ...[c.frontImage, c.backImage]]);
  }

  // ───────────── کارت‌ها ─────────────
  Stream<List<FlashCard>> watchCards(int topicId) => (select(cards)
        ..where((t) => t.topicId.equals(topicId))
        ..orderBy([(t) => OrderingTerm.asc(t.id)]))
      .watch();

  Future<int> addCard(int topicId, String front, String back,
          {String? frontImage, String? backImage}) =>
      into(cards).insert(CardsCompanion.insert(
        topicId: topicId,
        front: Value(front),
        back: Value(back),
        frontImage: Value(frontImage),
        backImage: Value(backImage),
        nextReview: Leitner.todayStart(),
      ));

  Future<void> updateCard(FlashCard old, String front, String back,
      {String? frontImage, String? backImage}) async {
    await (update(cards)..where((t) => t.id.equals(old.id))).write(
      CardsCompanion(
        front: Value(front),
        back: Value(back),
        frontImage: Value(frontImage),
        backImage: Value(backImage),
      ),
    );
    if (old.frontImage != null && old.frontImage != frontImage) {
      _removeFiles([old.frontImage]);
    }
    if (old.backImage != null && old.backImage != backImage) {
      _removeFiles([old.backImage]);
    }
  }

  Future<void> deleteCard(FlashCard c) async {
    await (delete(cards)..where((t) => t.id.equals(c.id))).go();
    _removeFiles([c.frontImage, c.backImage]);
  }

  Future<void> importCards(int topicId, List<ImportCard> list) async {
    final due = Leitner.todayStart();
    await batch((b) {
      b.insertAll(cards, [
        for (final c in list)
          CardsCompanion.insert(
            topicId: topicId,
            front: Value(c.front),
            back: Value(c.back),
            nextReview: due,
          ),
      ]);
    });
  }

  // ───────────── مرور ─────────────
  Future<List<FlashCard>> dueCards({int? lessonId, int? topicId}) async {
    final now = DateTime.now();
    Expression<bool> cond = cards.nextReview.isSmallerOrEqualValue(now);
    if (topicId != null) cond = cond & cards.topicId.equals(topicId);
    if (lessonId != null) cond = cond & topics.lessonId.equals(lessonId);
    final q = select(cards).join(
        [innerJoin(topics, topics.id.equalsExp(cards.topicId))])
      ..where(cond)
      ..orderBy([OrderingTerm.asc(cards.box), OrderingTerm.asc(cards.nextReview)]);
    final rows = await q.get();
    return rows.map((r) => r.readTable(cards)).toList();
  }

  Future<void> answerCard(FlashCard card, bool correct) => transaction(() async {
        final now = DateTime.now();
        final newBox = Leitner.nextBox(card.box, correct);
        await (update(cards)..where((t) => t.id.equals(card.id))).write(
          CardsCompanion(
            box: Value(newBox),
            nextReview: Value(Leitner.nextDue(now, newBox)),
          ),
        );
        await into(reviewLogs).insert(ReviewLogsCompanion.insert(
          cardId: card.id,
          correct: correct,
          reviewedAt: Value(now),
        ));
      });

  Future<int> countDueBefore(DateTime when) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM cards WHERE next_review <= ?',
      variables: [Variable.withDateTime(when)],
    ).getSingle();
    return row.read<int>('n');
  }

  // ───────────── شمارنده‌ها و آمار ─────────────
  Map<int, int> _toMap(List<QueryRow> rows) =>
      {for (final r in rows) r.read<int>('k'): r.read<int>('n')};

  Stream<Map<int, int>> watchTopicCardCounts() => customSelect(
        'SELECT topic_id AS k, COUNT(*) AS n FROM cards GROUP BY topic_id',
        readsFrom: {cards},
      ).watch().map(_toMap);

  Stream<Map<int, int>> watchLessonCardCounts() => customSelect(
        'SELECT t.lesson_id AS k, COUNT(c.id) AS n FROM cards c '
        'JOIN topics t ON t.id = c.topic_id GROUP BY t.lesson_id',
        readsFrom: {cards, topics},
      ).watch().map(_toMap);

  Stream<Map<int, int>> watchLessonDueCounts() => customSelect(
        'SELECT t.lesson_id AS k, COUNT(c.id) AS n FROM cards c '
        'JOIN topics t ON t.id = c.topic_id WHERE c.next_review <= ? '
        'GROUP BY t.lesson_id',
        variables: [Variable.withDateTime(DateTime.now())],
        readsFrom: {cards, topics},
      ).watch().map(_toMap);

  /// تعداد مرور هر روز (کلید: yyyy-MM-dd به وقت محلی) برای استریک
  Stream<Map<String, int>> watchDailyCounts() => customSelect(
        "SELECT strftime('%Y-%m-%d', reviewed_at, 'unixepoch', 'localtime') AS d, "
        'COUNT(*) AS n FROM review_logs GROUP BY d',
        readsFrom: {reviewLogs},
      ).watch().map((rows) => {
            for (final r in rows) r.read<String>('d'): r.read<int>('n'),
          });

  Future<Map<String, int>> dailyCounts() async {
    final rows = await customSelect(
      "SELECT strftime('%Y-%m-%d', reviewed_at, 'unixepoch', 'localtime') AS d, "
      'COUNT(*) AS n FROM review_logs GROUP BY d',
      readsFrom: {reviewLogs},
    ).get();
    return {for (final r in rows) r.read<String>('d'): r.read<int>('n')};
  }

  Stream<Stats> watchStats() {
    final now = DateTime.now();
    final boxSql = [
      for (var b = 1; b <= 6; b++) '(SELECT COUNT(*) FROM cards WHERE box = $b) AS b$b'
    ].join(', ');
    return customSelect(
      'SELECT '
      '(SELECT COUNT(*) FROM cards) AS total, '
      '(SELECT COUNT(*) FROM cards WHERE next_review <= ?) AS due, '
      '(SELECT COUNT(*) FROM review_logs) AS reviews, '
      '(SELECT COUNT(*) FROM review_logs WHERE correct = 1) AS correct, '
      '(SELECT COUNT(*) FROM review_logs WHERE reviewed_at >= ?) AS today, '
      '$boxSql',
      variables: [
        Variable.withDateTime(now),
        Variable.withDateTime(Leitner.todayStart(now)),
      ],
      readsFrom: {cards, reviewLogs},
    ).watch().map((rows) {
      final r = rows.first;
      return Stats(
        total: r.read<int>('total'),
        due: r.read<int>('due'),
        reviews: r.read<int>('reviews'),
        correct: r.read<int>('correct'),
        today: r.read<int>('today'),
        boxes: [for (var b = 1; b <= 6; b++) r.read<int>('b$b')],
      );
    });
  }
}
