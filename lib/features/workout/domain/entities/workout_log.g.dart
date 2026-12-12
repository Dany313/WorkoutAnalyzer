// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LoggedSet _$LoggedSetFromJson(Map<String, dynamic> json) => _LoggedSet(
      reps: (json['reps'] as num).toInt(),
      weight: (json['weight'] as num).toDouble(),
      rpe: (json['rpe'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$LoggedSetToJson(_LoggedSet instance) =>
    <String, dynamic>{
      'reps': instance.reps,
      'weight': instance.weight,
      'rpe': instance.rpe,
    };

_WorkoutLog _$WorkoutLogFromJson(Map<String, dynamic> json) => _WorkoutLog(
      id: json['id'] as String,
      exerciseId: json['exerciseId'] as String,
      exerciseName: json['exerciseName'] as String,
      planId: json['planId'] as String,
      sessionId: json['sessionId'] as String,
      date: DateTime.parse(json['date'] as String),
      restSeconds: (json['restSeconds'] as num).toInt(),
      sets: (json['sets'] as List<dynamic>)
          .map((e) => LoggedSet.fromJson(e as Map<String, dynamic>))
          .toList(),
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      definitionId: json['definitionId'] as String?,
      trainingId: json['trainingId'] as String?,
    );

Map<String, dynamic> _$WorkoutLogToJson(_WorkoutLog instance) =>
    <String, dynamic>{
      'id': instance.id,
      'exerciseId': instance.exerciseId,
      'exerciseName': instance.exerciseName,
      'planId': instance.planId,
      'sessionId': instance.sessionId,
      'date': instance.date.toIso8601String(),
      'restSeconds': instance.restSeconds,
      'sets': instance.sets,
      'note': instance.note,
      'createdAt': instance.createdAt.toIso8601String(),
      'definitionId': instance.definitionId,
      'trainingId': instance.trainingId,
    };
