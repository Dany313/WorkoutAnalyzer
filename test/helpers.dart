import 'package:workout_analyzer/features/workout/domain/entities/exercise.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise_set.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';

Exercise exercise(
        {String id = 'ex1',
        String name = 'Panca piana',
        List<int> reps = const [8, 8, 8, 8],
        int? maxReps,
        double weight = 0,
        int rest = 90}) =>
    Exercise(
      id: id,
      name: name,
      description: '',
      sets: [for (final r in reps) ExerciseSet(reps: r, maxReps: maxReps, weight: weight, restTimeSeconds: rest)],
    );

WorkoutLog log(
  DateTime date,
  List<(int, double, double?)> sets, {
  String id = '',
  String exerciseId = 'ex1',
  String name = 'Panca piana',
  String planId = 'p1',
  int rest = 90,
  String? note,
}) =>
    WorkoutLog(
      id: id.isEmpty ? '${name}_${date.toIso8601String()}' : id,
      exerciseId: exerciseId,
      exerciseName: name,
      planId: planId,
      sessionId: 's1',
      date: date,
      restSeconds: rest,
      sets: [for (final s in sets) LoggedSet(reps: s.$1, weight: s.$2, rpe: s.$3)],
      note: note,
      createdAt: date,
    );
