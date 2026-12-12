import 'package:freezed_annotation/freezed_annotation.dart';

part 'exercise_set.freezed.dart';
part 'exercise_set.g.dart';

@freezed
abstract class ExerciseSet with _$ExerciseSet {
  const ExerciseSet._();

  const factory ExerciseSet({
    /// Ripetizioni target fisse, oppure il minimo dell'intervallo.
    required int reps,

    /// Massimo dell'intervallo (es. 12 in "8–12"); null = target fisso.
    int? maxReps,

    /// Non più mostrato nella scheda: serve solo a precompilare
    /// la prima registrazione delle schede create prima dello storico.
    @Default(0.0) double weight,
    required int restTimeSeconds,
  }) = _ExerciseSet;

  /// Accetta anche `"reps": "8-12"` (schede scritte a mano o dall'AI).
  factory ExerciseSet.fromJson(Map<String, dynamic> json) => _$ExerciseSetFromJson(normalizeSetJson(json));

  /// Vero se il target è un intervallo valido (max > min).
  bool get isRange => maxReps != null && maxReps! > reps;

  /// Obiettivo massimo della serie: il massimo dell'intervallo o il target fisso.
  int get topReps => isRange ? maxReps! : reps;

  /// "8–12" oppure "10".
  String get repsLabel => isRange ? '$reps–$maxReps' : '$reps';
}

final _rangePattern = RegExp(r'^\s*(\d+)\s*[-–—]\s*(\d+)\s*$');

/// Converte `"reps": "8-12"` in `reps: 8, maxReps: 12` e `"reps": "10"` in `10`.
Map<String, dynamic> normalizeSetJson(Map<String, dynamic> json) {
  final reps = json['reps'];
  if (reps is! String) return json;
  final range = _rangePattern.firstMatch(reps);
  if (range != null) {
    final a = int.parse(range.group(1)!), b = int.parse(range.group(2)!);
    return {...json, 'reps': a < b ? a : b, 'maxReps': a < b ? b : a};
  }
  final single = int.tryParse(reps.trim());
  return single == null ? json : {...json, 'reps': single};
}
