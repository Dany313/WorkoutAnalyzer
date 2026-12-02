import 'package:freezed_annotation/freezed_annotation.dart';

part 'exercise_set.freezed.dart';
part 'exercise_set.g.dart';

@freezed
abstract class ExerciseSet with _$ExerciseSet {
  const factory ExerciseSet({
    required int reps,
    /// Non più mostrato nella scheda: serve solo a precompilare
    /// la prima registrazione delle schede create prima dello storico.
    @Default(0.0) double weight,
    required int restTimeSeconds,
  }) = _ExerciseSet;

  factory ExerciseSet.fromJson(Map<String, dynamic> json) =>
      _$ExerciseSetFromJson(json);
}
