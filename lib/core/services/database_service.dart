import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../errors/failures.dart';
import '../../data/models/feedback_entry.dart';

/// Low-level SQLite persistence service for [FeedbackEntry] records.
class DatabaseService {
  DatabaseService({DatabaseFactory? databaseFactory})
      : _databaseFactory = databaseFactory ?? databaseFactorySqflite;

  static const String _dbName = 'remoeward_feedback.db';
  static const int _dbVersion = 1;
  static const String tableName = 'feedback_entries';

  final DatabaseFactory _databaseFactory;
  Database? _database;

  Future<Database> get database async {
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
                user_id TEXT NOT NULL,
                reporter_name TEXT NOT NULL,
                reporter_email TEXT NOT NULL,
                category TEXT NOT NULL,
                severity TEXT NOT NULL,
                title TEXT NOT NULL,
                description TEXT NOT NULL,
                steps_to_reproduce TEXT,
                media_paths TEXT NOT NULL,
                device_model TEXT NOT NULL,
                os_version TEXT NOT NULL,
                app_version TEXT NOT NULL,
                checksum TEXT NOT NULL,
                created_at TEXT NOT NULL
              )
            ''');
            await db.execute(
              'CREATE INDEX idx_feedback_created_at ON $tableName (created_at DESC)',
            );
          },
        ),
      );
      return _database!;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to open local feedback database.',
        cause: e,
      );
    }
  }

  /// Inserts a [FeedbackEntry] and returns the persisted row with generated ID.
  Future<FeedbackEntry> insertFeedback(FeedbackEntry entry) async {
    try {
      final db = await database;
      final id = await db.insert(
        tableName,
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return entry.copyWith(id: id);
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to save feedback entry to SQLite.',
        cause: e,
      );
    }
  }

  /// Retrieves all stored feedback entries ordered newest first.
  Future<List<FeedbackEntry>> getAllFeedback() async {
    try {
      final db = await database;
      final rows = await db.query(
        tableName,
        orderBy: 'created_at DESC',
      );
      return rows.map(FeedbackEntry.fromMap).toList();
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to query feedback entries from SQLite.',
        cause: e,
      );
    }
  }

  /// Returns total number of persisted feedback records.
  Future<int> getFeedbackCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) FROM $tableName');
      return Sqflite.firstIntValue(result) ?? 0;
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to count feedback entries.',
        cause: e,
      );
    }
  }

  /// Deletes a feedback record by [id].
  Future<void> deleteFeedback(int id) async {
    try {
      final db = await database;
      await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
    } on DbFailure {
      rethrow;
    } catch (e) {
      throw DbFailure(
        message: 'Failed to delete feedback entry.',
        cause: e,
      );
    }
  }

  /// Closes the underlying SQLite connection.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

/// Default sqflite factory delegating to top-level sqflite functions.
DatabaseFactory get databaseFactorySqflite => databaseFactory;
