import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_analyzer/core/database/database_helper.dart';
import 'package:workout_analyzer/features/backup/data/backup_store.dart';
import 'package:workout_analyzer/features/backup/domain/backup_data.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import 'package:workout_analyzer/features/workout/data/repositories/sqlite_workout_repository_impl.dart';
import '../helpers.dart';
import 'backup_data_test.dart' show plan, sample;

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late DatabaseHelper helper;
  late BackupStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('backup_test');
    helper = DatabaseHelper.forTesting(path: p.join(dir.path, 'db.sqlite'), factory: databaseFactoryFfi);
    store = BackupStore(dbHelper: helper);
  });

  tearDown(() async {
    await helper.close();
    await dir.delete(recursive: true);
  });

  Future<BackupData> snapshot() => store.snapshot(appVersion: 'test', now: DateTime(2026, 12, 12));

  test('ripristino su installazione pulita: stessi dati', () async {
    final data = sample();
    final result = await store.merge(data);
    expect((result.plans, result.logs), (1, 2));
    final back = await snapshot();
    expect(back.plans, data.plans);
    expect(back.logs.toSet(), data.logs.toSet());
  });

  test('"Unisci" due volte non crea doppioni e non tocca i dati esistenti', () async {
    final mine = plan().copyWith(name: 'Nome cambiato da me');
    await SqliteWorkoutRepositoryImpl(dbHelper: helper).saveWorkoutPlan(mine);
    final extra = log(DateTime(2026, 12, 11), [(5, 100, null)], id: 'mio');
    await SqliteWorkoutLogRepositoryImpl(dbHelper: helper).saveLog(extra);

    final first = await store.merge(sample());
    expect((first.plans, first.logs), (0, 2));
    final second = await store.merge(sample());
    expect((second.plans, second.logs), (0, 0));

    final back = await snapshot();
    expect(back.plans.single.name, 'Nome cambiato da me');
    expect(back.logs, hasLength(3));
  });

  test('"Sostituisci" rimpiazza tutto', () async {
    await SqliteWorkoutLogRepositoryImpl(dbHelper: helper).saveLog(log(DateTime(2026, 1, 1), [(5, 100, null)], id: 'vecchio'));
    await store.replaceAll(sample());
    final back = await snapshot();
    expect(back.logs.map((l) => l.id), isNot(contains('vecchio')));
    expect(back.logs, hasLength(2));
  });

  test('"Sostituisci" con un errore a metà non cambia nulla (rollback)', () async {
    await store.merge(sample());
    final before = await snapshot();
    final db = await helper.database;
    // Un trigger fa fallire l'inserimento dell'ultima registrazione.
    await db.execute("CREATE TRIGGER boom BEFORE INSERT ON workout_logs WHEN NEW.id = 'rompi' "
        "BEGIN SELECT RAISE(ABORT, 'errore'); END");
    final bad = BackupData(
      appVersion: 'x',
      createdAt: DateTime(2026),
      plans: [plan(id: 'altra')],
      logs: [log(DateTime(2026, 3, 3), [(1, 1, null)], id: 'ok'), log(DateTime(2026, 3, 4), [(1, 1, null)], id: 'rompi')],
    );
    await expectLater(store.replaceAll(bad), throwsA(anything));
    final after = await snapshot();
    expect(after.plans, before.plans);
    expect(after.logs.toSet(), before.logs.toSet());
  });

  test('impostazioni chiave/valore', () async {
    expect(await store.getSetting('x'), isNull);
    await store.setSetting('x', '1');
    await store.setSetting('x', '2');
    expect(await store.getSetting('x'), '2');
  });
}
