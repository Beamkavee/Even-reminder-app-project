import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/reminder_event.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const String _eventsTable = 'events';

  late final Future<Database> _database = _openDatabase();

  Future<Database> get database => _database;

  Future<Database> _openDatabase() async {
    final databasesDirectory = await getDatabasesPath();
    final databasePath = path.join(databasesDirectory, 'event_reminder.db');

    return openDatabase(
      databasePath,
      version: 2,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_eventsTable (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            created_at TEXT NOT NULL,
            target_date_time TEXT NOT NULL,
            status TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            'ALTER TABLE $_eventsTable RENAME TO events_legacy',
          );
          await database.execute('''
            CREATE TABLE $_eventsTable (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT NOT NULL,
              created_at TEXT NOT NULL,
              target_date_time TEXT NOT NULL,
              status TEXT NOT NULL
            )
          ''');
          await database.execute('''
            INSERT INTO $_eventsTable (
              id, title, description, created_at, target_date_time, status
            )
            SELECT
              CAST(id AS TEXT),
              title,
              description,
              created_at,
              target_date_time,
              CASE
                WHEN status IN ('completed', 'failed') THEN status
                ELSE 'pending'
              END
            FROM events_legacy
          ''');
          await database.execute('DROP TABLE events_legacy');
        }
      },
    );
  }

  Future<int> insertEvent(ReminderEvent event) async {
    final db = await database;
    return db.insert(_eventsTable, event.toMap());
  }

  Future<List<ReminderEvent>> getAllEvents() async {
    final db = await database;
    final rows = await db.query(_eventsTable, orderBy: 'target_date_time ASC');
    return rows
        .map((row) => ReminderEvent.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<List<ReminderEvent>> getPendingEventsSorted() async {
    final db = await database;
    final rows = await db.query(
      _eventsTable,
      where: 'status = ?',
      whereArgs: [EventStatus.pending.toDbValue()],
      orderBy: 'target_date_time ASC',
    );
    return rows
        .map((row) => ReminderEvent.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<List<ReminderEvent>> getHistoryEvents() async {
    final db = await database;
    final rows = await db.query(
      _eventsTable,
      where: 'status IN (?, ?)',
      whereArgs: [
        EventStatus.completed.toDbValue(),
        EventStatus.failed.toDbValue(),
      ],
      orderBy: 'target_date_time DESC',
    );
    return rows
        .map((row) => ReminderEvent.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<int> updateEventStatus(String id, EventStatus status) async {
    final db = await database;
    return db.update(
      _eventsTable,
      {'status': status.toDbValue()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> markOverdueEventsAsFailed(DateTime now) async {
    final db = await database;

    return db.transaction((transaction) async {
      final pendingRows = await transaction.query(
        _eventsTable,
        columns: ['id', 'target_date_time'],
        where: 'status = ?',
        whereArgs: [EventStatus.pending.toDbValue()],
      );

      var updatedCount = 0;
      for (final row in pendingRows) {
        final id = row['id'];
        final targetDateTimeValue = row['target_date_time'];
        if (id is! String || targetDateTimeValue is! String) {
          continue;
        }

        final targetDateTime = DateTime.tryParse(targetDateTimeValue);
        if (targetDateTime == null ||
            !targetDateTime.add(const Duration(hours: 24)).isBefore(now)) {
          continue;
        }

        updatedCount += await transaction.update(
          _eventsTable,
          {'status': EventStatus.failed.toDbValue()},
          where: 'id = ? AND status = ?',
          whereArgs: [id, EventStatus.pending.toDbValue()],
        );
      }

      return updatedCount;
    });
  }
}
