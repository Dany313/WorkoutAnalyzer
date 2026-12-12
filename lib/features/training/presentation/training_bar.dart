import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/format.dart';
import '../../workout/domain/entities/workout_item.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../../workout/presentation/bloc/workout_state.dart';
import '../domain/training.dart';
import '../domain/training_summary.dart';
import 'training_actions.dart';
import 'training_cubit.dart';

/// Cronometri dal vivo (barra e "Continua · 23:41"); i test li spengono
/// perché un aggiornamento continuo impedisce di attendere la fine delle animazioni.
bool liveTrainingClock = true;

/// Barra compatta dell'allenamento in corso, sotto la topbar (FR-05 §5.2):
/// "● Upper A · 23:41 · 3/7 esercizi   [Termina]". Se l'allenamento è stato
/// dimenticato aperto propone di chiuderlo (§5.7).
class TrainingBar extends StatefulWidget {
  const TrainingBar({super.key});

  @override
  State<TrainingBar> createState() => _TrainingBarState();
}

class _TrainingBarState extends State<TrainingBar> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  int _seconds = -1;

  @override
  void initState() {
    super.initState();
    // Il ticker si ferma da solo quando la pagina non è visibile.
    _ticker = createTicker((elapsed) {
      final s = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (s != _seconds && mounted) setState(() => _seconds = s);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncTicker(bool running) {
    if (!liveTrainingClock) running = false;
    if (running && !_ticker.isActive) _ticker.start();
    if (!running && _ticker.isActive) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<TrainingCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    final state = cubit.state;
    final t = state.active;
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final plans = context.select<WorkoutCubit, List<WorkoutPlan>?>(
        (c) => c.state.maybeWhen(loaded: (p) => p, orElse: () => null));
    _syncTicker(t != null);
    if (t == null) return const SizedBox.shrink();

    final session = context.read<WorkoutCubit>().sessionById(t.planId, t.sessionId);
    if (plans != null && session == null) {
      // Seduta o scheda eliminata: l'allenamento si chiude da solo.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<TrainingCubit>().finish(t, logs);
      });
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    final theme = Theme.of(context);
    if (isForgotten(t, now) && !state.forgottenDismissed) return _forgotten(context, t, logs, now);

    final items = session?.items ?? const [];
    final total = items.where((i) => i.map(single: (_) => true, superset: (s) => s.exercises.isNotEmpty)).length;
    final done = items.where((i) => isItemDone(i, logs, now)).length;

    final scheme = theme.colorScheme;
    return Material(
      color: Color.alphaBlend(scheme.primary.withValues(alpha: 0.14), scheme.surface),
      shape: Border(bottom: BorderSide(color: scheme.primary.withValues(alpha: 0.6))),
      child: InkWell(
        key: const Key('training-bar'),
        onTap: () => openTrainingSession(context, t),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: SizedBox(
            height: 48,
            child: Row(children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.onSurface.withValues(alpha: 0.4)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${t.sessionName} · ${formatClock(now.difference(t.startedAt))} · $done/$total esercizi',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                key: const Key('training-finish'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: scheme.onSurface,
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () => finishTraining(context, t),
                child: const Text('Termina'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _forgotten(BuildContext context, Training t, List<WorkoutLog> logs, DateTime now) {
    final theme = Theme.of(context);
    final end = estimatedEnd(t, logs);
    final yesterday = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    final started = DateTime(t.startedAt.year, t.startedAt.month, t.startedAt.day);
    final when = started == DateTime(now.year, now.month, now.day)
        ? 'di oggi'
        : started == yesterday
            ? 'di ieri'
            : 'del ${formatShortDate(t.startedAt)}';
    final hh = end.hour.toString().padLeft(2, '0'), mm = end.minute.toString().padLeft(2, '0');
    final scheme = theme.colorScheme;
    return Material(
      color: Color.alphaBlend(scheme.primary.withValues(alpha: 0.14), scheme.surface),
      shape: Border(bottom: BorderSide(color: scheme.primary.withValues(alpha: 0.6))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Hai lasciato aperto l’allenamento ${t.sessionName} $when.',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface)),
          const SizedBox(height: 4),
          Wrap(spacing: 8, children: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
              onPressed: () => showSummaryAfterFinish(context, t, at: end),
              child: Text('Termina alle $hh:$mm'),
            ),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: scheme.onSurface),
              onPressed: () => context.read<TrainingCubit>().dismissForgotten(),
              child: const Text('Riprendi'),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Mette la [TrainingBar] sopra il contenuto di una pagina.
class WithTrainingBar extends StatelessWidget {
  final Widget child;
  const WithTrainingBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (context.read<TrainingCubit?>() == null) return child;
    return Column(children: [const TrainingBar(), Expanded(child: child)]);
  }
}
