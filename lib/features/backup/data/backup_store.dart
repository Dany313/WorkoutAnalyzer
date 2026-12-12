import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../library/data/library_repository.dart';
import '../../training/data/training_repository.dart';
import '../../workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import '../../workout/data/repositories/sqlite_workout_repository_impl.dart';
import '../domain/backup_data.dart';

/// Quanto è stato aggiunto (o rimesso) da un ripristino.
class RestoreResult {
  final int plans;
  final int logs;
  const RestoreResult(this.plans, this.logs);
}

/// Lettura e scrittura in blocco di tutti i dati, per il backup.
class BackupStore {
  final DatabaseHelper dbHelper;

  BackupStore({required this.dbHelper});

  static const _plans = 'workout_plans';
  static const _logs = 'workout_logs';
  static const _settings = 'app_settings';
  static const _library = SqliteLibraryRepository.table;
  static const _trainings = SqliteTrainingRepository.table;

  Future<BackupData> snapshot({required String appVersion, required DateTime now}) async {
    final db = await dbHelper.database;
    final plans = await db.query(_plans);
    final logs = await db.query(_logs, orderBy: 'date ASC');
    final exercises = await db.query(_library);
    final trainings = await db.query(_trainings, orderBy: 'started_at ASC');
    return BackupData(
      exercises: exercises.map(SqliteLibraryRepository.fromRow).toList(),
      trainings: trainings.map(SqliteTrainingRepository.fromRow).toList(),
      appVersion: appVersion,
      createdAt: now,
      plans: plans.map(SqliteWorkoutRepositoryImpl.fromRow).toList(),
      logs: logs.map(SqliteWorkoutLogRepositoryImpl.fromRow).toList(),
    );
  }

  /// Aggiunge solo schede e registrazioni con un id che non c'è ancora:
  /// non modifica nulla di esistente, quindi ripeterlo non crea doppioni.
  Future<RestoreResult> merge(BackupData data) async {
    final db = await dbHelper.database;
    return db.transaction((txn) async {
      final planIds = await _ids(txn, _plans);
      final logIds = await _ids(txn, _logs);
      final exerciseIds = await _ids(txn, _library);
      for (final e in data.exercises) {
        if (exerciseIds.add(e.id)) await txn.insert(_library, SqliteLibraryRepository.toRow(e));
      }
      final trainingIds = await _ids(txn, _trainings);
      for (final t in data.trainings) {
        if (trainingIds.add(t.id)) await txn.insert(_trainings, SqliteTrainingRepository.toRow(t));
      }
      var plans = 0, logs = 0;
      for (final p in data.plans) {
        if (planIds.add(p.id)) {
          await txn.insert(_plans, SqliteWorkoutRepositoryImpl.toRow(p));
          plans++;
        }
      }
      for (final l in data.logs) {
        if (logIds.add(l.id)) {
          await txn.insert(_logs, SqliteWorkoutLogRepositoryImpl.toRow(l));
          logs++;
        }
      }
      return RestoreResult(plans, logs);
    });
  }

  /// Sostituisce tutto in una sola transazione: se qualcosa va storto
  /// i dati attuali restano intatti.
  Future<RestoreResult> replaceAll(BackupData data) async {
    final db = await dbHelper.database;
    return db.transaction((txn) async {
      await txn.delete(_plans);
      await txn.delete(_logs);
      // La libreria si sostituisce solo se il backup la contiene: quelli
      // precedenti alla 1.9.0 non l'hanno e il catalogo resta valido.
      if (data.exercises.isNotEmpty) await txn.delete(_library);
      // Gli allenamenti seguono le registrazioni: un backup senza allenamenti
      // (precedente alla 1.13.0) li azzera, perché i log a cui si riferivano non ci sono più.
      await txn.delete(_trainings);
      for (final t in data.trainings) {
        await txn.insert(_trainings, SqliteTrainingRepository.toRow(t), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final e in data.exercises) {
        await txn.insert(_library, SqliteLibraryRepository.toRow(e), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final p in data.plans) {
        await txn.insert(_plans, SqliteWorkoutRepositoryImpl.toRow(p), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final l in data.logs) {
        await txn.insert(_logs, SqliteWorkoutLogRepositoryImpl.toRow(l), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return RestoreResult(data.plans.length, data.logs.length);
    });
  }

  Future<String?> getSetting(String key) async {
    final db = await dbHelper.database;
    final rows = await db.query(_settings, where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await dbHelper.database;
    await db.insert(_settings, {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<Set<String>> _ids(DatabaseExecutor db, String table) async =>
      (await db.query(table, columns: ['id'])).map((r) => r['id'] as String).toSet();
}
