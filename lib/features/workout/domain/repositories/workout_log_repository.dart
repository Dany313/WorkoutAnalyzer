import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/workout_log.dart';

abstract class WorkoutLogRepository {
  Future<Either<Failure, List<WorkoutLog>>> getAllLogs();
  Future<Either<Failure, void>> saveLog(WorkoutLog log);
  Future<Either<Failure, void>> deleteLog(String id);
}
