import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

enum Outcome {
  order('Order placed'),
  followUp('Follow-up'),
  noOrder('No order'),
  closed('Shop closed');

  const Outcome(this.label);
  final String label;
}

class Visit {
  Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.time,
    this.photo,
    this.synced = false,
    this.failures = 0,
  });

  final String id, shop, note;
  final Outcome outcome;
  final DateTime time;
  final Uint8List? photo;
  final bool synced;
  final int failures;

  factory Visit.fromRow(Map<String, Object?> row) => Visit(
    id: row['id'] as String,
    shop: row['shop'] as String,
    outcome: Outcome.values.byName(row['outcome'] as String),
    note: row['note'] as String,
    time: DateTime.fromMillisecondsSinceEpoch(row['created'] as int),
    photo: row['photo'] as Uint8List?,
    synced: row['synced'] == 1,
    failures: row['failures'] as int,
  );
}

class VisitStore {
  VisitStore._(this.db);
  final Database db;

  static Future<VisitStore> open(DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          // The visit itself is the queue entry. Saving can never skip enqueueing.
          await db.execute('''
          CREATE TABLE visits (
            id TEXT PRIMARY KEY, created INTEGER NOT NULL, shop TEXT NOT NULL,
            outcome TEXT NOT NULL, note TEXT NOT NULL, photo BLOB,
            synced INTEGER NOT NULL DEFAULT 0, failures INTEGER NOT NULL DEFAULT 0,
            retryAt INTEGER NOT NULL DEFAULT 0
          )
        ''');
          await db.execute('CREATE INDEX byDay ON visits(created)');
          await db.execute('CREATE INDEX queue ON visits(synced, retryAt)');
          await db.execute('CREATE TABLE receipts (id TEXT PRIMARY KEY)');
        },
      ),
    );
    return VisitStore._(db);
  }

  Future<void> add({
    required String shop,
    required Outcome outcome,
    required String note,
    required DateTime time,
    Uint8List? photo,
  }) async {
    if (shop.trim().isEmpty) throw ArgumentError('Enter a shop name');
    await db.insert('visits', {
      'id': const Uuid().v4(),
      'created': time.millisecondsSinceEpoch,
      'shop': shop.trim(),
      'outcome': outcome.name,
      'note': note.trim(),
      'photo': photo,
    });
  }

  Future<List<Visit>> forDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final rows = await db.query(
      'visits',
      where: 'created >= ? AND created < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'created DESC, rowid DESC',
    );
    return rows.map(Visit.fromRow).toList();
  }

  Future<int> pendingCount() async => Sqflite.firstIntValue(
    await db.rawQuery('SELECT COUNT(*) FROM visits WHERE synced = 0'),
  )!;

  Future<Visit?> nextDue(DateTime now) async {
    final rows = await db.query(
      'visits',
      where: 'synced = 0 AND retryAt <= ?',
      whereArgs: [now.millisecondsSinceEpoch],
      orderBy: 'retryAt, created',
      limit: 1,
    );
    return rows.isEmpty ? null : Visit.fromRow(rows.first);
  }

  Future<void> markSynced(String id) async {
    await db.update(
      'visits',
      {'synced': 1, 'failures': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reschedule(Visit visit, DateTime retryAt) async {
    await db.update(
      'visits',
      {
        'failures': visit.failures + 1,
        'retryAt': retryAt.millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [visit.id],
    );
  }

  Future<void> retryNow() async {
    await db.update('visits', {'retryAt': 0}, where: 'synced = 0');
  }
}
