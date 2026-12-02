import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../utils/format.dart';

class ChartPoint {
  final String label;
  final double value;

  const ChartPoint(this.label, this.value);
}

/// Intervallo "comodo" per l'asse Y (1, 2, 2.5, 5 × 10^n).
double _niceInterval(double range, {int ticks = 4}) {
  if (range <= 0) return 1;
  final raw = range / ticks;
  final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  for (final m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (raw <= m * magnitude) return m * magnitude;
  }
  return 10 * magnitude;
}

/// Mostra al massimo ~5 etichette sull'asse X.
/// Le etichette si contano dall'ultima, così l'ultima c'è sempre
/// e non si sovrappone alla precedente.
bool _showLabel(int index, int count) {
  if (count <= 5) return true;
  final step = (count / 4).ceil();
  return (count - 1 - index) % step == 0;
}

FlTitlesData _titles(BuildContext context, List<ChartPoint> points, double interval, String unit) {
  final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11);
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 44,
        interval: interval,
        getTitlesWidget: (value, meta) => SideTitleWidget(
          meta: meta,
          child: Text(formatNumber(value), style: style),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 28,
        interval: 1,
        getTitlesWidget: (value, meta) {
          final i = value.round();
          if (i < 0 || i >= points.length || value != i.toDouble() || !_showLabel(i, points.length)) {
            return const SizedBox.shrink();
          }
          return SideTitleWidget(meta: meta, child: Text(points[i].label, style: style));
        },
      ),
    ),
  );
}

FlGridData _grid(BuildContext context, double interval) => FlGridData(
      drawVerticalLine: false,
      horizontalInterval: interval,
      getDrawingHorizontalLine: (_) => FlLine(
        color: Theme.of(context).dividerColor.withOpacity(0.15),
        strokeWidth: 1,
      ),
    );

/// Grafico a linee semplice: un punto per seduta o settimana.
class TrendLineChart extends StatelessWidget {
  final List<ChartPoint> points;
  final String unit;
  final double height;

  const TrendLineChart({super.key, required this.points, required this.unit, this.height = 200});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final values = points.map((p) => p.value);
    final minV = values.reduce(math.min), maxV = values.reduce(math.max);
    final interval = _niceInterval(maxV - minV == 0 ? (maxV == 0 ? 1 : maxV * 0.2) : maxV - minV);
    final minY = math.max(0.0, ((minV - interval / 2) / interval).floor() * interval);
    final maxY = ((maxV + interval / 2) / interval).ceil() * interval;

    return Container(
      height: height,
      // Spazio per l'ultima etichetta dell'asse X.
      padding: const EdgeInsets.only(right: 16),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: math.max(1, points.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          gridData: _grid(context, interval),
          borderData: FlBorderData(show: false),
          titlesData: _titles(context, points, interval, unit),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => Theme.of(context).colorScheme.inverseSurface,
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        '${points[s.x.toInt()].label}\n${formatNumber(double.parse(s.y.toStringAsFixed(1)))} $unit',
                        TextStyle(color: Theme.of(context).colorScheme.onInverseSurface, fontWeight: FontWeight.w600),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value)],
              color: color,
              barWidth: 3,
              isCurved: true,
              preventCurveOverShooting: true,
              dotData: FlDotData(show: points.length <= 20),
              belowBarData: BarAreaData(show: true, color: color.withOpacity(0.12)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grafico a barre semplice (es. allenamenti a settimana).
class SimpleBarChart extends StatelessWidget {
  final List<ChartPoint> points;
  final String unit;
  final double height;

  const SimpleBarChart({super.key, required this.points, required this.unit, this.height = 180});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final maxV = points.map((p) => p.value).fold(0.0, math.max);
    final interval = maxV <= 5 ? 1.0 : _niceInterval(maxV);
    final maxY = math.max(interval, (maxV / interval).ceil() * interval);

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: _grid(context, interval),
          borderData: FlBorderData(show: false),
          titlesData: _titles(context, points, interval, unit),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              fitInsideHorizontally: true,
              getTooltipColor: (_) => Theme.of(context).colorScheme.inverseSurface,
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                '${points[group.x].label}\n${formatNumber(rod.toY)} $unit',
                TextStyle(color: Theme.of(context).colorScheme.onInverseSurface, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: points[i].value,
                  color: color,
                  width: points.length > 8 ? 10 : 18,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ]),
          ],
        ),
      ),
    );
  }
}
