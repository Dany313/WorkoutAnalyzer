import 'package:freezed_annotation/freezed_annotation.dart';

part 'training.freezed.dart';
part 'training.g.dart';

/// Un allenamento: una seduta svolta con inizio e fine (FR-05).
@freezed
abstract class Training with _$Training {
  const Training._();

  const factory Training({
    required String id,
    required String planId,
    required String sessionId,

    /// Copia del nome, per lo storico se la seduta viene rinominata o eliminata.
    required String sessionName,
    required DateTime startedAt,

    /// null = in corso.
    DateTime? endedAt,

    /// Partito da solo al primo esercizio salvato: la durata è approssimata.
    @Default(false) bool autoStarted,

    /// Com'è andata: 1 😫, 2 😐, 3 🙂, 4 💪.
    int? feeling,
    String? note,
  }) = _Training;

  factory Training.fromJson(Map<String, dynamic> json) => _$TrainingFromJson(json);

  bool get isActive => endedAt == null;
}

const feelingEmoji = {1: '😫', 2: '😐', 3: '🙂', 4: '💪'};
