import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_analyzer/core/database/database_helper.dart';
import 'package:workout_analyzer/features/backup/data/backup_store.dart';
import 'package:workout_analyzer/features/backup/domain/backup_data.dart';
import 'package:workout_analyzer/features/training/data/training_repository.dart';
import 'package:workout_analyzer/features/training/presentation/training_cubit.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import '../helpers.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late String dbPath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('training_db_test');
    dbPath = p.join(dir.path, DatabaseHelper.defaultFileName);
  });
  tearDown(() => dir.delete(recursive: true));

  final logs = [
    log(DateTime(2026, 12, 1), [(8, 60, 8)], id: 'a').copyWith(definitionId: 'seed.bench'),
    log(DateTime(2026, 12, 4), [(8, 62.5, 8)], id: 'b').copyWith(definitionId: 'seed.bench'),
  ];

  /// Database come lo lascia la 1.12.0 (v4).
  Future<void> createV4Database() async {
    final db = await databaseFactoryFfi.openDatabase(dbPath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE workout_plans (id TEXT PRIMARY KEY, data TEXT NOT NULL)');
            await db.execute('''CREATE TABLE workout_logs (id TEXT PRIMARY KEY, exercise_id TEXT NOT NULL,
                exercise_key TEXT NOT NULL, plan_id TEXT NOT NULL, session_id TEXT NOT NULL,
                date TEXT NOT NULL, data TEXT NOT NULL, definition_id TEXT)''');
            await db.execute('CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
            await db.execute('CREATE TABLE exercise_library (id TEXT PRIMARY KEY, data TEXT NOT NULL)');
          },
        ));
    for (final l in logs) {
      final json = l.toJson()..remove('trainingId');
      await db.insert('workout_logs', {
        'id': l.id,
        'exercise_id': l.exerciseId,
        'exercise_key': l.exerciseKey,
        'plan_id': l.planId,
        'session_id': l.sessionId,
        'date': l.date.toIso8601String(),
        'definition_id': l.definitionId,
        'data': jsonEncode(json),
      });
    }
    await db.close();
  }

  test('dalla v4: tabella allenamenti, storico identico e senza allenamento', () async {
    await createV4Database();
    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final logRepo = SqliteWorkoutLogRepositoryImpl(dbHelper: helper);
    final trainings = SqliteTrainingRepository(dbHelper: helper);

    final migrated = (await logRepo.getAllLogs()).getOrElse(() => []);
    expect(migrated, logs);
    expect(migrated.every((l) => l.trainingId == null), isTrue);
    expect(await trainings.getAll(), isEmpty);
    final db = await helper.database;
    expect(await db.getVersion(), DatabaseHelper.dbVersion);

    // Un solo allenamento attivo: avviarne un altro termina il primo.
    var now = DateTime(2026, 12, 12, 18);
    final cubit = TrainingCubit(repository: trainings, logs: logRepo, clock: () => now);
    await cubit.load();
    final first = await cubit.start(planId: 'p1', sessionId: 's1', sessionName: 'Upper A');
    final saved = await cubit.attach(
        log(DateTime(2026, 12, 12), [(8, 65, 8)], id: 'c'), sessionName: 'Upper A');
    expect(saved.trainingId, first.id);
    await logRepo.saveLog(saved);
    now = now.add(const Duration(minutes: 50));
    final second = await cubit.start(
        planId: 'p1', sessionId: 's2', sessionName: 'Lower A', currentLogs: [...logs, saved]);
    expect(cubit.state.active?.id, second.id);
    expect(cubit.state.byId(first.id)?.endedAt, DateTime(2026, 12, 12, 18, 50));

    // Persistenza e backup.
    final reloaded = TrainingCubit(repository: SqliteTrainingRepository(dbHelper: helper), logs: logRepo);
    await reloaded.load();
    expect(reloaded.state.trainings.map((t) => t.id), [first.id, second.id]);
    expect(reloaded.state.active?.id, second.id);
    final reread = (await logRepo.getAllLogs()).getOrElse(() => []);
    expect(reread.singleWhere((l) => l.id == 'c').trainingId, first.id);

    final store = BackupStore(dbHelper: helper);
    final backup = await store.snapshot(appVersion: 'test', now: now);
    expect(backup.trainings.length, 2);
    final parsed = parseBackup(backup.encode());
    expect(parsed.trainings, backup.trainings);

    // Un backup precedente (senza allenamenti) li azzera insieme ai log.
    await store.replaceAll(BackupData(appVersion: 'old', createdAt: now, plans: const [], logs: logs));
    expect(await trainings.getAll(), isEmpty);
    await store.merge(parsed);
    expect((await trainings.getAll()).length, 2);
  });

  test('un allenamento vuoto non viene salvato; registrazioni di altri giorni restano sciolte', () async {
    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final logRepo = SqliteWorkoutLogRepositoryImpl(dbHelper: helper);
    final now = DateTime(2026, 12, 12, 18);
    final cubit = TrainingCubit(repository: SqliteTrainingRepository(dbHelper: helper), logs: logRepo, clock: () => now);
    await cubit.load();
    final past = await cubit.attach(log(DateTime(2026, 12, 10), [(8, 60, null)]), sessionName: 'Upper A');
    expect(past.trainingId, isNull);
    expect(cubit.state.active, isNull);

    final t = await cubit.start(planId: 'p1', sessionId: 's1', sessionName: 'Upper A');
    expect(await cubit.finish(t, const []), isNull);
    expect(cubit.state.trainings, isEmpty);

    final auto = await cubit.attach(log(DateTime(2026, 12, 12), [(8, 60, null)]), sessionName: 'Upper A');
    expect(cubit.state.active?.autoStarted, isTrue);
    expect(auto.trainingId, cubit.state.active!.id);
  });
}
