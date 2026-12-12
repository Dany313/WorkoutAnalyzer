import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/library_logic.dart';
import '../../../library/presentation/library_cubit.dart';

import '../../../../core/presentation/widgets/number_picker_sheet.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/exercise.dart';

/// Sezione "Progressione" della tab Scheda: di quanto salire di peso
/// e se suggerire il passo successivo nella card "Oggi".
class ProgressionSettings extends StatelessWidget {
  final Exercise exercise;
  final ValueChanged<Exercise> onChanged;

  /// Le impostazioni valgono in tutte le schede (esercizio della libreria).
  final bool shared;

  const ProgressionSettings({super.key, required this.exercise, required this.onChanged, this.shared = false});

  void _editIncrement(BuildContext context) {
    final current = exercise.weightIncrement;
    NumberPickerSheet.show(
      context,
      initialValue: current,
      minValue: 0,
      maxValue: 20,
      availableSteps: const [0.5, 1, 2.5, 5],
      initialStep: current % 2.5 == 0 ? 2.5 : (current % 1 == 0 ? 1 : 0.5),
      title: 'Aumento di peso',
      unit: 'kg',
      onSaved: (v) => onChanged(exercise.copyWith(weightIncrement: v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Progressione', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        if (shared) Text('Vale in tutte le schede.', style: theme.textTheme.bodySmall),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          enabled: exercise.progressionEnabled,
          title: const Text('Aumento di peso'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${formatNumber(exercise.weightIncrement)} kg',
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: () => _editIncrement(context),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Suggerisci la progressione'),
          subtitle: const Text('Nella card "Oggi" propone il peso o le ripetizioni della prossima seduta.'),
          value: exercise.progressionEnabled,
          onChanged: (v) => onChanged(exercise.copyWith(progressionEnabled: v)),
        ),
      ],
    );
  }
}

/// [ProgressionSettings] per un esercizio della scheda: se è collegato alla
/// libreria le impostazioni valgono in tutte le schede e si salvano lì.
class LinkedProgressionSettings extends StatelessWidget {
  final Exercise exercise;
  final ValueChanged<Exercise> onPlanChanged;

  const LinkedProgressionSettings({super.key, required this.exercise, required this.onPlanChanged});

  @override
  Widget build(BuildContext context) {
    final def = context.select<LibraryCubit, ExerciseDefinition?>(
        (c) => exercise.definitionId == null ? null : c.state.byId[exercise.definitionId]);
    if (def == null) return ProgressionSettings(exercise: exercise, onChanged: onPlanChanged);
    return ProgressionSettings(
      exercise: withLibrarySettings(exercise, {def.id: def}),
      shared: true,
      onChanged: (e) {
        context.read<LibraryCubit>().update(
              def.copyWith(weightIncrement: e.weightIncrement, progressionEnabled: e.progressionEnabled),
            );
        // Anche la copia nella scheda resta allineata (export, versioni precedenti).
        onPlanChanged(e);
      },
    );
  }
}
