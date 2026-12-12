import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/number_picker_sheet.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/exercise.dart';

/// Sezione "Progressione" della tab Scheda: di quanto salire di peso
/// e se suggerire il passo successivo nella card "Oggi".
class ProgressionSettings extends StatelessWidget {
  final Exercise exercise;
  final ValueChanged<Exercise> onChanged;

  const ProgressionSettings({super.key, required this.exercise, required this.onChanged});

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
