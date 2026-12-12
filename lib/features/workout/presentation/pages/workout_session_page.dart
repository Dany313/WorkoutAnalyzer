import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_item.dart';
import '../../domain/entities/exercise.dart';
import '../../../../core/presentation/widgets/empty_state_widget.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/workout_cubit.dart';
import '../bloc/workout_log_cubit.dart';
import '../../domain/entities/workout_log.dart';
import '../widgets/exercise_status.dart';
import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/notes.dart';
import '../../../library/presentation/library_cubit.dart';
import '../../../library/presentation/edit_exercise_sheet.dart';
import '../../../library/presentation/exercise_picker_sheet.dart';

class WorkoutSessionPage extends StatefulWidget {
  final WorkoutSession session;
  final String planId;
  const WorkoutSessionPage({super.key, required this.session, required this.planId});

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
  late WorkoutSession _session;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
  }

  void _updateSession() {
    setState(() {});
    context.read<WorkoutCubit>().updateSession(widget.planId, _session);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          Navigator.pop(context, _session);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_session.name),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _session),
          ),
        ),
        body: _session.items.isEmpty
            ? const EmptyStateWidget(
                icon: Icons.list_alt,
                title: 'Nessun esercizio',
                message: 'Aggiungi il tuo primo esercizio o superserie a questa seduta.',
              )
            : ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 80),
                itemCount: _session.items.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) return _MuscleSummary(session: _session);
                  final index = i - 1;
                  final item = _session.items[index];
                  return item.map(
                    single: (singleItem) => _buildSingleExerciseCard(singleItem.exercise, index),
                    superset: (supersetItem) => _buildSupersetCard(supersetItem.exercises, index),
                  );
                },
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddExerciseOptions(context),
          icon: const Icon(Icons.add),
          label: const Text('Aggiungi'),
        ),
      ),
    );
  }

  Widget _buildSingleExerciseCard(Exercise exercise, int itemIndex) {
    return AppCard(
      onTap: () async {
        final updatedItem = await context.push(
          '/plan/${widget.planId}/session/${_session.id}/item/$itemIndex', 
          extra: _session.items[itemIndex]
        );
        if (updatedItem != null && updatedItem is WorkoutItem && mounted) {
          _refreshFromCubit();
          final newItems = List<WorkoutItem>.from(_session.items);
          newItems[itemIndex] = updatedItem;
          _session = _session.copyWith(items: newItems);
          _updateSession();
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ItemBadge(index: itemIndex, exercise: exercise),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                _PrimaryMuscle(definitionId: exercise.definitionId),
                if (exercise.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    exercise.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                ExerciseStatusLine(exercise: exercise),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blueAccent),
                  tooltip: 'Modifica',
                  onPressed: () => _editExercise(exercise, itemIndex),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () async {
                    final confirm = await ConfirmDeleteDialog.show(context, message: 'Sei sicuro di voler eliminare?\nLo storico degli allenamenti resta disponibile in Analisi.');
                    if (confirm && context.mounted) {
                      _session = _session.copyWith(
                        items: List.from(_session.items)..removeAt(itemIndex),
                      );
                      _updateSession();
                    }
                  },
                ),
              ],
            ),
          ],
        ),
    );
  }

  Widget _buildSupersetCard(List<Exercise> exercises, int itemIndex) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
          width: 2,
        ),
      ),
      color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
      child: InkWell(
        onTap: () async {
          final updatedItem = await context.push(
            '/plan/${widget.planId}/session/${_session.id}/item/$itemIndex', 
            extra: _session.items[itemIndex]
          );
          if (updatedItem != null && updatedItem is WorkoutItem && mounted) {
            _refreshFromCubit();
            final newItems = List<WorkoutItem>.from(_session.items);
            newItems[itemIndex] = updatedItem;
            _session = _session.copyWith(items: newItems);
            _updateSession();
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.link,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUPERSERIE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                    ),
                    const SizedBox(height: 4),
                    if (exercises.isEmpty)
                      Text(
                        'Nessun esercizio',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    for (final exercise in exercises)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: ExerciseStatusLine(exercise: exercise, showName: true),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () async {
                  final confirm = await ConfirmDeleteDialog.show(context, message: 'Sei sicuro di voler eliminare?\nLo storico degli allenamenti resta disponibile in Analisi.');
                  if (confirm && context.mounted) {
                    _session = _session.copyWith(
                      items: List.from(_session.items)..removeAt(itemIndex),
                    );
                    _updateSession();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddExerciseOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.fitness_center, color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('Esercizio Singolo', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Aggiungi un singolo esercizio'),
                onTap: () {
                  Navigator.pop(ctx);
                  _addExercise();
                },
              ),
              const Divider(indent: 72),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.link, color: Theme.of(context).colorScheme.secondary),
                ),
                title: const Text('Superserie', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Crea un gruppo di esercizi concatenati'),
                onTap: () {
                  Navigator.pop(ctx);
                  final newItems = List<WorkoutItem>.from(_session.items)
                    ..add(const WorkoutItem.superset(exercises: []));
                  _session = _session.copyWith(items: newItems);
                  _updateSession();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Aggiunge un esercizio scelto dalla libreria (o appena creato).
  Future<void> _addExercise() async {
    final picked = await ExercisePickerSheet.show(context);
    if (picked == null || !mounted) return;
    _session = _session.copyWith(items: [
      ..._session.items,
      WorkoutItem.single(exercise: exerciseFromPicked(picked, const Uuid().v4())),
    ]);
    _updateSession();
  }

  Future<void> _editExercise(Exercise exercise, int itemIndex) async {
    final edit = await EditExerciseSheet.show(context, exercise);
    if (edit == null || !mounted) return;
    final (updated, renamed) = await applyExerciseEdit(context, exercise, edit);
    if (!mounted) return;
    if (renamed) _refreshFromCubit();
    final newItems = List<WorkoutItem>.from(_session.items);
    newItems[itemIndex] = WorkoutItem.single(exercise: updated);
    _session = _session.copyWith(items: newItems);
    _updateSession();
  }

  /// Dopo una rinomina (che tocca tutte le schede) si riparte dai dati salvati.
  void _refreshFromCubit() {
    _session = context.read<WorkoutCubit>().sessionById(widget.planId, _session.id) ?? _session;
  }
}


/// Numero dell'esercizio nella seduta, oppure una spunta se già registrato oggi.
class _ItemBadge extends StatelessWidget {
  final int index;
  final Exercise exercise;

  const _ItemBadge({required this.index, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final done = isDoneToday(logs, exercise);
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? primary : primary.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: done
          ? Icon(Icons.check, color: Theme.of(context).colorScheme.onPrimary)
          : Text('${index + 1}', style: TextStyle(color: primary, fontWeight: FontWeight.bold)),
    );
  }
}


/// Sotto il nome dell'esercizio: muscolo principale e prima riga della nota fissa.
class _PrimaryMuscle extends StatelessWidget {
  final String? definitionId;
  const _PrimaryMuscle({required this.definitionId});

  @override
  Widget build(BuildContext context) {
    final def = context.select<LibraryCubit, ExerciseDefinition?>(
        (c) => definitionId == null ? null : c.state.byId[definitionId]);
    final muscle = def?.primaryMuscle;
    final note = def?.note == null ? null : firstLine(def!.note!);
    final style = Theme.of(context).textTheme.bodySmall;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (muscle != null) Text(muscle.label, style: style),
      if (note != null && note.isNotEmpty)
        Row(children: [
          Icon(Icons.push_pin_outlined, size: 14, color: style?.color),
          const SizedBox(width: 4),
          Expanded(child: Text(note, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
    ]);
  }
}

/// In testa alla seduta: i muscoli principali allenati, es. "Petto · Spalle · Tricipiti".
class _MuscleSummary extends StatelessWidget {
  final WorkoutSession session;
  const _MuscleSummary({required this.session});

  @override
  Widget build(BuildContext context) {
    final defs = context.select<LibraryCubit, Map<String, ExerciseDefinition>>((c) => c.state.byId);
    final muscles = <MuscleGroup>{
      for (final item in session.items)
        for (final e in item.map(single: (s) => [s.exercise], superset: (s) => s.exercises))
          if (defs[e.definitionId]?.primaryMuscle case final m?) m,
    };
    if (muscles.isEmpty) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Text(
        muscles.map((m) => m.label).join(' · '),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
