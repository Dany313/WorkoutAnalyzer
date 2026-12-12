import 'package:flutter/material.dart';
import '../../../core/presentation/widgets/confirm_discard_dialog.dart';
import 'fixed_note.dart';
import '../../workout/domain/entities/exercise.dart';
import '../../workout/presentation/widgets/progression_settings.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_card.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import '../../workout/domain/logic/log_queries.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_state.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../../workout/presentation/widgets/exercise_progress.dart';
import '../../workout/presentation/widgets/log_history_list.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';
import 'exercise_picker_sheet.dart';
import 'library_cubit.dart';
import 'muscle_editor.dart';

/// Dettaglio di un esercizio della libreria (FR-04 §6.3).
class ExerciseDetailPage extends StatelessWidget {
  final String id;
  const ExerciseDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryCubit>().state;
    final def = library.byId[id];
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final plans = context.select<WorkoutCubit, List<WorkoutPlan>>(
        (c) => c.state.maybeWhen(loaded: (p) => p, orElse: () => const <WorkoutPlan>[]));

    if (def == null || def.archived) {
      final target = def?.mergedInto == null ? null : library.byId[def!.mergedInto];
      return Scaffold(
        appBar: AppBar(title: const Text('Esercizio')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                target != null ? 'Questo esercizio è stato unito a "${target.name}".' : 'Esercizio non trovato.',
                textAlign: TextAlign.center,
              ),
              if (target != null) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => context.pushReplacement('/exercises/${target.id}'),
                  child: const Text('Apri'),
                ),
              ],
            ]),
          ),
        ),
      );
    }

    final history = logsForExercise(logs, def.name, definitionId: def.id);
    final uses = usedIn(plans, def.id);

    return Scaffold(
      appBar: AppBar(title: Text(def.name)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          _HeaderCard(definition: def),
          _NoteCard(definitionId: def.id),
          ExerciseProgress(logs: history),
          AppCard(
            margin: const EdgeInsets.only(bottom: 16),
            child: ProgressionSettings(
              shared: true,
              exercise: Exercise(
                id: def.id,
                name: def.name,
                description: '',
                sets: const [],
                weightIncrement: def.weightIncrement,
                progressionEnabled: def.progressionEnabled,
              ),
              onChanged: (e) => context.read<LibraryCubit>().update(
                    def.copyWith(weightIncrement: e.weightIncrement, progressionEnabled: e.progressionEnabled),
                  ),
            ),
          ),
          LogHistoryList(logs: history),
          _UsedInCard(uses: uses),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.merge_type),
            label: const Text('Unisci con un altro esercizio…'),
            onPressed: () => _pickAndMerge(context, def),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const Key('exercise-delete'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Elimina'),
            onPressed: uses.isEmpty ? () => _delete(context, def, history.length) : null,
          ),
          if (uses.isNotEmpty)
            Text(
              'Non si può eliminare perché è in una scheda. Toglilo dalle schede o uniscilo a un altro esercizio.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  Future<void> _pickAndMerge(BuildContext context, ExerciseDefinition def) async {
    final picked = await ExercisePickerSheet.show(
      context,
      title: 'Unisci "${def.name}" con…',
      allowCreate: false,
      excludeId: def.id,
    );
    if (picked == null || !context.mounted) return;
    await confirmAndMerge(context, def, picked.definition, openResult: true);
  }

  Future<void> _delete(BuildContext context, ExerciseDefinition def, int sessions) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminare "${def.name}"?'),
        content: Text(sessions == 0
            ? 'Non comparirà più tra gli esercizi.'
            : 'Non comparirà più tra gli esercizi. Le $sessions sedute registrate restano nello storico e in Analisi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final library = context.read<LibraryCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    if (await library.delete(def.id)) {
      router.pop();
      messenger.showSnackBar(SnackBar(
        content: Text('"${def.name}" eliminato'),
        action: SnackBarAction(label: 'Annulla', onPressed: () => library.update(def)),
      ));
    }
  }
}

