import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../training/domain/training.dart';
import '../../../training/domain/training_summary.dart';
import '../../../training/presentation/training_bar.dart';
import '../../../training/presentation/training_cubit.dart';
import '../../../training/presentation/training_summary_page.dart';
import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/muscle_stats.dart';
import '../../../library/presentation/library_cubit.dart';
import '../../../library/presentation/muscle_volume_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/charts.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/entities/workout_plan.dart';
import '../../domain/logic/ai_export.dart';
import '../../domain/logic/workout_stats.dart';
import '../bloc/workout_cubit.dart';
import '../bloc/workout_state.dart';
import '../bloc/workout_log_cubit.dart';
import '../widgets/exercise_progress.dart';
import '../widgets/log_history_list.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  String? _planId; // null = tutte le schede
  int _weeks = 8;

  static const _periods = [4, 8, 12];

  Future<void> _copyForAi(List<WorkoutPlan> plans, List<WorkoutLog> logs) async {
    final text = buildAiExport(
      plans: plans,
      logs: logs,
      weeks: _weeks,
      now: DateTime.now(),
      planId: _planId,
      definitions: context.read<LibraryCubit>().state.byId,
      trainings: context.read<TrainingCubit?>()?.state.trainings ?? const [],
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Copiato! Incollalo nella tua chat AI (Claude, ChatGPT, Gemini…)'),
      duration: Duration(seconds: 3),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final plans = context.select<WorkoutCubit, List<WorkoutPlan>>(
      (c) => c.state.maybeWhen(loaded: (plans) => plans, orElse: () => const []),
    );
    final logState = context.watch<WorkoutLogCubit>().state;
    if (_planId != null && !plans.any((p) => p.id == _planId)) _planId = null;

    final now = DateTime.now();
    final logs = filterLogs(logState.logs, planId: _planId, weeks: _weeks, now: now);
    final weeks = weeklyStats(logs, weeks: _weeks, now: now);
    final summaries = summarizeExercises(logs);
    final workouts = weeks.fold(0, (sum, w) => sum + w.workouts);
    final definitions = context.select<LibraryCubit, Map<String, ExerciseDefinition>>((c) => c.state.byId);
    final muscles = muscleVolume(logs, definitions, weeks: _weeks, now: now);
    final from = weekStart(now).subtract(Duration(days: 7 * (_weeks - 1)));
    final allTrainings = context.watch<TrainingCubit?>()?.state.trainings ?? const <Training>[];
    final trainings = [
      for (final t in allTrainings.reversed)
        if (!t.isActive && !t.startedAt.isBefore(from) && (_planId == null || t.planId == _planId)) t,
    ];
    final timed = trainings.where((t) => !t.autoStarted).toList();
    final avgMinutes = timed.isEmpty
        ? null
        : timed.fold(0, (s, t) => s + t.endedAt!.difference(t.startedAt).inMinutes) ~/ timed.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Analisi')),
      body: WithTrainingBar(child: logState.loading && logState.logs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _buildFilters(plans),
                const SizedBox(height: 16),
                if (logState.error != null)
                  _ErrorBanner(onRetry: () => context.read<WorkoutLogCubit>().load()),
                if (logs.isEmpty)
                  _buildEmpty()
                else ...[
                  Row(
                    children: [
                      _Stat(label: 'Allenamenti', value: '$workouts'),
                      _Stat(label: 'A settimana', value: (workouts / _weeks).toStringAsFixed(1)),
                      _Stat(label: 'Esercizi', value: '${summaries.length}'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ChartCard(
                    title: 'Allenamenti a settimana',
                    subtitle: avgMinutes == null ? null : 'Durata media $avgMinutes min',
                    child: SimpleBarChart(
                      unit: 'allenamenti',
                      points: [for (final w in weeks) ChartPoint(formatShortDate(w.weekStart), w.workouts.toDouble())],
                    ),
                  ),
                  if (weeks.any((w) => w.volume > 0))
                    _ChartCard(
                      title: 'Volume a settimana',
                      subtitle: 'Totale kg × ripetizioni',
                      child: TrendLineChart(
                        unit: 'kg',
                        points: [for (final w in weeks) ChartPoint(formatShortDate(w.weekStart), w.volume)],
                      ),
                    ),
                  if (trainings.isNotEmpty) _TrainingsCard(trainings: trainings, logs: logState.logs),
                  if (!muscles.isEmpty) MuscleVolumeCard(volume: muscles),
                  _buildExercises(summaries),
                ],
                _buildAiCard(plans, logs),
              ],
            )),
    );
  }

  Widget _buildFilters(List<WorkoutPlan> plans) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plans.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String?>(
              value: _planId,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.list_alt), labelText: 'Scheda'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tutte le schede')),
                for (final p in plans) DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _planId = v),
            ),
          ),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [for (final w in _periods) ButtonSegment(value: w, label: Text('$w settimane'))],
          selected: {_weeks},
          onSelectionChanged: (s) => setState(() => _weeks = s.first),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    final theme = Theme.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.insights, size: 56, color: theme.colorScheme.primary.withOpacity(0.6)),
          const SizedBox(height: 12),
          Text('Nessun allenamento nel periodo',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            'Apri una seduta, tocca un esercizio e premi "Salva" nella card Oggi: qui vedrai i tuoi progressi.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildExercises(List<ExerciseSummary> summaries) {
    final theme = Theme.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Esercizi', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Text('Progressi nel periodo · tocca per i dettagli', style: theme.textTheme.bodySmall),
          ),
          for (final s in summaries)
            ListTile(
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${s.logs.length} ${s.logs.length == 1 ? 'seduta' : 'sedute'} · ultima ${formatShortDate(s.lastLog.date)}'),
              trailing: _TrendBadge(summary: s),
              onTap: () => _openExercise(s),
            ),
        ],
      ),
    );
  }

  void _openExercise(ExerciseSummary summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, controller) => BlocBuilder<WorkoutLogCubit, WorkoutLogState>(
          builder: (context, state) {
            // Storico completo (non solo del periodo), unito per nome.
            final logs = state.logs.where((l) => l.historyKey == summary.key).toList()
              ..sort((a, b) => a.date.compareTo(b.date));
            return ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
              children: [
                Text(summary.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                ExerciseProgress(logs: logs),
                LogHistoryList(logs: logs),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAiCard(List<WorkoutPlan> plans, List<WorkoutLog> logs) {
    final theme = Theme.of(context);
    return AppCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text('Analisi con l’AI', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Copia istruzioni e dati del periodo selezionato, poi incollali in una chat AI '
            '(Claude, ChatGPT, Gemini…): riceverai un’analisi da personal trainer.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: logs.isEmpty ? null : () => _copyForAi(plans, logs),
            icon: const Icon(Icons.content_copy),
            label: const Text('Copia per l’AI'),
          ),
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Disponibile dopo il primo allenamento registrato.',
                  style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: AppCard(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _ChartCard({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _TrendBadge extends StatelessWidget {
  final ExerciseSummary summary;

  const _TrendBadge({required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = summary.progression;
    late final Color color;
    late final String text;
    IconData? icon;
    if (summary.stalled) {
      color = Colors.orange.shade700;
      text = 'fermo';
      icon = Icons.pause_circle_outline;
    } else if (p == null) {
      color = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
      text = 'nuovo';
    } else if (p >= 0) {
      color = Colors.green.shade600;
      text = '+${p.toStringAsFixed(1)}%';
      icon = Icons.arrow_upward;
    } else {
      color = Theme.of(context).colorScheme.error;
      text = '${p.toStringAsFixed(1)}%';
      icon = Icons.arrow_downward;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 2)],
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 12),
          const Expanded(child: Text('Impossibile caricare lo storico.')),
          TextButton(onPressed: onRetry, child: const Text('Riprova')),
        ],
      ),
    );
  }
}


/// Allenamenti passati del periodo (FR-05 §5.6): tocco → riepilogo.
class _TrainingsCard extends StatefulWidget {
  final List<Training> trainings;
  final List<WorkoutLog> logs;
  const _TrainingsCard({required this.trainings, required this.logs});

  @override
  State<_TrainingsCard> createState() => _TrainingsCardState();
}

class _TrainingsCardState extends State<_TrainingsCard> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = _all ? widget.trainings : widget.trainings.take(5).toList();
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('Allenamenti', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        for (final t in shown)
          ListTile(
            minTileHeight: 56,
            title: Text('${formatDayShort(t.startedAt)} · ${t.sessionName}'),
            subtitle: Text([
              '${t.autoStarted ? 'circa ' : ''}${formatDuration(t.endedAt!.difference(t.startedAt))}',
              () {
                final n = widget.logs.where((l) => l.trainingId == t.id).map((l) => l.historyKey).toSet().length;
                return n == 1 ? '1 esercizio' : '$n esercizi';
              }(),
            ].join(' · ')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (t.feeling != null) Text(feelingEmoji[t.feeling] ?? '', style: const TextStyle(fontSize: 20)),
              const Icon(Icons.chevron_right),
            ]),
            onTap: () => context.push('/training/${t.id}'),
          ),
        if (widget.trainings.length > shown.length || _all && widget.trainings.length > 5)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () => setState(() => _all = !_all),
                child: Text(_all ? 'Mostra meno' : 'Mostra tutti (${widget.trainings.length})'),
              ),
            ),
          ),
      ]),
    );
  }
}
