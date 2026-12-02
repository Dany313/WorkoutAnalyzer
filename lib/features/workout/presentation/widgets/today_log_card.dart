import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_prefill.dart';
import '../../domain/logic/log_queries.dart';
import '../bloc/workout_log_cubit.dart';
import 'log_editor.dart';
import 'log_text.dart';

/// Card "Oggi": registra l'esercizio di oggi con i valori già compilati,
/// oppure mostra la registrazione già fatta con la possibilità di modificarla.
class TodayLogCard extends StatefulWidget {
  final Exercise exercise;
  final String planId;
  final String sessionId;

  /// Mostra il nome dell'esercizio in testa (usato nelle superserie).
  final bool showName;

  /// Avvisa la pagina quando ci sono valori modificati ma non salvati.
  final ValueChanged<bool>? onDirtyChanged;

  const TodayLogCard({
    super.key,
    required this.exercise,
    required this.planId,
    required this.sessionId,
    this.showName = false,
    this.onDirtyChanged,
  });

  @override
  State<TodayLogCard> createState() => _TodayLogCardState();
}

class _TodayLogCardState extends State<TodayLogCard> {
  bool _editing = false;

  Future<void> _save(LogEditorResult r, WorkoutLog? existing) async {
    final log = WorkoutLog(
      id: existing?.id ?? const Uuid().v4(),
      exerciseId: widget.exercise.id,
      exerciseName: widget.exercise.name,
      planId: widget.planId,
      sessionId: widget.sessionId,
      date: r.date,
      restSeconds: r.restSeconds,
      sets: r.sets,
      note: r.note,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    final ok = await context.read<WorkoutLogCubit>().save(log);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      widget.onDirtyChanged?.call(false);
      setState(() => _editing = false);
      final today = isSameDay(r.date, DateTime.now());
      messenger.showSnackBar(SnackBar(
        content: Text(today ? 'Allenamento registrato ✓' : 'Registrato per il ${r.date.day}/${r.date.month}'),
        duration: const Duration(seconds: 2),
      ));
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Errore nel salvataggio, riprova')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final now = DateTime.now();
    final todayLog = logForDay(logs, widget.exercise.id, now);
    final done = todayLog != null && !_editing;

    Widget body;
    if (done) {
      body = Row(
        children: [
          Icon(Icons.check_circle, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Registrato oggi', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(describeLog(todayLog), style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            onPressed: () => setState(() => _editing = true),
            child: const Text('Modifica'),
          ),
        ],
      );
    } else if (todayLog != null) {
      body = LogEditor(
        key: ValueKey('edit-${todayLog.id}'),
        initialSets: todayLog.sets,
        initialRest: todayLog.restSeconds,
        initialDate: todayLog.date,
        initialNote: todayLog.note,
        saveLabel: 'Salva modifiche',
        onCancel: () {
          widget.onDirtyChanged?.call(false);
          setState(() => _editing = false);
        },
        onDirtyChanged: widget.onDirtyChanged,
        onSave: (r) => _save(r, todayLog),
      );
    } else {
      final last = lastLogForExercise(logs, widget.exercise.name);
      final draft = prefillDraft(widget.exercise, last);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (last != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Precompilato dall’ultima volta (${last.date.day}/${last.date.month}): ${describeLog(last)}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          LogEditor(
            // Si ricostruisce quando cambia lo storico di riferimento.
            key: ValueKey('new-${widget.exercise.id}-${last?.id}-${widget.exercise.sets.length}'),
            initialSets: draft.sets,
            initialRest: draft.restSeconds,
            initialDate: now,
            onDirtyChanged: widget.onDirtyChanged,
            onSave: (r) => _save(r, null),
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
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}
