import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_analyzer/core/database/database_helper.dart';
import 'package:workout_analyzer/features/backup/data/backup_store.dart';
import 'package:workout_analyzer/features/backup/domain/backup_data.dart';
import 'package:workout_analyzer/features/library/data/library_repository.dart';
import 'package:workout_analyzer/features/library/domain/catalog.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_repository_impl.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/logic/workout_stats.dart';
import '../helpers.dart';
import 'library_logic_test.dart' show planWith;

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late String dbPath;
  final catalog = parseCatalog(File('assets/exercises_it.json').readAsStringSync());

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('library_db_test');
    dbPath = p.join(dir.path, DatabaseHelper.defaultFileName);
  });
  tearDown(() => dir.delete(recursive: true));

  final plan = planWith([
    exercise(id: 'e1', name: 'Panca piana'),
    exercise(id: 'e2', name: 'Croci ai cavi'),
    exercise(id: 'e3', name: 'Mio esercizio'),
  ]);
  final logs = [
    for (var d = 1; d <= 4; d++) ...[
      log(DateTime(2026, 11, d), [(8, 60.0 + d, 8)], id: 'b$d', exerciseId: 'e1'),
      log(DateTime(2026, 11, d), [(12, 10, null)], id: 'c$d', exerciseId: 'e2', name: 'Croci ai cavi'),
    ],
    log(DateTime(2026, 11, 9), [(10, 5, null)], id: 'm1', exerciseId: 'e3', name: 'Mio esercizio'),
    log(DateTime(2026, 10, 1), [(10, 5, null)], id: 'orphan', exerciseId: 'deleted', name: 'Vecchio esercizio'),
  ];

  /// Database come lo lascia la versione 1.8.0 (v3), con schede e storico.
  Future<void> createV3Database() async {
    final db = await databaseFactoryFfi.openDatabase(dbPath,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE workout_plans (id TEXT PRIMARY KEY, data TEXT NOT NULL)');
            await db.execute('''CREATE TABLE workout_logs (id TEXT PRIMARY KEY, exercise_id TEXT NOT NULL,
                exercise_key TEXT NOT NULL, plan_id TEXT NOT NULL, session_id TEXT NOT NULL,
                date TEXT NOT NULL, data TEXT NOT NULL)''');
            await db.execute('CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          },
        ));
    await db.insert('workout_plans', {'id': plan.id, 'data': jsonEncode(plan.toJson())});
    for (final l in logs) {
      final json = l.toJson()..remove('definitionId');
      await db.insert('workout_logs', {
        'id': l.id,
        'exercise_id': l.exerciseId,
        'exercise_key': l.exerciseKey,
        'plan_id': l.planId,
        'session_id': l.sessionId,
        'date': l.date.toIso8601String(),
        'data': jsonEncode(json),
      });
    }
    await db.close();
  }

  test('dalla v3: libreria creata, tutto collegato, storico identico', () async {
    await createV3Database();
    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final planRepo = SqliteWorkoutRepositoryImpl(dbHelper: helper);
    final logRepo = SqliteWorkoutLogRepositoryImpl(dbHelper: helper);
    final libraryRepo = SqliteLibraryRepository(dbHelper: helper);

    final db = await helper.database;
    expect(await db.getVersion(), DatabaseHelper.dbVersion);
    final columns = (await db.rawQuery('PRAGMA table_info(workout_logs)')).map((r) => r['name']);
    expect(columns, contains('definition_id'));

    final library = LibraryCubit(library: libraryRepo, plans: planRepo, logs: logRepo);
    await library.start(() async => catalog);

    final defs = library.state.definitions;
    expect(defs.length, catalog.length + 2, reason: 'catalogo + "Mio esercizio" + "Vecchio esercizio" (solo nello storico)');
    final bench = defs.singleWhere((d) => d.id == 'seed.bench_press_barbell');
    expect(bench.name, 'Panca piana', reason: 'la voce del catalogo prende il nome già usato');

    final storedPlan = (await planRepo.getWorkoutPlans()).getOrElse(() => []).single;
    final linked = storedPlan.sessions.single.items
        .map((i) => i.map(single: (s) => s.exercise, superset: (_) => throw 'no'))
        .toList();
    expect(linked.map((e) => e.name), ['Panca piana', 'Croci ai cavi', 'Mio esercizio']);
    expect(linked.map((e) => e.definitionId).take(2), ['seed.bench_press_barbell', 'seed.cable_fly']);
    expect(linked.last.definitionId, startsWith('custom.'));

    final storedLogs = (await logRepo.getAllLogs()).getOrElse(() => []);
    expect(storedLogs.every((l) => l.definitionId != null), isTrue);
    final rows = await db.query('workout_logs', columns: ['id', 'definition_id'], where: "id = 'b1'");
    expect(rows.single['definition_id'], 'seed.bench_press_barbell');

    String summary(List<WorkoutLog> l) =>
        summarizeExercises(l).map((s) => '${s.name}:${s.logs.length}:${s.progression}').join(',');
    expect(summary(storedLogs), summary(logs));

    // Al secondo avvio non cambia nulla.
    expect(await library.linkAll(), isFalse);
    expect(library.state.definitions, hasLength(defs.length));

    // Il backup include la libreria e la ripristina.
    final store = BackupStore(dbHelper: helper);
    final snapshot = await store.snapshot(appVersion: '1.9.0', now: DateTime(2026, 12, 12));
    expect(snapshot.exercises, hasLength(defs.length));
    final parsed = parseBackup(snapshot.encode());
    expect(parsed.exercises.firstWhere((d) => d.id == bench.id), bench);

    await db.delete('exercise_library');
    await store.merge(parsed);
    expect(await libraryRepo.getAll(), hasLength(defs.length));
    await helper.close();
  });

  test('un backup senza libreria (versioni precedenti) non cancella il catalogo', () async {
    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final libraryRepo = SqliteLibraryRepository(dbHelper: helper);
    await libraryRepo.apply(definitions: catalog.take(3).toList());
    final old = BackupData(appVersion: '1.8.0', createdAt: DateTime(2026, 12, 1), plans: [plan], logs: logs);
    final json = old.toJson()..remove('exercises');
    await BackupStore(dbHelper: helper).replaceAll(parseBackup(jsonEncode(json)));
    expect(await libraryRepo.getAll(), hasLength(3));
    await helper.close();
  });
}
