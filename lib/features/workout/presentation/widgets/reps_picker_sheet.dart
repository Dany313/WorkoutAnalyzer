import 'package:flutter/material.dart';

import '../../domain/entities/exercise_set.dart';

/// Ripetizioni scelte: target fisso ([maxReps] null) o intervallo.
class RepsChoice {
  final int reps;
  final int? maxReps;

  /// Applica la scelta a tutte le serie dell'esercizio.
  final bool applyToAll;

  const RepsChoice({required this.reps, this.maxReps, required this.applyToAll});

  ExerciseSet applyTo(ExerciseSet set) => set.copyWith(reps: reps, maxReps: maxReps);
}

const _maxFixed = 100;
const _maxRange = 50;

/// Selettore delle ripetizioni target: fisse (es. 10) o intervallo (es. 8–12).
/// Non permette mai uno stato non valido: se il minimo supera il massimo,
/// il massimo si sposta insieme.
class RepsPickerSheet extends StatefulWidget {
  final ExerciseSet set;
  final int setNumber;
  final int setCount;

  const RepsPickerSheet({super.key, required this.set, required this.setNumber, required this.setCount});

  static Future<RepsChoice?> show(BuildContext context,
          {required ExerciseSet set, required int setNumber, required int setCount}) =>
      showModalBottomSheet<RepsChoice>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => RepsPickerSheet(set: set, setNumber: setNumber, setCount: setCount),
      );

  @override
  State<RepsPickerSheet> createState() => _RepsPickerSheetState();
}

class _RepsPickerSheetState extends State<RepsPickerSheet> {
  late bool _range;
  late int _fixed;
  late int _min;
  late int _max;
  bool _applyToAll = true;

  @override
  void initState() {
    super.initState();
    final set = widget.set;
    _range = set.isRange;
    _fixed = set.reps.clamp(1, _maxFixed);
    _min = set.reps.clamp(1, _maxRange - 1);
    _max = set.isRange ? set.maxReps!.clamp(_min + 1, _maxRange) : (_min + 4).clamp(_min + 1, _maxRange);
  }

  void _setMode(bool range) => setState(() {
        if (range == _range) return;
        _range = range;
        if (range) {
          // 8 → 8–12
          _min = _fixed.clamp(1, _maxRange - 1);
          _max = (_min + 4).clamp(_min + 1, _maxRange);
        } else {
          // 8–12 → 8
          _fixed = _min;
        }
      });

  void _changeMin(int delta) => setState(() {
        _min = (_min + delta).clamp(1, _maxRange - 1);
        if (_max <= _min) _max = _min + 1;
      });

  void _changeMax(int delta) => setState(() {
        _max = (_max + delta).clamp(2, _maxRange);
        if (_min >= _max) _min = _max - 1;
      });

  void _confirm() => Navigator.pop(
        context,
        RepsChoice(
          reps: _range ? _min : _fixed,
          maxReps: _range ? _max : null,
          applyToAll: widget.setCount > 1 && _applyToAll,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 600;
    const buttonSize = Size(44, 48);
    final confirm = FilledButton(
      style: FilledButton.styleFrom(minimumSize: buttonSize),
      onPressed: _confirm,
      child: const Text('Conferma'),
    );
    final cancel = TextButton(
      style: TextButton.styleFrom(minimumSize: buttonSize),
      onPressed: () => Navigator.pop(context),
      child: const Text('Annulla'),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ripetizioni · serie ${widget.setNumber}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Fisse')),
                ButtonSegment(value: true, label: Text('Intervallo')),
              ],
              selected: {_range},
              onSelectionChanged: (s) => _setMode(s.first),
            ),
            const SizedBox(height: 24),
            if (_range)
              Row(
                children: [
                  Expanded(child: _Stepper(label: 'da', value: _min, onChanged: _changeMin, keyName: 'min')),
                  const SizedBox(width: 12),
                  Expanded(child: _Stepper(label: 'a', value: _max, onChanged: _changeMax, keyName: 'max')),
                ],
              )
            else
              _Stepper(
                value: _fixed,
                keyName: 'fixed',
                onChanged: (d) => setState(() => _fixed = (_fixed + d).clamp(1, _maxFixed)),
              ),
            const SizedBox(height: 16),
            if (widget.setCount > 1)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Applica a tutte le serie'),
                value: _applyToAll,
                onChanged: (v) => setState(() => _applyToAll = v),
              ),
            const SizedBox(height: 8),
            if (wide)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [cancel, const SizedBox(width: 8), confirm])
            else ...[
              confirm,
              const SizedBox(height: 4),
              cancel,
            ],
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String? label;
  final int value;
  final ValueChanged<int> onChanged;
  final String keyName;

  const _Stepper({this.label, required this.value, required this.onChanged, required this.keyName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        if (label != null) Text(label!, style: theme.textTheme.bodySmall),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              key: Key('$keyName-minus'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => onChanged(-1),
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '$value',
                key: Key('$keyName-value'),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton.filledTonal(
              key: Key('$keyName-plus'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => onChanged(1),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }
}
