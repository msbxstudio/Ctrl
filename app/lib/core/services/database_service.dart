import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:msbx/contracts.dart';

/// Manages the application's local SQLite database.
///
/// Provides singleton access, database initialization, migrations,
/// initial data seeding, and resource disposal.
///
/// Supports concurrent initialization, idempotent disposal,
/// and recreation after disposal.
final class DatabaseService implements Disposable {
  /// Creates a database service with deferred initialization.
  new _();

  /// Name of the application's SQLite database file.
  static const String _databaseName = 'ctrl.db';

  static DatabaseService? _instance;

  Database? _database;

  Future<void>? _initialization;
  Future<void>? _disposal;

  bool _initialized = false;
  bool _disposed = false;

  /// Whether the database has been initialized successfully.
  bool get isInitialized => _initialized && !_disposed;

  /// Whether disposal has been requested.
  @override
  bool get isDisposed => _disposed;

  /// Returns the initialized singleton instance.
  ///
  /// Throws a [StateError] if the service has not been initialized
  /// or has been disposed.
  static DatabaseService get instance {
    final instance = _instance;

    if (instance == null || !instance.isInitialized) {
      throw StateError('Database service is not initialized.');
    }

    return instance;
  }

  /// Returns the initialized SQLite database.
  ///
  /// Throws a [StateError] if the service has not been initialized
  /// or has been disposed.
  Database get _service {
    if (_disposed) {
      throw StateError('Database service has been disposed.');
    }

    if (!_initialized) {
      throw StateError('Database service has not been initialized.');
    }

    return _database!;
  }

  /// Initializes the singleton database service.
  ///
  /// Concurrent calls share the same initialization operation.
  /// Waits for pending disposal before creating a new instance.
  ///
  /// Failed initialization releases acquired resources.
  static Future<void> initialize() {
    final current = _instance;

    if (current != null) {
      if (current._disposed) {
        return current.dispose().then((_) => initialize());
      }

      return current._initialization ?? Future<void>.value();
    }

    final instance = DatabaseService._();
    _instance = instance;

    return instance._initialization = instance._initialize();
  }

  Future<void> _initialize() async {
    Database? database;

    try {
      database = await _openDatabase();

      if (_disposed) {
        throw StateError(
          'Database service was disposed during initialization.',
        );
      }

      await _seedDatabase(database);

      if (_disposed) {
        throw StateError(
          'Database service was disposed during initialization.',
        );
      }

      _database = database;
      _initialized = true;
    } catch (_) {
      _initialized = false;
      _disposed = true;

      if (database != null) {
        try {
          await database.close();
        } catch (_) {
          // Preserve the original initialization error.
        }
      }

      if (identical(_instance, this)) {
        _instance = null;
      }

      rethrow;
    }
  }

  /// Returns the path to the application's SQLite database.
  static Future<String> _getDatabasePath() async {
    final directory = await getDatabasesPath();
    return join(directory, _databaseName);
  }

  /// Opens the SQLite database and configures its schema.
  ///
  /// Creates the database if necessary and applies registered
  /// migrations when upgrading from an older version.
  static Future<Database> _openDatabase() async {
    final path = await _getDatabasePath();

    return openDatabase(
      path,
      version: _DatabaseConfiguration.version,
      onCreate: _DatabaseConfiguration.onCreate,
      onUpgrade: _DatabaseConfiguration.onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
    );
  }

  /// Synchronizes bundled levels and initializes the default player.
  ///
  /// Existing level progress is preserved. Level content and display
  /// order are updated to match the bundled JSON data.
  ///
  /// All changes are performed within a single transaction.
  static Future<void> _seedDatabase(Database database) async {
    final jsonString = await rootBundle.loadString('assets/data/levels.json');

    final jsonData = jsonDecode(jsonString) as List<dynamic>;

    await database.transaction((txn) => _seedRows(txn, jsonData));
  }

