import 'dart:convert';
import 'lib/features/workout/domain/entities/exercise_set.dart';
import 'lib/features/workout/domain/entities/exercise.dart';
import 'lib/features/workout/domain/entities/workout_item.dart';
import 'lib/features/workout/domain/entities/workout_session.dart';
import 'lib/features/workout/domain/entities/workout_plan.dart';

void main() {
  final plan = WorkoutPlan(
    id: '1',
    name: 'Plan 1',
    sessions: [
      WorkoutSession(
        id: '2',
        name: 'Session 1',
        items: [
          WorkoutItem.single(
            exercise: Exercise(
              id: '3',
              name: 'Ex 1',
              description: 'Desc 1',
              sets: [
                ExerciseSet(reps: 10, weight: 50.0, restTimeSeconds: 60),
              ],
            ),
          ),
        ],
      ),
    ],
  );

  try {
    final jsonString = jsonEncode(plan.toJson());
    print("JSON ENCODE RESULT: $jsonString");
  } catch (e) {
    print("JSON ENCODE ERROR: $e");
  }
}
