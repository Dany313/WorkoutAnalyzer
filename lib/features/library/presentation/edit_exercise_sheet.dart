import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../workout/domain/entities/exercise.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';
import 'exercise_picker_sheet.dart';
import 'library_cubit.dart';

class ExerciseEditResult {
  final String name;
  final String description;

  /// Ricollega questo esercizio della scheda a un altro della libreria.
  final ExerciseDefinition? changeTo;

  const ExerciseEditResult({required this.name, required this.description, this.changeTo});
}

/// Modifica di un esercizio della scheda: nome (vale ovunque e lo storico
/// resta collegato), indicazioni per la scheda e "Cambia esercizio…".
class EditExerciseSheet extends StatefulWidget {
  final Exercise exercise;
  const EditExerciseSheet({super.key, required this.exercise});

  static Future<ExerciseEditResult?> show(BuildContext context, Exercise exercise) =>
      showModalBottomSheet<ExerciseEditResult>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => EditExerciseSheet(exercise: exercise),
      );

  @override
  State<EditExerciseSheet> createState() => _EditExerciseSheetState();
}

class _EditExerciseSheetState extends State<EditExerciseSheet> {
  late final _name = TextEditingController(text: widget.exercise.name);
  late final _description = TextEditingController(text: widget.exercise.description);
  ExerciseDefinition? _changeTo;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickOther() async {
    final picked = await ExercisePickerSheet.show(context, title: 'Cambia esercizio');
    if (picked == null || !mounted) return;
    setState(() {
      _changeTo = picked.definition;
      _name.text = picked.definition.name;
      if (picked.description.isNotEmpty) _description.text = picked.description;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shared = widget.exercise.definitionId != null && _changeTo == null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Modifica esercizio', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              key: const Key('edit-name'),
              controller: _name,
              enabled: _changeTo == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nome esercizio',
                helperText: shared ? 'Vale in tutte le schede; lo storico resta collegato.' : null,
                helperMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.swap_horiz),
                label: Text(_changeTo == null ? 'Cambia esercizio…' : 'Scegli un altro esercizio…'),
                onPressed: _pickOther,
              ),
            ),
            if (_changeTo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Le prossime sedute andranno nello storico di "${_changeTo!.name}". Le sedute passate restano dove sono.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Indicazioni per questa scheda (facoltative)',
                hintText: 'es. fermo 1 s al petto',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('edit-save'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _name.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(
                        context,
                        ExerciseEditResult(
                          name: _name.text.trim(),
                          description: _description.text.trim(),
                          changeTo: _changeTo,
                        ),
                      ),
              child: const Text('Salva'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.pop(context),
              child: const Text('Annulla'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nuovo esercizio della scheda a partire da una voce della libreria.
Exercise exerciseFromPicked(PickedExercise picked, String id) => Exercise(
      id: id,
      name: picked.definition.name,
      description: picked.description,
      sets: const [],
      definitionId: picked.definition.id,
    );

/// Applica una modifica. Se il nome cambia, rinomina la voce della libreria
/// ovunque e ricarica schede e storico: restituisce `renamed = true` così chi
/// chiama rilegge la propria copia locale prima di salvare.
Future<(Exercise, bool renamed)> applyExerciseEdit(
    BuildContext context, Exercise exercise, ExerciseEditResult edit) async {
  final changeTo = edit.changeTo;
  if (changeTo != null) {
    return (
      exercise.copyWith(definitionId: changeTo.id, name: changeTo.name, description: edit.description),
      false,
    );
  }
  final nameChanged = searchKey(edit.name) != searchKey(exercise.name) || edit.name != exercise.name;
  final id = exercise.definitionId;
  if (nameChanged && id != null && context.read<LibraryCubit>().state.byId.containsKey(id)) {
    final workouts = context.read<WorkoutCubit>();
    final logs = context.read<WorkoutLogCubit>();
    await context.read<LibraryCubit>().rename(id, edit.name);
    await Future.wait([workouts.loadPlans(), logs.load()]);
    return (exercise.copyWith(name: edit.name.trim(), description: edit.description), true);
  }
  return (exercise.copyWith(name: edit.name, description: edit.description), false);
}
