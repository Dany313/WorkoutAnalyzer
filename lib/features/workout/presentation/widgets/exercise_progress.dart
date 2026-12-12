import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/charts.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/workout_stats.dart';

/// Andamento di un esercizio: un'unica metrica ("Forza") e i record personali.
class ExerciseProgress extends StatelessWidget {
  /// Storico dell'esercizio, dal più vecchio al più recente.
  final List<WorkoutLog> logs;

  const ExerciseProgress({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final records = personalRecords(logs);
    final bodyweight = logs.isNotEmpty && !logs.any(usesWeight);
    final change = progressionPercent(logs);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bodyweight ? 'Andamento' : 'Forza',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (change != null) _ChangeBadge(percent: change),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            bodyweight
                ? 'Ripetizioni totali per seduta'
                : 'Unisce peso e ripetizioni di tutte le serie: sale quando aumenti il peso o le ripetizioni, anche in una sola serie.',
            style: theme.textTheme.bodySmall,
          ),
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
          else
            TrendLineChart(
              unit: bodyweight ? 'rip' : 'kg',
              points: [for (final l in logs) ChartPoint(formatShortDate(l.date), performance(l))],
            ),
          if (records != null && !bodyweight) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                _Record(label: 'Forza max', value: '${formatNumber((records.strength * 10).roundToDouble() / 10)} kg'),
                _Record(label: 'Peso max', value: '${formatNumber(records.topWeight)} kg'),
                _Record(label: 'Massimale', value: '${formatNumber(_half(records.oneRepMax))} kg'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static double _half(double v) => (v * 2).roundToDouble() / 2;
}

/// Variazione dalla prima all'ultima seduta, es. "+3,3%".
class _ChangeBadge extends StatelessWidget {
  final double percent;

  const _ChangeBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final up = percent > 0.05, down = percent < -0.05;
    final color = up ? theme.colorScheme.primary : (down ? theme.colorScheme.error : theme.textTheme.bodySmall?.color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(up ? Icons.trending_up : (down ? Icons.trending_down : Icons.trending_flat), size: 18, color: color),
        const SizedBox(width: 4),
        Text(
          '${percent >= 0 ? '+' : ''}${percent.toStringAsFixed(1)}%',
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
      ],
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
