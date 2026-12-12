import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_session.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/training.dart';
import '../domain/training_summary.dart';
import 'training_cubit.dart';

/// Collega una registrazione nuova all'allenamento della sua seduta (avviandolo
/// se serve). Senza [TrainingCubit] nell'albero la lascia com'è.
Future<WorkoutLog> attachToTraining(BuildContext context, WorkoutLog log) async {
  final cubit = context.read<TrainingCubit?>();
  if (cubit == null) return log;
  final sessionName = context.read<WorkoutCubit>().sessionById(log.planId, log.sessionId)?.name ?? '';
  return cubit.attach(log, sessionName: sessionName, currentLogs: context.read<WorkoutLogCubit>().state.logs);
}

/// Apre la seduta dell'allenamento (dalla barra in corso).
void openTrainingSession(BuildContext context, Training t) {
  final session = context.read<WorkoutCubit>().sessionById(t.planId, t.sessionId);
  if (session == null) return;
  final path = '/plan/${t.planId}/session/${t.sessionId}';
  String location;
  try {
    location = GoRouterState.of(context).uri.path;
  } catch (_) {
    location = '';
  }
  if (location == path) return;
  if (location.startsWith('$path/item/')) {
    Navigator.of(context).maybePop();
    return;
  }
  context.push(path, extra: session);
}

/// Apre un esercizio della seduta; con [replace] sostituisce la pagina corrente.
void openSessionItem(BuildContext context, String planId, WorkoutSession session, int index, {bool replace = false}) {
  final path = '/plan/$planId/session/${session.id}/item/$index';
  final item = session.items[index];
  replace ? context.pushReplacement(path, extra: item) : context.push(path, extra: item);
}

/// "Inizia allenamento" (§5.1): se ce n'è un altro in corso chiede conferma.
/// Ritorna l'allenamento avviato (o già in corso per questa seduta).
Future<Training?> startTraining(BuildContext context, String planId, WorkoutSession session) async {
  final cubit = context.read<TrainingCubit>();
  final logs = context.read<WorkoutLogCubit>().state.logs;
  final active = cubit.state.active;
  if (active != null && active.sessionId == session.id) return active;
  if (active != null) {
    final ok = await _choice(
      context,
      message: 'Hai già ${active.sessionName} in corso. Terminarlo e iniziare ${session.name}?',
      primary: 'Termina e inizia',
      secondary: 'Annulla',
    );
    if (ok != true) return null;
  }
  return cubit.start(planId: planId, sessionId: session.id, sessionName: session.name, currentLogs: logs);
}

/// "Termina" (§5.4). Con [replace] il riepilogo sostituisce la pagina corrente.
Future<void> finishTraining(BuildContext context, Training t, {bool replace = false}) async {
  final cubit = context.read<TrainingCubit>();
  final logs = context.read<WorkoutLogCubit>().state.logs;
  if (!logs.any((l) => l.trainingId == t.id)) {
    final cancel = await _choice(
      context,
      message: 'Non hai registrato nessun esercizio. Annullare l’allenamento?',
      primary: 'Annulla allenamento',
      secondary: 'Continua',
    );
    if (cancel == true) await cubit.cancel(t);
    return;
  }
  final session = context.read<WorkoutCubit>().sessionById(t.planId, t.sessionId);
  final missing = session == null ? const <String>[] : missingItems(session, logs, DateTime.now());
  if (missing.isNotEmpty) {
    final n = missing.length;
    final ok = await _choice(
      context,
      message: '${n == 1 ? 'Manca 1 esercizio' : 'Mancano $n esercizi'} (${missing.join(', ')}).',
      primary: 'Termina comunque',
      secondary: 'Continua ad allenarti',
    );
    if (ok != true) return;
  }
  if (!context.mounted) return;
  await showSummaryAfterFinish(context, t, replace: replace);
}

/// Termina e apre il riepilogo.
Future<void> showSummaryAfterFinish(BuildContext context, Training t, {DateTime? at, bool replace = false}) async {
  final cubit = context.read<TrainingCubit>();
  final done = await cubit.finish(t, context.read<WorkoutLogCubit>().state.logs, at: at);
  if (done == null || !context.mounted) return;
  final path = '/training/${done.id}';
  replace ? context.pushReplacement(path) : context.push(path);
}

/// Bottom sheet con due scelte, primaria in alto (niente popup bloccanti).
Future<bool?> _choice(BuildContext context, {required String message, required String primary, required String secondary}) {
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(message, style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(44, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(primary),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(secondary),
          ),
        ]),
      ),
    ),
  );
}
