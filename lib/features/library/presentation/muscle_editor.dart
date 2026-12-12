import 'package:flutter/material.dart';

import '../domain/exercise_definition.dart';

/// Muscoli e attrezzo scelti con un tocco (chip). Tutto facoltativo.
class MuscleSelection {
  final MuscleGroup? primary;
  final Set<MuscleGroup> secondary;
  final Equipment? equipment;

  const MuscleSelection({this.primary, this.secondary = const {}, this.equipment});

  factory MuscleSelection.of(ExerciseDefinition d) =>
      MuscleSelection(primary: d.primaryMuscle, secondary: d.secondaryMuscles.toSet(), equipment: d.equipment);

  List<MuscleGroup> get secondaryList => [
        for (final m in MuscleGroup.values)
          if (secondary.contains(m) && m != primary) m,
      ];

  ExerciseDefinition applyTo(ExerciseDefinition d) =>
      d.copyWith(primaryMuscle: primary, secondaryMuscles: secondaryList, equipment: equipment);
}

class MuscleEditor extends StatelessWidget {
  final MuscleSelection value;
  final ValueChanged<MuscleSelection> onChanged;

  const MuscleEditor({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);
    final hint = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    // I chip non mostrano la spunta: così non cambiano larghezza e non si spostano sotto il dito.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Muscolo principale', style: label),
        Text('Facoltativo: serve per contare le serie per muscolo.', style: hint),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final m in MuscleGroup.values)
            ChoiceChip(
              showCheckmark: false,
              label: Text(m.label),
              selected: value.primary == m,
              onSelected: (on) => onChanged(MuscleSelection(
                primary: on ? m : null,
                secondary: value.secondary,
                equipment: value.equipment,
              )),
            ),
        ]),
        const SizedBox(height: 20),
        Text('Altri muscoli coinvolti', style: label),
        Text('Facoltativo.', style: hint),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          // Il muscolo principale resta al suo posto, disattivato.
          for (final m in MuscleGroup.values)
            FilterChip(
              showCheckmark: false,
              label: Text(m.label),
              selected: value.secondary.contains(m) && m != value.primary,
              onSelected: m == value.primary
                  ? null
                  : (on) => onChanged(MuscleSelection(
                        primary: value.primary,
                        secondary: on ? {...value.secondary, m} : ({...value.secondary}..remove(m)),
                        equipment: value.equipment,
                      )),
            ),
        ]),
        const SizedBox(height: 20),
        Text('Attrezzo', style: label),
        Text('Facoltativo.', style: hint),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final e in Equipment.values)
            ChoiceChip(
              showCheckmark: false,
              label: Text(e.label),
              selected: value.equipment == e,
              onSelected: (on) => onChanged(MuscleSelection(
                primary: value.primary,
                secondary: value.secondary,
                equipment: on ? e : null,
              )),
            ),
        ]),
      ],
    );
  }
}
