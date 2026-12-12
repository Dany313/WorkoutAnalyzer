import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/domain/library_logic.dart';
import 'package:workout_analyzer/features/workout/domain/logic/ai_export.dart';
import '../helpers.dart';
import 'library_logic_test.dart' show planWith;

void main() {
  const bench = ExerciseDefinition(id: 'bench', name: 'Panca', primaryMuscle: MuscleGroup.petto);

  group('progressione nella libreria (FR-04 §11.4)', () {
    test('le impostazioni scelte nelle schede passano alla libreria', () {
      final plans = [
        planWith([exercise(id: 'a').copyWith(definitionId: 'bench', weightIncrement: 1.25)]),
        planWith([exercise(id: 'b').copyWith(definitionId: 'bench', progressionEnabled: false)], id: 'p2'),
      ];
      final adopted = adoptPlanSettings([bench], plans);
      expect(adopted.single.weightIncrement, 1.25);
      expect(adopted.single.progressionEnabled, isFalse);
    });

    test('nessuna modifica se le schede usano i valori predefiniti', () {
      expect(adoptPlanSettings([bench], [planWith([exercise().copyWith(definitionId: 'bench')])]), isEmpty);
    });

    test("l'esercizio della scheda usa le impostazioni della libreria", () {
      final e = exercise().copyWith(definitionId: 'bench');
      final def = bench.copyWith(weightIncrement: 5, progressionEnabled: false);
      final merged = withLibrarySettings(e, {'bench': def});
      expect((merged.weightIncrement, merged.progressionEnabled), (5.0, false));
      expect(withLibrarySettings(exercise(), {'bench': def}), exercise());
    });

    test('le definizioni salvate prima della 1.11 hanno i valori predefiniti', () {
      final old = ExerciseDefinition.fromJson({'id': 'x', 'name': 'Vecchio'});
      expect((old.weightIncrement, old.progressionEnabled), (2.5, true));
    });
  });

  group('muscolo nel JSON importato', () {
    test('accetta il nome interno o l\'etichetta, ignora i valori sconosciuti', () {
      final json = jsonDecode('''
        {"name": "Scheda", "sessions": [{"name": "A", "items": [
          {"type": "single", "exercise": {"name": "Hip thrust", "muscle": "glutei"}},
          {"type": "superset", "exercises": [
            {"name": "Alzate laterali", "muscle": "Spalle"},
            {"name": "Boh", "muscle": "pinne"}
          ]}
        ]}]}''');
      final hints = muscleHintsFromJson(json);
      expect(hints, {linkKey('Hip thrust'): MuscleGroup.glutei, linkKey('Alzate laterali'): MuscleGroup.spalle});
    });

    test('un esercizio nuovo nasce con il muscolo indicato', () {
      final result = planLinks(
        definitions: const [],
        plans: [planWith([exercise(name: 'Hip thrust')])],
        logs: const [],
        muscleHints: {linkKey('Hip thrust'): MuscleGroup.glutei},
      );
      expect(result.definitions.single.primaryMuscle, MuscleGroup.glutei);
    });
  });

  test("l'export per l'AI riporta muscoli e serie a settimana", () {
    final plan = planWith([exercise().copyWith(definitionId: 'bench')]);
    final now = DateTime(2026, 12, 12);
    final logs = [
      log(DateTime(2026, 12, 1), [(8, 60, null), (8, 60, null), (8, 60, null)]).copyWith(definitionId: 'bench'),
    ];
    final text = buildAiExport(plans: [plan], logs: logs, weeks: 4, now: now, definitions: {'bench': bench});
    expect(text, contains('Panca piana (petto): 4×8'));
    expect(text, contains('### Serie a settimana per muscolo'));
    expect(text, contains('- Petto: 3 (questa settimana 0)'));
  });
}
