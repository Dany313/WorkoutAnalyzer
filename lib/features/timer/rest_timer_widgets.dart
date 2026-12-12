import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'rest_timer_cubit.dart';

String formatClock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Timer di recupero dentro la card dell'esercizio.
class RestTimerControl extends StatefulWidget {
  final String exerciseId;
  final String exerciseName;
  final int restSeconds;

  const RestTimerControl({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    required this.restSeconds,
  });

  @override
  State<RestTimerControl> createState() => _RestTimerControlState();
}

class _RestTimerControlState extends State<RestTimerControl> {
  late final RestTimerCubit _cubit;

  @override
  void initState() {
    super.initState();
    // Finché la card è visibile, il timer di questo esercizio non va nella barra in basso.
    _cubit = context.read<RestTimerCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cubit.setOnScreen(widget.exerciseId, true));
  }

  @override
  void dispose() {
    final cubit = _cubit, id = widget.exerciseId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!cubit.isClosed) cubit.setOnScreen(id, false);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<RestTimerCubit>().state;
    final timer = state.timerFor(widget.exerciseId);
    final cubit = context.read<RestTimerCubit>();

    if (timer == null) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => cubit.start(widget.exerciseId, widget.exerciseName, widget.restSeconds),
        icon: const Icon(Icons.timer_outlined),
        label: Text('Avvia recupero ${formatClock(widget.restSeconds)}'),
      );
    }

    final finished = timer.isFinished(state.now);
    final color = finished ? theme.colorScheme.primary : theme.colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(finished ? 0.15 : 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(finished ? Icons.check_circle : Icons.timer_outlined, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  finished ? 'Recupero finito: vai!' : formatClock(timer.remainingSeconds(state.now)),
                  style: (finished ? theme.textTheme.titleMedium : theme.textTheme.headlineMedium)
                      ?.copyWith(fontWeight: FontWeight.bold, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              if (!finished) ...[
                _SmallButton(label: '−15', onPressed: () => cubit.adjust(widget.exerciseId, -15)),
                _SmallButton(label: '+15', onPressed: () => cubit.adjust(widget.exerciseId, 15)),
              ],
              IconButton(
                tooltip: finished ? 'Chiudi' : 'Ferma',
                onPressed: () => cubit.stop(widget.exerciseId),
                icon: Icon(finished ? Icons.close : Icons.stop_circle_outlined),
              ),
            ],
          ),
          if (!finished) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: LinearProgressIndicator(
                value: timer.progress(state.now),
                borderRadius: BorderRadius.circular(4),
                color: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
              ),
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () => cubit.start(widget.exerciseId, widget.exerciseName, widget.restSeconds),
                icon: const Icon(Icons.replay, size: 18),
                label: Text('Riavvia ${formatClock(widget.restSeconds)}'),
              ),
            ),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _SmallButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(minimumSize: const Size(48, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}

/// Barra in fondo a tutte le pagine con i timer attivi degli esercizi
/// che non sono sullo schermo. Avvolge il contenuto dell'app.
class RestTimerBarHost extends StatelessWidget {
  final Widget child;

  const RestTimerBarHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final hasTimers = context.select<RestTimerCubit, bool>((c) => c.state.barTimers.isNotEmpty);
    final showBar = hasTimers && MediaQuery.viewInsetsOf(context).bottom == 0;

    // La struttura resta sempre la stessa (cambia solo se la barra c'è),
    // così il navigatore dell'app non viene ricostruito.
    return Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(context: context, removeBottom: showBar, child: child),
        ),
        if (showBar) const _RestTimerBar(),
      ],
    );
  }
}

class _RestTimerBar extends StatelessWidget {
  const _RestTimerBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<RestTimerCubit>().state;
    final cubit = context.read<RestTimerCubit>();

    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final t in state.barTimers)
                Row(
                  children: [
                    Icon(
                      t.isFinished(state.now) ? Icons.check_circle : Icons.timer_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      t.isFinished(state.now) ? 'finito' : formatClock(t.remainingSeconds(state.now)),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: t.isFinished(state.now) ? theme.colorScheme.primary : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (!t.isFinished(state.now))
                      _SmallButton(label: '+15', onPressed: () => cubit.adjust(t.exerciseId, 15)),
                    IconButton(
                      onPressed: () => cubit.stop(t.exerciseId),
                      icon: Icon(t.isFinished(state.now) ? Icons.close : Icons.stop_circle_outlined),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
