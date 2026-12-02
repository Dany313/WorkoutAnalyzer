import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/charts.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/workout_stats.dart';

/// Andamento di un esercizio: grafico con 3 metriche e record personali.
class ExerciseProgress extends StatefulWidget {
  /// Storico dell'esercizio, dal più vecchio al più recente.
  final List<WorkoutLog> logs;

  const ExerciseProgress({super.key, required this.logs});

  @override
  State<ExerciseProgress> createState() => _ExerciseProgressState();
}

class _ExerciseProgressState extends State<ExerciseProgress> {
  ExerciseMetric _metric = ExerciseMetric.weight;

  static const _labels = {
    ExerciseMetric.weight: 'Peso',
    ExerciseMetric.oneRepMax: 'Massimale',
    ExerciseMetric.volume: 'Volume',
  };

  static const _hints = {
    ExerciseMetric.weight: 'Carico più alto di ogni seduta',
    ExerciseMetric.oneRepMax: 'Massimale stimato da peso e ripetizioni',
    ExerciseMetric.volume: 'Totale kg × ripetizioni di ogni seduta',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = widget.logs;
    final records = personalRecords(logs);
    final bodyweight = records != null && records.topWeight == 0;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Andamento', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (logs.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  Icon(Icons.show_chart, color: theme.textTheme.bodySmall?.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      logs.isEmpty
                          ? 'Registra il primo allenamento: dal secondo in poi qui vedrai il grafico dei progressi.'
                          : 'Ancora un allenamento registrato e qui comparirà il grafico dei progressi.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
                    ),
                  ),
                ],
              ),
            )
          else if (bodyweight)
            ...[
              Text('Ripetizioni totali per seduta', style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              TrendLineChart(
                unit: 'rip',
                points: [for (final l in logs) ChartPoint(formatShortDate(l.date), totalReps(l).toDouble())],
              ),
            ]
          else ...[
            SegmentedButton<ExerciseMetric>(
              showSelectedIcon: false,
              segments: [
                for (final m in ExerciseMetric.values) ButtonSegment(value: m, label: Text(_labels[m]!)),
              ],
              selected: {_metric},
              onSelectionChanged: (s) => setState(() => _metric = s.first),
            ),
            const SizedBox(height: 8),
            Text(_hints[_metric]!, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            TrendLineChart(
              unit: 'kg',
              points: [for (final l in logs) ChartPoint(formatShortDate(l.date), metricValue(l, _metric))],
            ),
          ],
          if (records != null && !bodyweight) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                _Record(label: 'Peso max', value: '${formatNumber(records.topWeight)} kg'),
                _Record(label: 'Massimale', value: '${formatNumber((records.oneRepMax * 2).roundToDouble() / 2)} kg'),
                _Record(label: 'Volume max', value: '${formatNumber(records.volume.roundToDouble())} kg'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Record extends StatelessWidget {
  final String label;
  final String value;

  const _Record({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events_outlined, size: 14, color: theme.textTheme.bodySmall?.color),
              const SizedBox(width: 4),
              Flexible(child: Text(label, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}
