import 'package:flutter/material.dart';
import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/library_logic.dart';
import '../../../library/presentation/library_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_queries.dart';
import '../../domain/logic/progression.dart';
import '../../domain/logic/workout_stats.dart';
import '../bloc/workout_log_cubit.dart';
import 'log_text.dart';

bool isDoneToday(List<WorkoutLog> logs, Exercise exercise) =>
    logForDay(logs, exercise.id, DateTime.now()) != null;

/// Riga di stato di un esercizio nella lista della seduta:
/// target della scheda e ultimo peso (o la registrazione di oggi).
class ExerciseStatusLine extends StatelessWidget {
  final Exercise exercise;
  final bool showName;

  const ExerciseStatusLine({super.key, required this.exercise, this.showName = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final today = logForDay(logs, exercise.id, DateTime.now());
    final last = today ?? lastLogForExercise(logs, exercise.name, definitionId: exercise.definitionId);
    final target = describePlanTarget(exercise.sets);

    // Se oggi si sale di peso, la riga lo dice: "Ultima: 60 kg → oggi 62.5 kg ↑".
    final suggestion = today == null
        ? suggestNext(withLibrarySettings(exercise, context.select<LibraryCubit, Map<String, ExerciseDefinition>>((c) => c.state.byId)),
            logsForExercise(logs, exercise.name, definitionId: exercise.definitionId),
            now: DateTime.now())
        : ProgressionSuggestion.none;
    final up = suggestion.kind == ProgressionKind.increaseWeight;

    String? lastText;
    if (last != null) {
      final top = topWeight(last);
      final value = top > 0 ? '${formatNumber(top)} kg' : '${totalReps(last)} rip';
      final rpe = today == null ? null : averageRpe(today);
      lastText = today != null
          ? 'Fatto oggi: $value${rpe == null ? '' : ' · RPE ${formatNumber((rpe * 2).roundToDouble() / 2)}'}'
          : 'Ultima: $value';
    }

    final muted = theme.textTheme.bodySmall?.color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showName)
          Row(
            children: [
              if (today != null) ...[
                Icon(Icons.check_circle, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
              ],
              Flexible(child: Text(exercise.name, style: const TextStyle(fontWeight: FontWeight.w600))),
            ],
          ),
        Text(target, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
        if (lastText != null)
          Text.rich(
            TextSpan(children: [
              TextSpan(text: lastText),
              if (up)
                TextSpan(
                  text: ' → oggi ${formatNumber(suggestion.topWeight)} kg ↑',
                  style: TextStyle(color: theme.colorScheme.primary),
                ),
            ]),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: today != null ? theme.colorScheme.primary : null,
            ),
          ),
      ],
    );
  }
}
