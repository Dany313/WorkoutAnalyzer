import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../workout/domain/entities/workout_log.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';
import 'library_cubit.dart';
import 'muscle_editor.dart';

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

  /// Mostra "Crea …" (non serve, ad esempio, per scegliere con cosa unire).
  final bool allowCreate;

  /// Esercizio da non proporre (ad esempio se stesso nell'unione).
  final String? excludeId;

  /// Apre direttamente il passo "Crea" con questo nome.
  final String? startCreating;

  const ExercisePickerSheet({
    super.key,
    required this.title,
    this.allowCreate = true,
    this.excludeId,
    this.startCreating,
  });

  static Future<PickedExercise?> show(
    BuildContext context, {
    String title = 'Nuovo esercizio',
    bool allowCreate = true,
    String? excludeId,
    String? startCreating,
  }) =>
      showModalBottomSheet<PickedExercise>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ExercisePickerSheet(
          title: title,
          allowCreate: allowCreate,
          excludeId: excludeId,
          startCreating: startCreating,
        ),
      );

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  final _query = TextEditingController();

  /// Nome dell'esercizio da creare; null mentre si cerca.
  late String? _creating = widget.startCreating;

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
    final defs = context
        .select<LibraryCubit, List<ExerciseDefinition>>((c) => c.state.definitions)
        .where((d) => d.id != widget.excludeId)
        .toList();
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
              } else if (text.isNotEmpty && widget.allowCreate) {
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
                      widget.allowCreate
                          ? 'Scrivi per cercare tra ${defs.length} esercizi, oppure per crearne uno nuovo.'
                          : 'Scrivi per cercare tra ${defs.length} esercizi.',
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
                if (!exact && widget.allowCreate)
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
  var _muscles = const MuscleSelection();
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
            primaryMuscle: _muscles.primary,
            secondaryMuscles: _muscles.secondaryList,
            equipment: _muscles.equipment,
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
              MuscleEditor(value: _muscles, onChanged: (v) => setState(() => _muscles = v)),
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
