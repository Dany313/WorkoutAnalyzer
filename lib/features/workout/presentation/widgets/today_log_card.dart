import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../training/domain/training_summary.dart';
import '../../../training/presentation/training_actions.dart';
import '../../../training/presentation/record_snack.dart';
import '../../../library/presentation/fixed_note.dart';
import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/library_logic.dart';
import '../../../library/presentation/library_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_prefill.dart';
import '../../domain/logic/log_queries.dart';
import '../../domain/logic/progression.dart';
import '../bloc/workout_log_cubit.dart';
import '../../../timer/rest_timer_widgets.dart';
import 'log_editor.dart';
import 'log_sheet.dart';
import 'log_text.dart';
import 'progression_box.dart';

/// Card "Oggi": registra l'esercizio di oggi con i valori già compilati,
/// oppure mostra la seduta già fatta con Modifica, Elimina e Nuova seduta
/// (per registrare un altro giorno).
class TodayLogCard extends StatefulWidget {
  final Exercise exercise;
  final String planId;
  final String sessionId;

  /// Mostra il nome dell'esercizio in testa (usato nelle superserie).
  final bool showName;

  /// Avvisa la pagina quando ci sono valori modificati ma non salvati.
  final ValueChanged<bool>? onDirtyChanged;

  /// Note mostrate sotto il nome (superserie).
  final Widget? notes;

  const TodayLogCard({
    super.key,
    required this.exercise,
    required this.planId,
    required this.sessionId,
    this.showName = false,
    this.onDirtyChanged,
    this.notes,
  });

  @override
  State<TodayLogCard> createState() => _TodayLogCardState();
}

class _TodayLogCardState extends State<TodayLogCard> {
  /// Recupero cambiato nel modulo e non ancora salvato.
  int? _editedRest;

  /// L'utente ha scelto "Usa i valori dell'ultima volta" invece del suggerimento.
  bool _useLastValues = false;
  Future<void> _save(LogEditorResult r) async {
    var log = WorkoutLog(
      id: const Uuid().v4(),
      exerciseId: widget.exercise.id,
      exerciseName: widget.exercise.name,
      definitionId: widget.exercise.definitionId,
      planId: widget.planId,
      sessionId: widget.sessionId,
      date: r.date,
      restSeconds: r.restSeconds,
      sets: r.sets,
      note: r.note,
      createdAt: DateTime.now(),
    );
    final logsCubit = context.read<WorkoutLogCubit>();
    final previous = logsForExercise(logsCubit.state.logs, log.exerciseName, definitionId: log.definitionId);
    log = await attachToTraining(context, log);
    final ok = await logsCubit.save(log);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      widget.onDirtyChanged?.call(false);
      setState(() => _editedRest = null);
      final record = recordBroken(previous, log);
      messenger.showSnackBar(record == null
          ? const SnackBar(content: Text('Allenamento registrato ✓'), duration: Duration(seconds: 2))
          : SnackBar(content: RecordSnack(record: record), duration: const Duration(seconds: 4)));
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Errore nel salvataggio, riprova')));
    }
  }

  Future<void> _delete(WorkoutLog log) async {
    final cubit = context.read<WorkoutLogCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (!await ConfirmDeleteDialog.show(context, message: 'Eliminare la seduta di oggi?')) return;
    final ok = await cubit.delete(log.id);
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Seduta eliminata' : 'Errore nell’eliminazione, riprova'),
      duration: const Duration(seconds: 2),
    ));
  }

  void _newSession() => showLogSheet(
        context,
        exercise: widget.exercise,
        planId: widget.planId,
        sessionId: widget.sessionId,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final now = DateTime.now();
    final todayLog = logForDay(logs, widget.exercise.id, now);
    const buttonStyle = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(44, 44)));

    final last = lastLogForExercise(logs, widget.exercise.name, definitionId: widget.exercise.definitionId);
    final draft = prefillDraft(widget.exercise, last);
    final suggestion = todayLog != null
        ? ProgressionSuggestion.none
        : suggestNext(
            withLibrarySettings(
                widget.exercise, context.select<LibraryCubit, Map<String, ExerciseDefinition>>((c) => c.state.byId)),
            logsForExercise(logs, widget.exercise.name, definitionId: widget.exercise.definitionId),
            now: now);
    final differs = !suggestion.isNone && !listEquals(suggestion.sets, draft.sets);
    final useSuggestion = differs && !_useLastValues;
    final initialSets = useSuggestion ? suggestion.sets : draft.sets;
    final restSeconds = todayLog?.restSeconds ?? _editedRest ?? draft.restSeconds;

    Widget body;
    if (todayLog != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fatto oggi', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(describeLog(todayLog), style: theme.textTheme.bodyMedium),
                    if (todayLog.note?.trim().isNotEmpty ?? false)
                      Text(todayLog.note!.trim(),
                          style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'La prossima volta che apri l’esercizio troverai questi valori già pronti.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                style: buttonStyle,
                onPressed: () => showLogSheet(context, log: todayLog),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Modifica'),
              ),
              TextButton.icon(
                style: buttonStyle.copyWith(foregroundColor: WidgetStatePropertyAll(theme.colorScheme.error)),
                onPressed: () => _delete(todayLog),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Elimina'),
              ),
              TextButton.icon(
                style: buttonStyle,
                onPressed: _newSession,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nuova seduta'),
              ),
            ],
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (last != null)
            LastNoteRow(definitionId: widget.exercise.definitionId, note: last.note, date: last.date),
          if (!suggestion.isNone)
            ProgressionBox(
              suggestion: suggestion,
              usingLastValues: !useSuggestion,
              onToggle: differs ? () => setState(() => _useLastValues = !_useLastValues) : null,
            )
          else if (last != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Precompilato dall’ultima volta (${last.date.day}/${last.date.month}): ${describeLog(last)}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          LogEditor(
            // Si ricostruisce quando cambia lo storico di riferimento.
            key: ValueKey('new-${widget.exercise.id}-${last?.id}-${widget.exercise.sets.length}-$useSuggestion'),
            initialSets: initialSets,
            initialRest: draft.restSeconds,
            initialDate: now,
            onDirtyChanged: (dirty) {
              if (!dirty && _editedRest != null) setState(() => _editedRest = null);
              widget.onDirtyChanged?.call(dirty);
            },
            onRestChanged: (s) => setState(() => _editedRest = s),
            targets: widget.exercise.sets,
            onSave: _save,
          ),
        ],
      );
    }

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.showName ? widget.exercise.name : 'Oggi',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (widget.notes != null) ...[const SizedBox(height: 8), widget.notes!],
          const SizedBox(height: 12),
          RestTimerControl(
            exerciseId: widget.exercise.id,
            exerciseName: widget.exercise.name,
            restSeconds: restSeconds,
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}
