import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_card.dart';
import '../domain/muscle_stats.dart';
import 'exercises_page.dart';

/// "Serie a settimana per muscolo" (FR-04 §6.6): barre orizzontali con una
/// fascia tenue 10–20 come riferimento, senza colori di giudizio.
class MuscleVolumeCard extends StatelessWidget {
  final MuscleVolume volume;
  const MuscleVolumeCard({super.key, required this.volume});

  bool get _onlyThisWeek => volume.completeWeeks == 0;

  double _value(MuscleSets m) => _onlyThisWeek ? m.thisWeek : m.average;

  void _showDetails(BuildContext context, MuscleSets m) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(m.muscle.label, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                [
                  if (!_onlyThisWeek) 'Media: ${m.average.round()} serie a settimana',
                  'Questa settimana: ${_fmt(m.thisWeek)}',
                ].join(' · '),
                style: theme.textTheme.bodyMedium,
              ),
              if (m.exercises.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Esercizi che contribuiscono (media a settimana)', style: theme.textTheme.labelLarge),
                for (final (name, sets) in m.exercises)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    minTileHeight: 44,
                    title: Text(name),
                    trailing: Text(_fmt(sets), style: theme.textTheme.titleMedium),
                  ),
              ],
              const SizedBox(height: 8),
              Text('Le serie di un muscolo secondario contano mezza serie.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Con una media disponibile, i muscoli allenati solo questa settimana
    // (media 0) vanno in una riga a parte invece di barre vuote.
    final shown = [for (final m in volume.muscles) if (_onlyThisWeek || _value(m) >= 0.5) m];
    final recentOnly = [for (final m in volume.muscles) if (!_onlyThisWeek && _value(m) < 0.5 && m.thisWeek > 0) m];
    final maxValue = shown.fold<double>(0, (m, e) => math.max(m, _value(e)));
    final scale = math.max(maxValue, hypertrophyBand.$2 + 2.0);
    final weeksText = volume.completeWeeks == 1 ? 'nell\'ultima settimana completa' : 'nelle ultime ${volume.completeWeeks} settimane complete';

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Serie a settimana per muscolo',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text(
            _onlyThisWeek ? 'Questa settimana (ancora in corso) · tocca un muscolo' : 'Media $weeksText · tocca un muscolo',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final m in shown)
            _BarRow(
              label: m.muscle.label,
              value: _value(m),
              scale: scale,
              onTap: () => _showDetails(context, m),
            ),
          if (recentOnly.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Solo questa settimana: ${recentOnly.map((m) => '${m.muscle.label} ${_fmt(m.thisWeek)}').join(' · ')}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              Container(
                width: 16,
                height: 10,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Fascia indicativa per l\'ipertrofia (${hypertrophyBand.$1}–${hypertrophyBand.$2} serie)',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ]),
          ],
          if (volume.withoutMuscle > 0) ...[
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Text('Senza muscolo indicato: ${_fmt(volume.withoutMuscle)} serie',
                    style: theme.textTheme.bodyMedium),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () => context.push('/exercises', extra: const WithoutMuscle()),
                child: const Text('Completa ›'),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

/// Numero intero (le mezze serie si arrotondano).
String _fmt(double v) => '${v.round()}';

class _BarRow extends StatelessWidget {
  final String label;
  final double value;
  final double scale;
  final VoidCallback onTap;

  const _BarRow({required this.label, required this.value, required this.scale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 44,
        child: Row(children: [
          SizedBox(
            width: 104,
            child: Text(label, style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth;
              final (lo, hi) = hypertrophyBand;
              return Stack(fit: StackFit.expand, children: [
                Positioned(
                  left: w * lo / scale,
                  width: w * (hi - lo) / scale,
                  top: 8,
                  bottom: 8,
                  child: Container(color: theme.colorScheme.primary.withValues(alpha: 0.12)),
                ),
                Positioned(
                  left: 0,
                  top: 15,
                  height: 14,
                  width: math.min(w, math.max(2, w * value / scale)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ]);
            }),
          ),
          SizedBox(
            width: 36,
            child: Text(_fmt(value),
                textAlign: TextAlign.right,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }
}
