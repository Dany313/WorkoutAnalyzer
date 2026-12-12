import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../workout/domain/entities/workout_log.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';
import 'library_cubit.dart';

/// Esercizio scelto (o appena creato) con le indicazioni facoltative per la scheda.
class PickedExercise {
  final ExerciseDefinition definition;
  final String description;
  const PickedExercise(this.definition, [this.description = '']);
}

/// Cerca nella libreria o crea un nuovo esercizio (FR-04 §6.1).
/// Un tocco su un risultato lo sceglie subito.
class ExercisePickerSheet extends StatefulWidget {
  final String title;
  const ExercisePickerSheet({super.key, required this.title});

  static Future<PickedExercise?> show(BuildContext context, {String title = 'Nuovo esercizio'}) =>
      showModalBottomSheet<PickedExercise>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ExercisePickerSheet(title: title),
      );

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  final _query = TextEditingController();

  /// Nome dell'esercizio da creare; null mentre si cerca.
  String? _creating;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.85;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: _creating == null
            ? _buildSearch(context)
            : _CreateStep(
                initialName: _creating!,
                onBack: () => setState(() => _creating = null),
              ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final defs = context.select<LibraryCubit, List<ExerciseDefinition>>((c) => c.state.definitions);
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final text = _query.text.trim();
    final results = searchDefinitions(defs, text).take(40).toList();
    final recent = text.isEmpty ? recentDefinitions(defs, logs) : const <ExerciseDefinition>[];
    final exact = defs.any((d) => searchKey(d.name) == searchKey(text));
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(title: widget.title),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const Key('exercise-search'),
            controller: _query,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cerca o scrivi il nome…',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (results.isNotEmpty && exact) {
                Navigator.pop(context, PickedExercise(results.first));
              } else if (text.isNotEmpty) {
                setState(() => _creating = text);
              }
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              if (text.isEmpty) ...[
                if (recent.isNotEmpty) ...[
                  const _SectionLabel('Usati di recente'),
                  for (final d in recent) _ResultTile(definition: d),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Scrivi per cercare tra ${defs.length} esercizi, oppure per crearne uno nuovo.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
              ] else ...[
                if (results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text('Nessun esercizio trovato.',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  )
                else ...[
                  _SectionLabel('Risultati per "$text"'),
                  for (final d in results) _ResultTile(definition: d),
                ],
                if (!exact)
                  ListTile(
                    key: const Key('exercise-create'),
                    minTileHeight: 56,
                    leading: Icon(Icons.add, color: theme.colorScheme.primary),
                    title: Text('Crea "$text" come nuovo esercizio',
                        style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
                    onTap: () => setState(() => _creating = text),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  const _Header({required this.title, this.onBack});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Indietro', onPressed: onBack)
            else
              const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis),
            ),
            IconButton(icon: const Icon(Icons.close), tooltip: 'Chiudi', onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

class _ResultTile extends StatelessWidget {
  final ExerciseDefinition definition;
  const _ResultTile({required this.definition});

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 56,
        title: Text(definition.name),
        trailing: definition.primaryMuscle == null
            ? null
            : Text(definition.primaryMuscle!.label,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        onTap: () => Navigator.pop(context, PickedExercise(definition)),
      );
}

/// Mini passo "Crea": solo il nome è necessario, il resto si può saltare.
class _CreateStep extends StatefulWidget {
  final String initialName;
  final VoidCallback onBack;
  const _CreateStep({required this.initialName, required this.onBack});

  @override
  State<_CreateStep> createState() => _CreateStepState();
}

class _CreateStepState extends State<_CreateStep> {
  late final _name = TextEditingController(text: widget.initialName);
  final _notes = TextEditingController();
  MuscleGroup? _primary;
  final _secondary = <MuscleGroup>{};
  Equipment? _equipment;
  bool _showNotes = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final def = await context.read<LibraryCubit>().create(
            name: name,
            primaryMuscle: _primary,
            secondaryMuscles: [for (final m in MuscleGroup.values) if (_secondary.contains(m) && m != _primary) m],
            equipment: _equipment,
          );
      if (mounted) Navigator.pop(context, PickedExercise(def, _notes.text.trim()));
    } catch (e) {
      debugPrint('Creazione esercizio: $e');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Non è stato possibile creare l\'esercizio. Riprova.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);
    final hint = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(title: 'Nuovo esercizio', onBack: widget.onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                key: const Key('create-name'),
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nome'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              Text('Muscolo principale', style: label),
              Text('Facoltativo: serve per contare le serie per muscolo.', style: hint),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final m in MuscleGroup.values)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(m.label),
                    selected: _primary == m,
                    onSelected: (on) => setState(() {
                      _primary = on ? m : null;
                      _secondary.remove(m);
                    }),
                  ),
              ]),
              const SizedBox(height: 20),
              Text('Altri muscoli coinvolti', style: label),
              Text('Facoltativo.', style: hint),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                // Il muscolo principale resta al suo posto, disattivato: i chip non si spostano.
                for (final m in MuscleGroup.values)
                  FilterChip(
                    showCheckmark: false,
                    label: Text(m.label),
                    selected: _secondary.contains(m) && m != _primary,
                    onSelected: m == _primary
                        ? null
                        : (on) => setState(() => on ? _secondary.add(m) : _secondary.remove(m)),
                  ),
              ]),
              const SizedBox(height: 20),
              Text('Attrezzo', style: label),
              Text('Facoltativo.', style: hint),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final e in Equipment.values)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(e.label),
                    selected: _equipment == e,
                    onSelected: (on) => setState(() => _equipment = on ? e : null),
                  ),
              ]),
              const SizedBox(height: 12),
              if (_showNotes)
                TextField(
                  controller: _notes,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Indicazioni per questa scheda',
                    hintText: 'es. fermo 1 s al petto',
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Aggiungi indicazioni'),
                    onPressed: () => setState(() => _showNotes = true),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            key: const Key('create-confirm'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _name.text.trim().isEmpty || _busy ? null : _create,
            child: const Text('Crea e aggiungi'),
          ),
        ),
      ],
    );
  }
}
