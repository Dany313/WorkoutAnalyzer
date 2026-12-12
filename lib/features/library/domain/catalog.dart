import 'dart:convert';

import 'exercise_definition.dart';

/// Legge il catalogo iniziale (`assets/exercises_it.json`).
List<ExerciseDefinition> parseCatalog(String text) => [
      for (final e in jsonDecode(text) as List) ExerciseDefinition.fromJson(Map<String, dynamic>.from(e as Map)),
    ];

/// Voci del catalogo non ancora presenti: gli id `seed.*` sono stabili, quindi
/// un aggiornamento aggiunge solo le novità e le modifiche dell'utente vincono.
List<ExerciseDefinition> missingSeeds(List<ExerciseDefinition> existing, List<ExerciseDefinition> catalog) {
  final ids = {for (final d in existing) d.id};
  return [for (final d in catalog) if (!ids.contains(d.id)) d];
}
