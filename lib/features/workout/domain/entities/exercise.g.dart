// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exercise.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Exercise _$ExerciseFromJson(Map<String, dynamic> json) => _Exercise(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      sets: (json['sets'] as List<dynamic>)
          .map((e) => ExerciseSet.fromJson(e as Map<String, dynamic>))
          .toList(),
      definitionId: json['definitionId'] as String?,
      weightIncrement: (json['weightIncrement'] as num?)?.toDouble() ?? 2.5,
      progressionEnabled: json['progressionEnabled'] as bool? ?? true,
    );

Map<String, dynamic> _$ExerciseToJson(_Exercise instance) => <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'sets': instance.sets,
      'definitionId': instance.definitionId,
      'weightIncrement': instance.weightIncrement,
      'progressionEnabled': instance.progressionEnabled,
    };