/// Conferma e unisce [from] in [into]; per 10 secondi si può annullare.
Future<void> confirmAndMerge(
  BuildContext context,
  ExerciseDefinition from,
  ExerciseDefinition into, {
  bool openResult = false,
}) async {
  final usage = usageByDefinition(context.read<WorkoutLogCubit>().state.logs);
  final a = usage[from.id]?.sessions ?? 0, b = usage[into.id]?.sessions ?? 0;
  String count(int n) => switch (n) { 0 => 'nessuna seduta', 1 => '1 seduta', _ => '$n sedute' };
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Unire gli esercizi?'),
      content: Text(
        'Unire "${from.name}" (${count(a)}) in "${into.name}" (${count(b)})?\n\n'
        '${a + b == 0 ? 'Avranno' : 'Le ${count(a + b)} avranno'} un unico storico. Le schede useranno "${into.name}".',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unisci')),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;

  final library = context.read<LibraryCubit>();
  final workouts = context.read<WorkoutCubit>();
  final logs = context.read<WorkoutLogCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  Future<void> reload() => Future.wait([workouts.loadPlans(), logs.load()]);

  try {
    final undo = await library.merge(from.id, into.id);
    await reload();
    if (undo == null) return;
    if (openResult) router.pushReplacement('/exercises/${into.id}');
    messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 10),
      content: Text('Uniti in "${into.name}"'),
      action: SnackBarAction(
        label: 'Annulla',
        onPressed: () async {
          await library.undo(undo);
          await reload();
        },
      ),
    ));
  } catch (e) {
    debugPrint('Unione esercizi: $e');
    messenger.showSnackBar(const SnackBar(content: Text('Non è stato possibile unire gli esercizi. Riprova.')));
  }
}

class _HeaderCard extends StatelessWidget {
  final ExerciseDefinition definition;
  const _HeaderCard({required this.definition});

  Future<void> _rename(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: definition.name),
    );
    if (name == null || name.trim().isEmpty || name.trim() == definition.name || !context.mounted) return;
    final workouts = context.read<WorkoutCubit>();
    final logs = context.read<WorkoutLogCubit>();
    await context.read<LibraryCubit>().rename(definition.id, name);
    await Future.wait([workouts.loadPlans(), logs.load()]);
  }

  Future<void> _editMuscles(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => BlocProvider.value(
          value: context.read<LibraryCubit>(),
          child: _MuscleSheet(id: definition.id),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => _rename(context),
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(children: [
                Expanded(
                  child: Text(definition.name,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                ),
                Icon(Icons.edit_outlined, semanticLabel: 'Rinomina', color: theme.colorScheme.primary),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          if (definition.primaryMuscle == null && definition.equipment == null)
            Text('Muscoli e attrezzo non indicati.', style: muted)
          else
            Wrap(spacing: 8, runSpacing: 4, children: [
              if (definition.primaryMuscle != null)
                Chip(
                  label: Text(definition.primaryMuscle!.label),
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                ),
              for (final m in definition.secondaryMuscles) Chip(label: Text(m.label)),
              if (definition.equipment != null)
                Chip(avatar: const Icon(Icons.fitness_center, size: 16), label: Text(definition.equipment!.label)),
            ]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              icon: const Icon(Icons.tune),
              label: const Text('Modifica muscoli e attrezzo'),
              onPressed: () => _editMuscles(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ogni tocco si salva subito (modificare dove si legge).
class _MuscleSheet extends StatelessWidget {
  final String id;
  const _MuscleSheet({required this.id});

  @override
  Widget build(BuildContext context) {
    final def = context.select<LibraryCubit, ExerciseDefinition?>((c) => c.state.byId[id]);
    if (def == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(def.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          MuscleEditor(
            value: MuscleSelection.of(def),
            onChanged: (v) => context.read<LibraryCubit>().update(v.applyTo(def)),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => Navigator.pop(context),
            child: const Text('Fatto'),
          ),
        ],
      ),
    );
  }
}

class _UsedInCard extends StatelessWidget {
  final List<(WorkoutPlan, String, String)> uses;
  const _UsedInCard({required this.uses});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Usato in', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          if (uses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Non è in nessuna scheda.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
          for (final (plan, sessionId, sessionName) in uses)
            ListTile(
              minTileHeight: 48,
              title: Text(sessionName),
              subtitle: Text(plan.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(
                '/plan/${plan.id}/session/$sessionId',
                extra: plan.sessions.firstWhere((s) => s.id == sessionId),
              ),
            ),
        ],
      ),
    );
  }
}

/// Il controller vive con il dialogo: resta valido anche durante l'animazione di chiusura.
class _RenameDialog extends StatefulWidget {
  final String initial;
  const _RenameDialog({required this.initial});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Rinomina'),
        content: TextField(
          key: const Key('rename-field'),
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(helperText: 'Vale in tutte le schede; lo storico resta collegato.'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('Salva')),
        ],
      );
}


/// Card "Nota" (FR-06 §5.4); chiede conferma se si esce con modifiche non salvate.
class _NoteCard extends StatefulWidget {
  final String definitionId;
  const _NoteCard({required this.definitionId});

  @override
  State<_NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<_NoteCard> {
  bool _dirty = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await confirmDiscard(context,
            message: 'Hai modificato la nota ma non hai premuto "Salva". Uscire senza salvare?')) {
          setState(() => _dirty = false);
          navigator.pop();
        }
      },
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Nota', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          FixedNoteBox(
            definitionId: widget.definitionId,
            onDirtyChanged: (dirty) => setState(() => _dirty = dirty),
          ),
        ]),
      ),
    );
  }
}
