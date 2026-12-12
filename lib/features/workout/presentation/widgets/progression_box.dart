import 'package:flutter/material.dart';

import '../../domain/logic/progression.dart';

IconData progressionIcon(ProgressionKind kind) => switch (kind) {
      ProgressionKind.increaseWeight => Icons.trending_up,
      ProgressionKind.consolidate || ProgressionKind.hold => Icons.drag_handle,
      ProgressionKind.addReps => Icons.exposure_plus_1,
      ProgressionKind.deloadHint => Icons.replay,
      ProgressionKind.makeHarder => Icons.star_outline,
      ProgressionKind.none => Icons.info_outline,
    };

/// Riquadro del suggerimento nella card "Oggi": cosa provare, perché,
/// e un link per tornare ai valori dell'ultima volta (e viceversa).
class ProgressionBox extends StatelessWidget {
  final ProgressionSuggestion suggestion;

  /// L'editor mostra i valori dell'ultima volta invece del suggerimento.
  final bool usingLastValues;

  /// Null se suggerimento e valori dell'ultima volta coincidono.
  final VoidCallback? onToggle;

  const ProgressionBox({super.key, required this.suggestion, required this.usingLastValues, this.onToggle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(progressionIcon(suggestion.kind), color: primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(suggestion.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(suggestion.reason, style: theme.textTheme.bodyMedium),
                if (onToggle != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    onPressed: onToggle,
                    child: Text(usingLastValues ? 'Usa il suggerimento' : 'Usa i valori dell\'ultima volta'),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
