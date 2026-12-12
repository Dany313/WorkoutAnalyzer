import 'package:flutter/material.dart';
import '../../../training/presentation/training_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';
import '../../../../core/presentation/widgets/confirm_discard_dialog.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_prefill.dart';
import '../../domain/logic/log_queries.dart';
import '../bloc/workout_log_cubit.dart';
import 'log_editor.dart';
import 'log_text.dart';

/// Apre il pannello di una seduta:
/// - con [log]: modifica (o elimina) una seduta esistente;
/// - con [exercise], [planId] e [sessionId]: registra una nuova seduta,
///   con la data in cima. Se il giorno scelto è già registrato, si passa
///   a modificare quella seduta invece di crearne un doppione.
Future<void> showLogSheet(
  BuildContext context, {
  WorkoutLog? log,
  Exercise? exercise,
  String? planId,
  String? sessionId,
}) {
  assert(log != null || (exercise != null && planId != null && sessionId != null));
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    builder: (_) => _LogSheet(log: log, exercise: exercise, planId: planId, sessionId: sessionId),
  );
}

/// Il giorno più recente (da oggi all'indietro) in cui l'esercizio non è registrato.
DateTime firstFreeDay(Iterable<WorkoutLog> logs, String exerciseId, DateTime now) {
  var day = dayOf(now);
  for (var i = 0; i < 365 && logForDay(logs, exerciseId, day) != null; i++) {
    day = day.subtract(const Duration(days: 1));
  }
  return day;
}

class _LogSheet extends StatefulWidget {
  final WorkoutLog? log;
  final Exercise? exercise;
  final String? planId;
  final String? sessionId;

  const _LogSheet({this.log, this.exercise, this.planId, this.sessionId});

  @override
  State<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<_LogSheet> {
  /// Seduta in modifica (null = nuova).
  WorkoutLog? _log;
  late DateTime _newDate;

  /// Seduta da cui è precompilata la nuova registrazione.
  WorkoutLog? _prefillFrom;
  String? _notice;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _log = widget.log;
    final logs = context.read<WorkoutLogCubit>().state.logs;
    _newDate = widget.exercise == null ? DateTime.now() : firstFreeDay(logs, widget.exercise!.id, DateTime.now());
    if (widget.exercise != null) {
      _prefillFrom = lastLogForExercise(logs, widget.exercise!.name, definitionId: widget.exercise!.definitionId, before: _newDate);
    }
  }

  String get _exerciseId => _log?.exerciseId ?? widget.exercise!.id;
  String get _exerciseName => _log?.exerciseName ?? widget.exercise!.name;

  void _onDateChanged(DateTime day) {
    if (_log != null) return; // in modifica: la seduta si sposta, i giorni occupati sono già esclusi
    final existing = logForDay(context.read<WorkoutLogCubit>().state.logs, _exerciseId, day);
    if (existing != null) {
      setState(() {
        _log = existing;
        _dirty = false;
        _notice = 'Il ${formatDate(day)} è già registrato: puoi modificarlo qui.';
      });
    } else {
      _newDate = day;
    }
  }

  void _close() {
    setState(() => _dirty = false);
    Navigator.pop(context);
  }

  Future<void> _save(LogEditorResult r) async {
    final existing = _log;
    var log = existing != null
        ? existing.copyWith(sets: r.sets, restSeconds: r.restSeconds, date: r.date, note: r.note)
        : WorkoutLog(
            id: const Uuid().v4(),
            exerciseId: widget.exercise!.id,
            exerciseName: widget.exercise!.name,
            definitionId: widget.exercise!.definitionId,
            planId: widget.planId!,
            sessionId: widget.sessionId!,
            date: r.date,
            restSeconds: r.restSeconds,
            sets: r.sets,
            note: r.note,
            createdAt: DateTime.now(),
          );
    final messenger = ScaffoldMessenger.of(context);
    if (existing == null) log = await attachToTraining(context, log);
    if (!mounted) return;
    final ok = await context.read<WorkoutLogCubit>().save(log);
    if (!mounted) return;
    if (ok) {
      _close();
      messenger.showSnackBar(SnackBar(
        content: Text(existing != null ? 'Seduta aggiornata ✓' : 'Seduta del ${formatDate(r.date)} registrata ✓'),
        duration: const Duration(seconds: 2),
      ));
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Errore nel salvataggio, riprova')));
    }
  }

  Future<void> _delete() async {
    final log = _log!;
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<WorkoutLogCubit>();
    if (!await ConfirmDeleteDialog.show(context, message: 'Eliminare la seduta del ${formatDate(log.date)}?')) return;
    final ok = await cubit.delete(log.id);
    if (!mounted) return;
    if (ok) _close();
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Seduta eliminata' : 'Errore nell’eliminazione, riprova'),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final log = _log;

    final LogEditor editor;
    if (log != null) {
      editor = LogEditor(
        key: ValueKey('edit-${log.id}'),
        initialSets: log.sets,
        initialRest: log.restSeconds,
        initialDate: log.date,
        initialNote: log.note,
        showDate: true,
        // Una seduta per giorno: i giorni già registrati non si possono scegliere.
        selectableDay: (d) => logForDay(logs, log.exerciseId, d) == null,
        saveLabel: 'Salva modifiche',
        onDirtyChanged: (d) => setState(() => _dirty = d),
        onCancel: _close,
        onSave: _save,
        onDelete: _delete,
      );
    } else {
      final draft = prefillDraft(widget.exercise!, _prefillFrom);
      editor = LogEditor(
        key: const ValueKey('new'),
        initialSets: draft.sets,
        initialRest: draft.restSeconds,
        initialDate: _newDate,
        showDate: true,
        onDateChanged: _onDateChanged,
        targets: widget.exercise!.sets,
        onDirtyChanged: (d) => setState(() => _dirty = d),
        onCancel: _close,
        onSave: _save,
      );
    }

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirmDiscard(context) && mounted) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_exerciseName, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              Text(log != null ? 'Modifica seduta' : 'Nuova seduta', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_notice!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary)),
                ),
              if (log == null && _prefillFrom != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Precompilato dalla seduta del ${formatShortDate(_prefillFrom!.date)}: ${describeLog(_prefillFrom!)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              editor,
            ],
          ),
        ),
      ),
    );
  }
}
