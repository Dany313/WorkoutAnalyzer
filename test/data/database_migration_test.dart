import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_analyzer/core/database/database_helper.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_repository_impl.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import '../helpers.dart';

/// Scheda salvata esattamente come la salvava la versione 1.0.x
/// (con il peso dentro ogni serie).
const _legacyPlanJson = '''
{"id":"plan-1","name":"Scheda attuale","sessions":[{"id":"s-1","name":"Giorno A","items":[
  {"exercise":{"id":"ex-1","name":"Panca piana","description":"","sets":[
    {"reps":8,"weight":80.0,"restTimeSeconds":90},{"reps":8,"weight":80.0,"restTimeSeconds":90}]},"runtimeType":"single"},
  {"exercises":[{"id":"ex-2","name":"Croci","description":"note","sets":[{"reps":12,"weight":14.0,"restTimeSeconds":60}]},
                {"id":"ex-3","name":"Push down","description":"","sets":[{"reps":12,"weight":25.0,"restTimeSeconds":60}]}],"runtimeType":"superset"}
]}]}
''';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late String dbPath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('workout_db_test');
    dbPath = p.join(dir.path, DatabaseHelper.defaultFileName);
  });

  tearDown(() => dir.delete(recursive: true));

  /// Crea un database identico a quello della versione 1.0.x.
  Future<void> createLegacyDatabase() async {
    final db = await databaseFactoryFfi.openDatabase(dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute('CREATE TABLE workout_plans (id TEXT PRIMARY KEY, data TEXT NOT NULL)'),
        ));
    await db.insert('workout_plans', {'id': 'plan-1', 'data': jsonEncode(jsonDecode(_legacyPlanJson))});
    await db.close();
  }

  test("l'aggiornamento dalla v1 conserva le schede e aggiunge lo storico", () async {
    await createLegacyDatabase();

    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final plans = SqliteWorkoutRepositoryImpl(dbHelper: helper);
    final logs = SqliteWorkoutLogRepositoryImpl(dbHelper: helper);

    final db = await helper.database;
    expect(await db.getVersion(), DatabaseHelper.dbVersion);
    final tables = (await db.query('sqlite_master', where: "type = 'table'")).map((r) => r['name']).toSet();
    expect(tables, containsAll(['workout_logs', 'app_settings']));

    final loaded = (await plans.getWorkoutPlans()).getOrElse(() => throw 'errore lettura');
    expect(loaded, hasLength(1));
    final plan = loaded.single;
    expect(plan.name, 'Scheda attuale');
    final bench = plan.sessions.single.items.first.map(single: (s) => s.exercise, superset: (_) => null)!;
    expect(bench.sets.first.weight, 80.0, reason: 'il vecchio peso resta per la precompilazione');
    expect(plan.toJson(), WorkoutPlan.fromJson(jsonDecode(_legacyPlanJson)).toJson());

    final entry = log(DateTime(2026, 12, 2), [(8, 82.5, 8.5)], exerciseId: 'ex-1', planId: 'plan-1', note: 'ok');
    expect((await logs.saveLog(entry)).isRight(), isTrue);
    final stored = (await logs.getAllLogs()).getOrElse(() => throw 'errore lettura');
    expect(stored, [entry]);

    await helper.close();

    // Riapertura: nessuna nuova migrazione, dati ancora presenti.
    final reopened = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final again = (await SqliteWorkoutLogRepositoryImpl(dbHelper: reopened).getAllLogs()).getOrElse(() => []);
    final plansAgain = (await SqliteWorkoutRepositoryImpl(dbHelper: reopened).getWorkoutPlans()).getOrElse(() => []);
    expect(again, [entry]);
    expect(plansAgain, hasLength(1));
    await reopened.close();
  });

  test('una nuova installazione crea entrambe le tabelle', () async {
    final helper = DatabaseHelper.forTesting(path: dbPath, factory: databaseFactoryFfi);
    final db = await helper.database;
    final tables = (await db.query('sqlite_master', where: "type = 'table'")).map((r) => r['name']).toSet();
    expect(tables, containsAll(['workout_plans', 'workout_logs', 'app_settings']));
    await helper.close();
  });

  test('i JSON di import senza peso sono ancora validi', () {
    final json = jsonDecode(_legacyPlanJson.replaceAll(RegExp(r'"weight":[0-9.]+,'), '')) as Map<String, dynamic>;
    final plan = WorkoutPlan.fromJson(json);
    final bench = plan.sessions.single.items.first.map(single: (s) => s.exercise, superset: (_) => null)!;
    expect(bench.sets.first.weight, 0.0);
  });
}