  static Future<void> _seedRows(
    DatabaseExecutor txn,
    List<dynamic> jsonData,
  ) async {
    for (var index = 0; index < jsonData.length; index++) {
      final data = jsonData[index] as Map<String, dynamic>;
      final id = data['id'] as int;

      final values = <String, Object?>{
        'type': data['type'],
        'keyboard': data['keyboard'],
        'question': jsonEncode(data['question']),
        'answer': data['answer'],
        'hint': data['hint'] != null ? jsonEncode(data['hint']) : null,
        'options': jsonEncode(data['options']),
        'sort_order': index + 1,
      };

      final updated = await txn.update(
        'levels',
        values,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (updated == 0) {
        await txn.insert('levels', {'id': id, ...values});
      }
    }

    await txn.insert('players', {
      'id': 1,
      'name': 'Player',
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Disposes the service and releases its database connection.
  ///
  /// Waits for pending initialization before closing the database.
  /// Concurrent calls share the same disposal operation.
  ///
  /// A disposed instance cannot be initialized again.
  @override
  Future<void> dispose() {
    return _disposal ??= _dispose();
  }

  Future<void> _dispose() async {
    _disposed = true;
    _initialized = false;

    try {
      await _initialization;
    } catch (_) {
      // Initialization failures already release acquired resources.
    }

    final database = _database;
    _database = null;

    try {
      await database?.close();
    } finally {
      if (identical(_instance, this)) {
        _instance = null;
      }
    }
  }

  /// Runs database operations atomically without exposing the database connection.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return _service.transaction(action);
  }

  /// Queries rows from the specified [table].
  ///
  /// Supports column selection, filtering, grouping, ordering,
  /// and pagination.
  ///
  /// Returns a list of column-value maps.
  ///
  /// Throws a [StateError] if the service is not initialized
  /// or has been disposed.
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) {
    return _service.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  /// Inserts [values] into the specified [table].
  ///
  /// Returns the inserted row ID or the result defined by
  /// the selected [conflictAlgorithm].
  ///
  /// Throws a [StateError] if the service is not initialized
  /// or has been disposed.
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) {
    return _service.insert(
      table,
      values,
      nullColumnHack: nullColumnHack,
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  /// Updates rows in the specified [table] with [values].
  ///
  /// Returns the number of affected rows.
  /// Omitting [where] may update every row.
  ///
  /// Throws a [StateError] if the service is not initialized
  /// or has been disposed.
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) {
    return _service.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  /// Deletes rows from the specified [table].
  ///
  /// Returns the number of deleted rows.
  /// Omitting [where] may delete every row.
  ///
  /// Throws a [StateError] if the service is not initialized
  /// or has been disposed.
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) {
    return _service.delete(table, where: where, whereArgs: whereArgs);
  }

  /// Resets the local database to its initial state.
  ///
  /// Removes gameplay data and restores the bundled catalog atomically.
  /// A failed reset rolls back and leaves the existing database usable.
  ///
  /// Preserves the service instance and its lifecycle state.
  ///
  /// Permanently removes all locally stored data.
  ///
  /// Must not run concurrently with other database operations,
  /// initialization, disposal, or another reset.
  static Future<void> resetLocalData() async {
    final current = _instance;
    if (current != null && current.isInitialized) {
      await current.reset();
    } else {
      await current?.dispose();
      await deleteDatabase(await _getDatabasePath());
      await initialize();
    }
  }

  Future<void> reset() async {
    if (!isInitialized) {
      throw StateError('Database service is not initialized.');
    }

    await _service.transaction((txn) async {
      await txn.delete('level_progresses');
      await txn.delete('players');
      await txn.delete('levels');
      final jsonData = jsonDecode(
        await rootBundle.loadString('assets/data/levels.json'),
      ) as List<dynamic>;
      await _seedRows(txn, jsonData);
    });
  }
}

/// Defines the SQLite database schema and its versioned migrations.
///
/// Creates the current application tables and upgrades older schemas
/// while preserving existing data.
final class _DatabaseConfiguration {
  /// Current database schema version.
  static const int version = 3;

  /// Creates the current database schema for new installations.
  ///
  /// Defines the levels, level progresses, and players tables with their
  /// corresponding constraints and relationships.
  static Future<void> onCreate(Database db, int _) async {
    // 1. Table: levels
    await db.execute('''
      CREATE TABLE IF NOT EXISTS levels (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        type TEXT NOT NULL,
        keyboard TEXT NOT NULL,
        question TEXT NOT NULL DEFAULT '{}',
        answer TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        hint TEXT NULL,
        options TEXT NOT NULL DEFAULT '[]'
      );
    ''');

    // 2. Table: level_progresses
    await db.execute('''
      CREATE TABLE IF NOT EXISTS level_progresses (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        attempts INTEGER NOT NULL DEFAULT 0,
        time_ms INTEGER NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        level_id INTEGER NOT NULL UNIQUE,

        FOREIGN KEY(level_id)
          REFERENCES levels(id)
          ON DELETE CASCADE
      );
    ''');

    // 3. Table: players
    await db.execute('''
      CREATE TABLE IF NOT EXISTS players (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT NULL,
        last_active_at TEXT NULL,
        name TEXT NOT NULL,
        streak_days INTEGER NOT NULL DEFAULT 0
      );
    ''');
  }

  /// Applies schema changes when upgrading the database.
  ///
  /// Receives the previous [oldVersion] and target [newVersion].
  ///
  /// Version 2 upgrades the published version 1: pluralizes table names,
  /// adds level ordering, and removes the obsolete player level.
  /// sqflite runs this callback inside a transaction.
  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await db.execute('ALTER TABLE level RENAME TO levels;');
      await db.execute(
        'ALTER TABLE level_progress RENAME TO level_progresses;',
      );
      await db.execute('ALTER TABLE player RENAME TO players;');

      // 1. Add level ordering.
      await db.execute('''
        ALTER TABLE levels
        ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0;
      ''');

      // 2. Create the new players table.
      await db.execute('''
        CREATE TABLE players_new (
          id INTEGER PRIMARY KEY,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT NULL,
          last_active_at TEXT NULL,
          name TEXT NOT NULL,
          streak_days INTEGER NOT NULL DEFAULT 0
        );
      ''');

      // 3. Preserve existing player data.
      await db.execute('''
        INSERT INTO players_new (
          id, created_at, updated_at, last_active_at,
          name, streak_days
        )
        SELECT
          id, created_at, updated_at, last_active_at,
          name, streak_days
        FROM players;
      ''');

      // 4. Replace the previous table.
      await db.execute('DROP TABLE players;');

      await db.execute('''
        ALTER TABLE players_new RENAME TO players;
      ''');
    }

    if (oldVersion < 3 && newVersion >= 3) {
      // Keep the original ID, earliest creation, highest attempt count and best
      // completed time. Duplicate rows can be snapshots of the same session,
      // so summing attempts would double-count those snapshots.
      final duplicates = await db.rawQuery('''
        SELECT level_id, MIN(id) AS keep_id, MIN(created_at) AS created_at,
          MAX(attempts) AS attempts, MAX(is_completed) AS is_completed,
          CASE WHEN MAX(is_completed) = 1
            THEN MIN(CASE WHEN is_completed = 1 THEN time_ms END)
            ELSE MAX(time_ms) END AS time_ms
        FROM level_progresses
        GROUP BY level_id HAVING COUNT(*) > 1
      ''');
      for (final row in duplicates) {
        await db.update(
          'level_progresses',
          {
            'created_at': row['created_at'],
            'attempts': row['attempts'],
            'is_completed': row['is_completed'],
            'time_ms': row['time_ms'],
          },
          where: 'id = ?',
          whereArgs: [row['keep_id']],
        );
        await db.delete(
          'level_progresses',
          where: 'level_id = ? AND id != ?',
          whereArgs: [row['level_id'], row['keep_id']],
        );
      }
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS level_progresses_level_id_unique '
        'ON level_progresses(level_id)',
      );
    }
  }
}
