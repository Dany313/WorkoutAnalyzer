import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class NumberPickerSheet extends StatefulWidget {
  final double initialValue;
  final double minValue;
  final double maxValue;
  final List<double> availableSteps;
  final double initialStep;
  final String title;
  final String unit;
  final ValueChanged<double> onSaved;

  const NumberPickerSheet({
    super.key,
    required this.initialValue,
    required this.minValue,
    required this.maxValue,
    required this.availableSteps,
    required this.initialStep,
    required this.title,
    required this.unit,
    required this.onSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required double initialValue,
    required double minValue,
    required double maxValue,
    required List<double> availableSteps,
    required double initialStep,
    required String title,
    required String unit,
    required ValueChanged<double> onSaved,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NumberPickerSheet(
        initialValue: initialValue,
        minValue: minValue,
        maxValue: maxValue,
        availableSteps: availableSteps,
        initialStep: initialStep,
        title: title,
        unit: unit,
        onSaved: onSaved,
      ),
    );
  }

  @override
  State<NumberPickerSheet> createState() => _NumberPickerSheetState();
}

class _NumberPickerSheetState extends State<NumberPickerSheet> {
  late double _currentStep;
  late double _currentValue;
  late FixedExtentScrollController _scrollController;
  late int _itemCount;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;
    
    // Assicurati che il valore iniziale sia un multiplo dello step
    final closestIndex = ((widget.initialValue - widget.minValue) / _currentStep).round();
    _currentValue = widget.minValue + (closestIndex * _currentStep);
    
    _updateItemCount();
    _scrollController = FixedExtentScrollController(initialItem: closestIndex);
  }

  void _updateItemCount() {
    _itemCount = ((widget.maxValue - widget.minValue) / _currentStep).floor() + 1;
  }

  void _onStepChanged(double newStep) {
    setState(() {
      _currentStep = newStep;
      _updateItemCount();
      
      // Calcola il nuovo indice basato sul valore corrente per mantenere la selezione il più simile possibile
      final newIndex = ((_currentValue - widget.minValue) / _currentStep).round().clamp(0, _itemCount - 1);
      _currentValue = widget.minValue + (newIndex * _currentStep);
      
      // Aggiorna il controller, ma ricreandolo poiché initialItem deve cambiare
      _scrollController.dispose();
      _scrollController = FixedExtentScrollController(initialItem: newIndex);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.only(top: 24, bottom: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          // Selettore dello Step
          if (widget.availableSteps.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SegmentedButton<double>(
                showSelectedIcon: false,
                segments: widget.availableSteps.map((step) {
                  final label = step % 1 == 0 ? step.toInt().toString() : step.toString();
                  return ButtonSegment<double>(
                    value: step,
                    label: Text('±$label'),
                  );
                }).toList(),
                selected: {_currentStep},
                onSelectionChanged: (Set<double> newSelection) {
                  _onStepChanged(newSelection.first);
                },
              ),
            ),
          const SizedBox(height: 24),
          // Picker
          SizedBox(
            height: 200,
            child: CupertinoPicker.builder(
              key: ValueKey(_currentStep),
              scrollController: _scrollController,
              itemExtent: 48,
              onSelectedItemChanged: (index) {
                setState(() {
                  _currentValue = widget.minValue + (index * _currentStep);
                });
              },
              childCount: _itemCount,
              itemBuilder: (context, index) {
                final value = widget.minValue + (index * _currentStep);
                final displayValue = value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
                return Center(
                  child: Text(
                    '$displayValue ${widget.unit}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: _currentValue == value ? FontWeight.bold : FontWeight.normal,
                      color: _currentValue == value 
                        ? Theme.of(context).colorScheme.primary 
                        : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  widget.onSaved(_currentValue);
                  Navigator.pop(context);
                },
                child: const Text('Conferma', style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
