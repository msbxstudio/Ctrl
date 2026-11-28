import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:msbx/exceptions.dart';

import 'package:ctrl/core/services.dart';
import 'package:ctrl/features/home.dart';
import 'package:ctrl/features/level.dart';
import 'package:ctrl/features/settings.dart';

import 'level_progress_test.dart' show createPublishedDatabase;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  DatabaseService? service;
  Future<Database> openTestDatabase() =>
      openDatabase('${directory.path}/ctrl.db');

  final containers = <ProviderContainer>[];
  ProviderContainer container() {
    final value = ProviderContainer();
    containers.add(value);
    return value;
  }

  LevelProgressRepository progress() => LevelProgressRepositoryImpl(
    LocalLevelProgressDataSourceImpl(service!),
  );
  Future<void> initialize() async {
    await DatabaseService.initialize();
    service = DatabaseService.instance;
  }

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('ctrl_regression_');
    await databaseFactory.setDatabasesPath(directory.path);
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() async {
    for (final value in containers) {
      value.dispose();
    }
    containers.clear();
    await service?.dispose();
    service = null;
    await directory.delete(recursive: true);
  });

  test('home supports completion of the entire catalog', () async {
    await initialize();
    await (await openTestDatabase()).execute(
      'INSERT INTO level_progresses (level_id, is_completed) SELECT id, 1 FROM levels',
    );
    final c = container();
    c.listen(homeControllerProvider, (_, _) {});
    final state = await c.read(homeControllerProvider.future);
    expect(state.currentLevel, isNull);
    expect(state.solvedPuzzles, 125);
  });

  test('list, current and next level follow order with sparse IDs', () async {
    await initialize();
    await service!.update('levels', {'id': 900}, where: 'id = 1');
    await service!.update('levels', {'sort_order': 0}, where: 'id = 125');
    final levels = LocalLevelDataSourceImpl(service!);
    expect((await levels.findAll()).take(2).map((level) => level.id), [
      125,
      900,
    ]);
    expect((await levels.findCurrent())!.id, 125);
    final c = container();
    c.listen(levelControllerProvider(125), (_, _) {});
    expect(
      (await c.read(levelControllerProvider(125).future)).nextLevelId,
      900,
    );
  });

  test('level models round-trip questions and hints through SQLite', () async {
    await initialize();
    final source = LocalLevelDataSourceImpl(service!);
    final model = (await source.findById(1))!;
    await source.save(LevelModel.fromEntity(model.toEntity()));
    final reloaded = (await source.findById(1))!;
    expect(reloaded.question.value, model.question.value);
    expect(reloaded.hint?.value, model.hint?.value);
    expect(reloaded.options, model.options);
  });

  test('completion refreshes already observed home and level list', () async {
    await initialize();
    final c = container();
    c.listen(homeControllerProvider, (_, _) {});
    c.listen(levelsControllerProvider, (_, _) {});
    c.listen(levelControllerProvider(1), (_, _) {});
    c.listen(checkAnswerMutationProvider, (_, _) {});
    await c.read(homeControllerProvider.future);
    await c.read(levelsControllerProvider.future);
    final initial = await c.read(levelControllerProvider(1).future);
    expect(
      await c
          .read(levelControllerProvider(1).notifier)
          .checkAnswer(initial.level.answer),
      isTrue,
    );
    expect((await c.read(homeControllerProvider.future)).solvedPuzzles, 1);
    expect((await c.read(levelsControllerProvider.future)).currentLevel!.id, 2);
  });

  test(
    'failed player update rolls back completion, attempts and time',
    () async {
      await initialize();
      final created = await progress().create(
        levelId: 1,
        attempts: 0,
        ellapsedTime: 0,
      );
      await (await openTestDatabase()).execute('''
      CREATE TRIGGER fail_player BEFORE UPDATE ON players
      BEGIN SELECT RAISE(ABORT, 'simulated write failure'); END
    ''');
      await expectLater(
        progress().recordAnswer(created.id, correct: true, elapsedTime: 2000),
        throwsA(isA<UnknownException>()),
      );
      final unchanged = await progress().getOne(LevelProgressById(created.id));
      expect(unchanged.completed, isFalse);
      expect(unchanged.attempts, 0);
      expect(unchanged.ellapsedTime, 0);
      expect((await service!.query('players')).single['streak_days'], 0);
      await (await openTestDatabase()).execute('DROP TRIGGER fail_player');
      await progress().recordAnswer(
        created.id,
        correct: true,
        elapsedTime: 2000,
      );
      expect((await service!.query('players')).single['streak_days'], 1);
    },
  );

  test(
    'duplicate UI submits are ignored and storage increments are atomic',
    () async {
      await initialize();
      final c = container();
      c.listen(levelControllerProvider(1), (_, _) {});
      c.listen(checkAnswerMutationProvider, (_, _) {});
      final state = await c.read(levelControllerProvider(1).future);
      final controller = c.read(levelControllerProvider(1).notifier);
      await Future.wait([
        controller.checkAnswer('wrong'),
        controller.checkAnswer('wrong'),
      ]);
      expect(
        (await progress().getOne(LevelProgressById(state.progress.id)))
            .attempts,
        1,
      );
      await Future.wait([
        progress().recordAnswer(
          state.progress.id,
          correct: false,
          elapsedTime: 0,
        ),
        progress().recordAnswer(
          state.progress.id,
          correct: false,
          elapsedTime: 0,
        ),
      ]);
      expect(
        (await progress().getOne(LevelProgressById(state.progress.id)))
            .attempts,
        3,
      );
    },
  );

  test(
    'version 1 duplicate snapshots merge and become unique in version 3',
    () async {
      final path = '${directory.path}/ctrl.db';
      await createPublishedDatabase(path);
      final legacy = await openDatabase(path);
      await legacy.insert('level_progress', {
        'id': 43,
        'level_id': 1,
        'attempts': 9,
        'is_completed': 1,
        'time_ms': 1000,
        'created_at': '2026-11-21T00:00:00',
      });
      await legacy.close();
      await initialize();
      final merged = await progress().getOne(LevelProgressByLevelId(1));
      expect(await (await openTestDatabase()).getVersion(), 3);
      expect(merged.id, 42);
      expect(merged.createdAt, DateTime(2026, 11, 20));
      expect(merged.attempts, 9);
      expect(merged.completed, isTrue);
      expect(merged.ellapsedTime, 1000);
      expect(await LocalLevelDataSourceImpl(service!).countCompleted(), 1);
      await expectLater(
        service!.insert('level_progresses', {'level_id': 1}),
        throwsException,
      );
      expect(
        await (await openTestDatabase()).rawQuery('PRAGMA foreign_key_check'),
        isEmpty,
      );
    },
  );

  test('already installed version 2 receives the unique index', () async {
    await initialize();
    await service!.dispose();
    service = null;
    final legacy = await openDatabase('${directory.path}/ctrl.db');
    await legacy.execute('DROP TABLE level_progresses');
    await legacy.execute('''CREATE TABLE level_progresses (
      id INTEGER PRIMARY KEY, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      attempts INTEGER NOT NULL DEFAULT 0, time_ms INTEGER,
      is_completed INTEGER NOT NULL DEFAULT 0, level_id INTEGER NOT NULL,
      FOREIGN KEY(level_id) REFERENCES levels(id) ON DELETE CASCADE)''');
    for (var id = 1; id <= 2; id++) {
      await legacy.insert('level_progresses', {
        'id': id,
        'level_id': 1,
        'attempts': id,
      });
    }
    await legacy.setVersion(2);
    await legacy.close();
    await initialize();
    expect(await (await openTestDatabase()).getVersion(), 3);
    expect(await service!.query('level_progresses'), hasLength(1));
    await expectLater(
      service!.insert('level_progresses', {'level_id': 1}),
      throwsException,
    );
    await service!.dispose();
    await initialize();
    expect((await progress().getOne(LevelProgressByLevelId(1))).attempts, 2);
  });

  test('reset restores defaults and a fresh playable database', () async {
    await initialize();
    final created = await progress().create(
      levelId: 1,
      attempts: 1,
      ellapsedTime: 100,
    );
    await progress().update(created.id, isCompleted: true);
    final prefs = PreferencesRepositoryImpl(
      SharedPreferencesDataSourceImpl(await SharedPreferences.getInstance()),
    );
    final notifier = PreferencesNotifier(prefs);
    addTearDown(notifier.dispose);
    await notifier.setLanguage(AppLanguage.es);
    await notifier.setAllowSounds(false);
    await DatabaseService.resetLocalData();
    await notifier.reset();
    expect((await prefs.get()).language, AppLanguage.en);
    expect((await prefs.get()).allowSounds, isTrue);
    expect(await service!.query('level_progresses'), isEmpty);
    expect((await LocalLevelDataSourceImpl(service!).findCurrent())!.id, 1);
    expect((await service!.query('players')).single['name'], 'Player');
    await service!.dispose();
    await initialize();
    expect(await service!.query('level_progresses'), isEmpty);
  });

  test('partial old preferences retain stored values', () async {
    SharedPreferences.setMockInitialValues({'language': 'ES'});
    final source = SharedPreferencesDataSourceImpl(
      await SharedPreferences.getInstance(),
    );
    expect((await source.get())!.language, AppLanguage.es);
    expect((await source.get())!.allowSounds, isTrue);
    await source.delete();
    expect(await source.get(), isNull);
  });
  test(
    'failed reset rolls back without closing the working database',
    () async {
      await initialize();
      await progress().create(levelId: 1, attempts: 3, ellapsedTime: 500);
      await (await openTestDatabase()).execute(
        '''CREATE TRIGGER stop_reset BEFORE DELETE ON levels
      BEGIN SELECT RAISE(ABORT, 'simulated reset failure'); END''',
      );
      await expectLater(DatabaseService.resetLocalData(), throwsException);
      expect(service!.isInitialized, isTrue);
      expect((await progress().getOne(LevelProgressByLevelId(1))).attempts, 3);
      expect((await service!.query('players')).single['name'], 'Player');
      await (await openTestDatabase()).execute('DROP TRIGGER stop_reset');
      await DatabaseService.resetLocalData();
      expect(await service!.query('level_progresses'), isEmpty);
    },
  );

  test(
    'explicit reset recovers when a corrupt database cannot initialize',
    () async {
      await File('${directory.path}/ctrl.db')
          .writeAsString('corrupt SQLite data');
      await expectLater(DatabaseService.initialize(), throwsException);
      await DatabaseService.resetLocalData();
      service = DatabaseService.instance;
      expect(await (await openTestDatabase()).getVersion(), 3);
      expect(await LocalLevelDataSourceImpl(service!).countAll(), 125);
      expect(
        await (await openTestDatabase()).rawQuery('PRAGMA foreign_key_check'),
        isEmpty,
      );
    },
  );
}
