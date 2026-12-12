// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exercise_definition.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ExerciseDefinition _$ExerciseDefinitionFromJson(Map<String, dynamic> json) =>
    _ExerciseDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      aliases: (json['aliases'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      primaryMuscle: $enumDecodeNullable(
          _$MuscleGroupEnumMap, json['primaryMuscle'],
          unknownValue: MuscleGroup.altro),
      secondaryMuscles: (json['secondaryMuscles'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$MuscleGroupEnumMap, e))
              .toList() ??
          const [],
      equipment: $enumDecodeNullable(_$EquipmentEnumMap, json['equipment'],
          unknownValue: Equipment.altro),
      note: json['note'] as String?,
      weightIncrement: (json['weightIncrement'] as num?)?.toDouble() ?? 2.5,
      progressionEnabled: json['progressionEnabled'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
      archived: json['archived'] as bool? ?? false,
      mergedInto: json['mergedInto'] as String?,
    );

Map<String, dynamic> _$ExerciseDefinitionToJson(_ExerciseDefinition instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'aliases': instance.aliases,
      'primaryMuscle': _$MuscleGroupEnumMap[instance.primaryMuscle],
      'secondaryMuscles': instance.secondaryMuscles
          .map((e) => _$MuscleGroupEnumMap[e]!)
          .toList(),
      'equipment': _$EquipmentEnumMap[instance.equipment],
      'note': instance.note,
      'weightIncrement': instance.weightIncrement,
      'progressionEnabled': instance.progressionEnabled,
      'isCustom': instance.isCustom,
      'archived': instance.archived,
      'mergedInto': instance.mergedInto,
    };

const _$MuscleGroupEnumMap = {
  MuscleGroup.petto: 'petto',
  MuscleGroup.dorso: 'dorso',
  MuscleGroup.spalle: 'spalle',
  MuscleGroup.bicipiti: 'bicipiti',
  MuscleGroup.tricipiti: 'tricipiti',
  MuscleGroup.avambracci: 'avambracci',
  MuscleGroup.addome: 'addome',
  MuscleGroup.glutei: 'glutei',
  MuscleGroup.quadricipiti: 'quadricipiti',
  MuscleGroup.femorali: 'femorali',
  MuscleGroup.polpacci: 'polpacci',
  MuscleGroup.altro: 'altro',
};

const _$EquipmentEnumMap = {
  Equipment.bilanciere: 'bilanciere',
  Equipment.manubri: 'manubri',
  Equipment.macchina: 'macchina',
  Equipment.cavi: 'cavi',
  Equipment.corpoLibero: 'corpo_libero',
  Equipment.altro: 'altro',
};
