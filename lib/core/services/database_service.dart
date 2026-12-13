import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data/models/feedback_entry.dart';
import '../errors/failures.dart';

/// Dedicated SQLite persistence service managing `feedback.db`.
class DatabaseService {
  DatabaseService({DatabaseFactory? databaseFactory})
      : _databaseFactory = databaseFactory ?? databaseFactorySqflite;

  static const String _dbName = 'feedback.db';
  static const int _dbVersion = 1;
  static const String tableName = 'feedback_entries';

  final DatabaseFactory _databaseFactory;
  Database? _database;

  /// Initializes and opens `feedback.db` with indexed columns and schema.
  Future<Database> initDB() async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    try {
      final dbDir = await _databaseFactory.getDatabasesPath();
      final dbPath = p.join(dbDir, _dbName);
      _database = await _databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: _dbVersion,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE $tableName (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                entry_uuid TEXT NOT NULL UNIQUE,
                device_owner_name TEXT NOT NULL,
                device_owner_email TEXT NOT NULL,
                user_name TEXT NOT NULL,
                user_email TEXT NOT NULL,
                user_contact TEXT NOT NULL,
                bug_title TEXT NOT NULL,
                bug_description TEXT NOT NULL,
                user_device TEXT NOT NULL,
                media_paths TEXT NOT NULL,
                integrity_hash TEXT NOT NULL,
                sync_status TEXT NOT NULL DEFAULT 'PENDING',
                created_at TEXT NOT NULL
              )
            ''');
            await db.execute(
              'CREATE INDEX idx_feedback_created_at ON $tableName (created_at DESC)',
            );
            await db.execute(
              'CREATE INDEX idx_feedback_sync_status ON $tableName (sync_status)',
            );
          },
        ),
      );
      return _database!;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to initialize local feedback database.',
        cause: e,
      );
    }
  }

  /// Inserts a [FeedbackEntry] inside a SQLite transaction using parameterized
  /// bindings and returns the persisted record with its row ID.
  Future<FeedbackEntry> insertFeedback(FeedbackEntry entry) async {
    try {
      final db = await initDB();
      final insertedId = await db.transaction((txn) async {
        return txn.insert(
          tableName,
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      });
      return entry.copyWith(id: insertedId);
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to insert feedback entry into SQLite.',
        cause: e,
      );
    }
  }

  /// Retrieves all feedback entries ordered newest first.
  Future<List<FeedbackEntry>> getAllFeedback() async {
    try {
      final db = await initDB();
      final rows = await db.query(
        tableName,
        orderBy: 'created_at DESC',
      );
      return rows.map(FeedbackEntry.fromMap).toList();
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to load feedback entries from SQLite.',
        cause: e,
      );
    }
  }

  /// Returns the total count of stored feedback entries via parameterized query.
  Future<int> getFeedbackCount() async {
    try {
      final db = await initDB();
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $tableName',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to count stored feedback entries.',
        cause: e,
      );
    }
  }

  /// Deletes a single feedback entry by parameterized [id].
  Future<void> deleteFeedback(int id) async {
    try {
      final db = await initDB();
      await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to delete feedback entry.',
        cause: e,
      );
    }
  }

  /// Closes the open SQLite database handle.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

/// Default sqflite [DatabaseFactory] instance.
DatabaseFactory get databaseFactorySqflite => databaseFactory;
