import 'package:freezed_annotation/freezed_annotation.dart';
import 'exercise_set.dart';

part 'exercise.freezed.dart';
part 'exercise.g.dart';

@freezed
abstract class Exercise with _$Exercise {
  const factory Exercise({
    required String id,
    required String name,
    required String description,
    required List<ExerciseSet> sets,

    /// Esercizio della libreria (identità stabile, FR-04). Il nome qui sopra
    /// è una copia per la visualizzazione e resta allineato alla libreria.
    String? definitionId,

    /// Di quanto aumentare il peso quando si completano tutte le serie.
    @Default(2.5) double weightIncrement,

    /// Suggerimento automatico della progressione nella card "Oggi".
    @Default(true) bool progressionEnabled,
  }) = _Exercise;

  factory Exercise.fromJson(Map<String, dynamic> json) =>
      _$ExerciseFromJson(json);
}
