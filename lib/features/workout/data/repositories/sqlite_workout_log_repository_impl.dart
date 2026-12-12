import 'dart:convert';
import 'package:dartz/dartz.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/repositories/workout_log_repository.dart';

class SqliteWorkoutLogRepositoryImpl implements WorkoutLogRepository {
  final DatabaseHelper dbHelper;

  SqliteWorkoutLogRepositoryImpl({required this.dbHelper});

  static const _table = 'workout_logs';

  /// Riga della tabella `workout_logs` (usata anche dal backup).
  static Map<String, Object?> toRow(WorkoutLog log) => {
        'id': log.id,
        'exercise_id': log.exerciseId,
        'exercise_key': log.exerciseKey,
        'plan_id': log.planId,
        'session_id': log.sessionId,
        'date': log.date.toIso8601String(),
        'definition_id': log.definitionId,
        'training_id': log.trainingId,
        'data': jsonEncode(log.toJson()),
      };

  static WorkoutLog fromRow(Map<String, Object?> row) =>
      WorkoutLog.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>);

  @override
  Future<Either<Failure, List<WorkoutLog>>> getAllLogs() async {
    try {
      final db = await dbHelper.database;
      final rows = await db.query(_table, orderBy: 'date ASC');
      final logs = rows.map(fromRow).toList();
      return Right(logs);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveLog(WorkoutLog log) async {
    try {
      final db = await dbHelper.database;
      await db.insert(_table, toRow(log), conflictAlgorithm: ConflictAlgorithm.replace);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLog(String id) async {
    try {
      final db = await dbHelper.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
