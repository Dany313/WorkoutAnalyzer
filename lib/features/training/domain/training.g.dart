// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'training.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Training _$TrainingFromJson(Map<String, dynamic> json) => _Training(
      id: json['id'] as String,
      planId: json['planId'] as String,
      sessionId: json['sessionId'] as String,
      sessionName: json['sessionName'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      autoStarted: json['autoStarted'] as bool? ?? false,
      feeling: (json['feeling'] as num?)?.toInt(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$TrainingToJson(_Training instance) => <String, dynamic>{
      'id': instance.id,
      'planId': instance.planId,
      'sessionId': instance.sessionId,
      'sessionName': instance.sessionName,
      'startedAt': instance.startedAt.toIso8601String(),
      'endedAt': instance.endedAt?.toIso8601String(),
      'autoStarted': instance.autoStarted,
      'feeling': instance.feeling,
      'note': instance.note,
    };
