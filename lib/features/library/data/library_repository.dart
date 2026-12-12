import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../workout/data/repositories/sqlite_workout_log_repository_impl.dart';
import '../../workout/data/repositories/sqlite_workout_repository_impl.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import '../domain/exercise_definition.dart';

abstract class LibraryRepository {
  Future<List<ExerciseDefinition>> getAll();

  /// Coppie segnate come "No, sono diversi" (vedi [pairKey]).
  Future<Set<String>> dismissedPairs();
  Future<void> saveDismissedPairs(Set<String> pairs);

  /// Migrazioni dei dati da fare una volta sola.
  Future<bool> isDone(String step);
  Future<void> markDone(String step);

  /// Salva definizioni, schede e registrazioni in un'unica transazione:
  /// collegamenti e rinomine non restano mai a metà.
  Future<void> apply({
    List<ExerciseDefinition> definitions = const [],
    List<WorkoutPlan> plans = const [],
    List<WorkoutLog> logs = const [],
  });
}

class SqliteLibraryRepository implements LibraryRepository {
  final DatabaseHelper dbHelper;
  SqliteLibraryRepository({required this.dbHelper});

  static const table = 'exercise_library';

  static Map<String, Object?> toRow(ExerciseDefinition d) => {'id': d.id, 'data': jsonEncode(d.toJson())};

  static ExerciseDefinition fromRow(Map<String, Object?> row) =>
      ExerciseDefinition.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>);

  @override
  Future<List<ExerciseDefinition>> getAll() async {
    final db = await dbHelper.database;
    return (await db.query(table)).map(fromRow).toList();
  }

  static const _dismissedKey = 'library_dismissed_duplicates';

  @override
  Future<Set<String>> dismissedPairs() async {
    final db = await dbHelper.database;
    final rows = await db.query('app_settings', where: 'key = ?', whereArgs: [_dismissedKey]);
    if (rows.isEmpty) return {};
    return {for (final p in jsonDecode(rows.first['value'] as String) as List) p as String};
  }

  @override
  Future<void> saveDismissedPairs(Set<String> pairs) async {
    final db = await dbHelper.database;
    await db.insert('app_settings', {'key': _dismissedKey, 'value': jsonEncode(pairs.toList())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<bool> isDone(String step) async {
    final db = await dbHelper.database;
    return (await db.query('app_settings', where: 'key = ?', whereArgs: ['library_done_$step'])).isNotEmpty;
  }

  @override
  Future<void> markDone(String step) async {
    final db = await dbHelper.database;
    await db.insert('app_settings', {'key': 'library_done_$step', 'value': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> apply({
    List<ExerciseDefinition> definitions = const [],
    List<WorkoutPlan> plans = const [],
    List<WorkoutLog> logs = const [],
  }) async {
    final db = await dbHelper.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final d in definitions) {
        batch.insert(table, toRow(d), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final p in plans) {
        batch.insert('workout_plans', SqliteWorkoutRepositoryImpl.toRow(p), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final l in logs) {
        batch.insert('workout_logs', SqliteWorkoutLogRepositoryImpl.toRow(l),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }
}
