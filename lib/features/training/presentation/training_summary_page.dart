import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/presentation/widgets/app_card.dart';
import '../../../core/utils/format.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../../workout/presentation/widgets/log_text.dart';
import '../domain/training.dart';
import '../domain/training_summary.dart';
import 'training_cubit.dart';

/// "8.430"
String formatThousands(double v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// "ven 12 dic"
String formatDayShort(DateTime d) => '${formatDateWithWeekday(d).split(' ').first} ${formatShortDate(d)}';

/// Riepilogo di un allenamento (FR-05 §5.5), anche per quelli passati.
class TrainingSummaryPage extends StatefulWidget {
  final String id;
  const TrainingSummaryPage({super.key, required this.id});

  @override
  State<TrainingSummaryPage> createState() => _TrainingSummaryPageState();
}

class _TrainingSummaryPageState extends State<TrainingSummaryPage> {
  final _note = TextEditingController();
  int? _feeling;
  bool _initialized = false;
  late final TrainingCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<TrainingCubit>();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Sensazione e nota si salvano con "Fatto" e anche tornando indietro.
  Future<void> _persist() async {
    final t = _cubit.state.byId(widget.id);
    if (t == null) return;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    if (t.feeling == _feeling && t.note == note) return;
    await _cubit.update(t.copyWith(feeling: _feeling, note: note));
  }

  Future<void> _delete(Training t, int logCount) async {
    final logsCubit = context.read<WorkoutLogCubit>();
    final navigator = Navigator.of(context);
    final choice = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              logCount == 1
                  ? 'Eliminare anche la registrazione dell’esercizio?'
                  : 'Eliminare anche le $logCount registrazioni degli esercizi?',
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('Con "Solo l’allenamento" lo storico degli esercizi resta.', style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(44, 48),
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Elimina tutto'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Solo l’allenamento'),
            ),
          ]),
        ),
      ),
    );
    if (choice == null) return;
    await _cubit.delete(t, logsCubit.state.logs, withLogs: choice);
    await logsCubit.load();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TrainingCubit>().state;
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final t = state.byId(widget.id);
    final theme = Theme.of(context);

    if (t == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Allenamento')),
        body: const Center(child: Text('Allenamento non trovato.')),
      );
    }
    if (!_initialized) {
      _initialized = true;
      _feeling = t.feeling;
      _note.text = t.note ?? '';
    }

    final s = summarizeTraining(t, logs, state.trainings);
    final justFinished = t.endedAt != null && DateTime.now().difference(t.endedAt!) < const Duration(hours: 1);
    final duration = '${t.autoStarted ? 'circa ' : ''}${formatDuration(s.duration)}';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _persist();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Riepilogo')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                Text(justFinished ? 'Allenamento completato 💪' : 'Allenamento',
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('${t.sessionName} · ${formatDayShort(t.startedAt)} · $duration',
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    _Stat(value: '${s.exercises}', label: s.exercises == 1 ? 'esercizio' : 'esercizi'),
                    _Stat(value: '${s.sets}', label: s.sets == 1 ? 'serie' : 'serie'),
                    _Stat(value: s.volume > 0 ? '${formatThousands(s.volume)} kg' : '—', label: 'volume'),
                  ]),
                ),
                if (s.volumeChange != null && s.previous != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Volume ${s.volumeChange! >= 0 ? '+' : ''}${s.volumeChange!.round()}% rispetto all’ultima '
                      '${s.previous!.sessionName} (${formatShortDate(s.previous!.startedAt)})',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                const SizedBox(height: 8),
                if (s.records.isNotEmpty)
                  AppCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('🏆 Record (${s.records.length})',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      for (final r in s.records)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.exerciseName, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                            Text.rich(TextSpan(children: [
                              TextSpan(text: '${r.label} ${r.valueText} ', style: theme.textTheme.bodyMedium),
                              TextSpan(text: '(prima ${r.previousText})', style: theme.textTheme.bodySmall),
                            ])),
                          ]),
                        ),
                    ]),
                  ),
                AppCard(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Esercizi', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (s.logs.isEmpty) Text('Nessun esercizio registrato.', style: theme.textTheme.bodyMedium),
                    for (final l in s.logs)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.exerciseName, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          Text(describeLog(l), style: theme.textTheme.bodyMedium),
                        ]),
                      ),
                  ]),
                ),
                Text('Com’è andata? (facoltativo)', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final entry in feelingEmoji.entries)
                    ChoiceChip(
                      key: Key('feeling-${entry.key}'),
                      label: Text(entry.value, style: const TextStyle(fontSize: 22)),
                      showCheckmark: false,
                      selected: _feeling == entry.key,
                      onSelected: (v) => setState(() => _feeling = v ? entry.key : null),
                    ),
                ]),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('training-note'),
                  controller: _note,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Nota sull’allenamento…'),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('training-done'),
                  style: FilledButton.styleFrom(minimumSize: const Size(44, 48)),
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Fatto'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: () => _delete(t, s.logs.length),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Elimina allenamento'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(children: [
        Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: theme.textTheme.bodySmall),
      ]),
    );
  }
}
