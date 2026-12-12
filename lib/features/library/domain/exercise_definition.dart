import 'package:freezed_annotation/freezed_annotation.dart';

part 'exercise_definition.freezed.dart';
part 'exercise_definition.g.dart';

/// Gruppi muscolari (elenco fisso e semplice, FR-04 §5).
enum MuscleGroup {
  petto('Petto'),
  dorso('Dorso'),
  spalle('Spalle'),
  bicipiti('Bicipiti'),
  tricipiti('Tricipiti'),
  avambracci('Avambracci'),
  addome('Addome'),
  glutei('Glutei'),
  quadricipiti('Quadricipiti'),
  femorali('Femorali'),
  polpacci('Polpacci'),
  altro('Altro');

  final String label;
  const MuscleGroup(this.label);
}

enum Equipment {
  bilanciere('Bilanciere'),
  manubri('Manubri'),
  macchina('Macchina'),
  cavi('Cavi'),
  @JsonValue('corpo_libero')
  corpoLibero('Corpo libero'),
  altro('Altro');

  final String label;
  const Equipment(this.label);
}

/// Identità stabile di un esercizio, condivisa da tutte le schede e dallo storico.
@freezed
abstract class ExerciseDefinition with _$ExerciseDefinition {
  const ExerciseDefinition._();

  const factory ExerciseDefinition({
    required String id,
    required String name,
    @Default([]) List<String> aliases,
    @JsonKey(unknownEnumValue: MuscleGroup.altro) MuscleGroup? primaryMuscle,
    @Default([]) List<MuscleGroup> secondaryMuscles,
    @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,

    /// Nota fissa (FR-06): regolazioni, presa, attenzioni. Vale in tutte le schede.
    String? note,

    /// Progressione (FR-03), valida in tutte le schede.
    @Default(2.5) double weightIncrement,
    @Default(true) bool progressionEnabled,

    /// Creato dall'utente (non dal catalogo).
    @Default(false) bool isCustom,

    /// Eliminato o unito a un altro: non compare più nella libreria,
    /// ma resta per lo storico già registrato.
    @Default(false) bool archived,

    /// Se è stato unito: l'esercizio che ne ha preso il posto.
    String? mergedInto,
  }) = _ExerciseDefinition;

  factory ExerciseDefinition.fromJson(Map<String, dynamic> json) => _$ExerciseDefinitionFromJson(json);

  bool get isSeed => id.startsWith('seed.');

  /// "Petto · Bilanciere"
  String get subtitle => [primaryMuscle?.label, equipment?.label].whereType<String>().join(' · ');
}
