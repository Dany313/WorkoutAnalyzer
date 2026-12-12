import 'package:flutter/material.dart';
import '../../../training/domain/training_summary.dart';
import '../../../training/presentation/training_actions.dart';
import '../../../training/presentation/training_bar.dart';
import '../../../training/presentation/training_cubit.dart';
import '../../../library/presentation/fixed_note.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/workout_item.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_set.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';
import '../../../../core/presentation/widgets/confirm_discard_dialog.dart';
import '../../../../core/presentation/widgets/empty_state_widget.dart';
import '../../../../core/presentation/widgets/number_picker_sheet.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/workout_cubit.dart';
import '../bloc/workout_log_cubit.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_queries.dart';
import '../widgets/exercise_progress.dart';
import '../widgets/log_history_list.dart';
import '../widgets/log_sheet.dart';
import '../widgets/reps_picker_sheet.dart';
import '../widgets/progression_settings.dart';
import '../widgets/today_log_card.dart';
import '../../../library/presentation/edit_exercise_sheet.dart';
import '../../../library/presentation/exercise_picker_sheet.dart';

class WorkoutItemDetailPage extends StatefulWidget {
  final WorkoutItem item;
  final String planId;
  final String sessionId;
  final int itemIndex;

  const WorkoutItemDetailPage({
    super.key,
    required this.item,
    required this.planId,
    required this.sessionId,
    required this.itemIndex,
  });

  @override
  State<WorkoutItemDetailPage> createState() => _WorkoutItemDetailPageState();
}

class _WorkoutItemDetailPageState extends State<WorkoutItemDetailPage> {
  late WorkoutItem _item;
  int _selectedSupersetExercise = 0;

  /// Esercizi con valori modificati nella card Oggi ma non ancora salvati.
  final Set<String> _unsaved = {};

  Future<void> _handleBack() async {
    if (_unsaved.isNotEmpty && !await confirmDiscard(context)) return;
    if (mounted) Navigator.pop(context, _item);
  }

  @override
  void initState() {
    super.initState();
    _item = widget.item;
  }

  void _updateItem(WorkoutItem newItem) {
    setState(() {
      _item = newItem;
    });
    context.read<WorkoutCubit>().updateItem(widget.planId, widget.sessionId, _item, widget.itemIndex);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _handleBack();
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_item.map(
              single: (s) => s.exercise.name,
              superset: (_) => 'Superserie',
            )),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _handleBack,
            ),
            bottom: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.fitness_center), text: 'Allenamento'),
                Tab(icon: Icon(Icons.list_alt), text: 'Scheda'),
              ],
            ),
          ),
          body: WithTrainingBar(
            child: TabBarView(
            children: [
              // Mantiene i valori non salvati della card Oggi quando si cambia scheda.
              _KeepAlive(child: Builder(builder: _buildTrainingTab)),
              _item.map(
                single: (s) => _buildSingleDetail(s.exercise),
                superset: (s) => _buildSupersetDetail(s.exercises),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }

  /// Scheda "Allenamento": card Oggi, andamento e storico.
  Widget _buildTrainingTab(BuildContext tabContext) {
    final allLogs = tabContext.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final exercises = _item.map(single: (s) => [s.exercise], superset: (s) => s.exercises);
    const padding = EdgeInsets.fromLTRB(16, 16, 16, 32);

    if (exercises.isEmpty) {
      return ListView(
        padding: padding,
        children: const [
          EmptyStateWidget(
            icon: Icons.link,
            title: 'Superserie vuota',
            message: 'Aggiungi gli esercizi nella scheda "Scheda", poi torna qui per registrarli.',
          ),
        ],
      );
    }

    final selected = _selectedSupersetExercise.clamp(0, exercises.length - 1);
    final chartExercise = exercises[selected];
    final history = logsForExercise(allLogs, chartExercise.name, definitionId: chartExercise.definitionId);
    final isSuperset = exercises.length > 1;
    ExerciseNotes notesOf(Exercise e) => ExerciseNotes(
          key: ValueKey('notes-${e.id}'),
          definitionId: e.definitionId,
          description: e.description,
          compact: isSuperset,
          onDirtyChanged: (dirty) =>
              setState(() => dirty ? _unsaved.add('note-${e.id}') : _unsaved.remove('note-${e.id}')),
        );

    return ListView(
      padding: padding,
      children: [
        if (!isSuperset) Padding(padding: const EdgeInsets.only(bottom: 12), child: notesOf(exercises.first)),
        for (final exercise in exercises)
          TodayLogCard(
            key: ValueKey('today-${exercise.id}'),
            exercise: exercise,
            planId: widget.planId,
            sessionId: widget.sessionId,
            showName: isSuperset,
            notes: isSuperset ? notesOf(exercise) : null,
            onDirtyChanged: (dirty) => setState(() => dirty ? _unsaved.add(exercise.id) : _unsaved.remove(exercise.id)),
          ),
        _TrainingNext(planId: widget.planId, sessionId: widget.sessionId, itemIndex: widget.itemIndex),
        if (exercises.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < exercises.length; i++)
                  ChoiceChip(
                    label: Text(exercises[i].name),
                    selected: i == selected,
                    onSelected: (_) => setState(() => _selectedSupersetExercise = i),
                  ),
              ],
            ),
          ),
        ExerciseProgress(key: ValueKey('chart-${chartExercise.id}'), logs: history),
        LogHistoryList(
          logs: history,
          onAdd: () => showLogSheet(
            context,
            exercise: chartExercise,
            planId: widget.planId,
            sessionId: widget.sessionId,
          ),
        ),
      ],
    );
  }

  void _addNewSet(Exercise exercise, {int? supersetExerciseIndex}) {
    final newSets = List<ExerciseSet>.from(exercise.sets);

    ExerciseSet newSet;
    if (newSets.isNotEmpty) {
      newSet = newSets.last;
    } else {
      newSet = const ExerciseSet(reps: 10, weight: 0.0, restTimeSeconds: 90);
    }

    newSets.add(newSet);
    final newExercise = exercise.copyWith(sets: newSets);

    if (supersetExerciseIndex == null) {
      _updateItem(WorkoutItem.single(exercise: newExercise));
    } else {
      if (_item is SupersetWorkoutItem) {
        final newExercises = List<Exercise>.from((_item as SupersetWorkoutItem).exercises);
        newExercises[supersetExerciseIndex] = newExercise;
        _updateItem(WorkoutItem.superset(exercises: newExercises));
      }
    }
  }

  void _duplicateSet(Exercise exercise, int setIndex, {int? supersetExerciseIndex}) {
    final newSets = List<ExerciseSet>.from(exercise.sets);
    final setToDuplicate = newSets[setIndex];
    newSets.insert(setIndex + 1, setToDuplicate);

    final newExercise = exercise.copyWith(sets: newSets);

    if (supersetExerciseIndex == null) {
      _updateItem(WorkoutItem.single(exercise: newExercise));
    } else {
      if (_item is SupersetWorkoutItem) {
        final newExercises = List<Exercise>.from((_item as SupersetWorkoutItem).exercises);
        newExercises[supersetExerciseIndex] = newExercise;
        _updateItem(WorkoutItem.superset(exercises: newExercises));
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Serie duplicata!'), duration: Duration(seconds: 1)),
    );
  }

  /// Sostituisce l'esercizio nella voce (singola o superserie) e salva.
  void _replaceExercise(Exercise newExercise, int? supersetExerciseIndex) {
    if (supersetExerciseIndex == null) {
      _updateItem(WorkoutItem.single(exercise: newExercise));
    } else if (_item is SupersetWorkoutItem) {
      final newExercises = List<Exercise>.from((_item as SupersetWorkoutItem).exercises);
      newExercises[supersetExerciseIndex] = newExercise;
      _updateItem(WorkoutItem.superset(exercises: newExercises));
    }
  }

  /// Ripetizioni: fisse o intervallo, per una serie o per tutte.
  Future<void> _editReps(Exercise exercise, int setIndex, {int? supersetExerciseIndex}) async {
    final choice = await RepsPickerSheet.show(
      context,
      set: exercise.sets[setIndex],
      setNumber: setIndex + 1,
      setCount: exercise.sets.length,
    );
    if (choice == null || !mounted) return;
    final newSets = [
      for (var i = 0; i < exercise.sets.length; i++)
        if (choice.applyToAll || i == setIndex) choice.applyTo(exercise.sets[i]) else exercise.sets[i],
    ];
    _replaceExercise(exercise.copyWith(sets: newSets), supersetExerciseIndex);
  }

  void _editSetStat(
    Exercise exercise,
    int setIndex,
    ExerciseSet set, {
    int? supersetExerciseIndex,
    required String statType,
  }) {
    if (statType == 'reps') {
      _editReps(exercise, setIndex, supersetExerciseIndex: supersetExerciseIndex);
      return;
    }
    double initialValue = 0;
    double minValue = 0;
    double maxValue = 500;
    List<double> availableSteps = [];
    double initialStep = 1;
    String title = '';
    String unit = '';

    if (statType == 'reps') {
      initialValue = set.reps.toDouble();
      maxValue = 100;
      availableSteps = [1.0, 5.0];
      initialStep = 1.0;
      title = 'Modifica Ripetizioni';
      unit = 'rip';
    } else if (statType == 'rest') {
      initialValue = set.restTimeSeconds.toDouble();
      maxValue = 600; // 10 min
      availableSteps = [5.0, 10.0, 15.0, 30.0, 60.0];
      initialStep = 15.0;
      title = 'Modifica Recupero';
      unit = 'sec';
    }

    NumberPickerSheet.show(
      context,
      initialValue: initialValue,
      minValue: minValue,
      maxValue: maxValue,
      availableSteps: availableSteps,
      initialStep: initialStep,
      title: title,
      unit: unit,
      onSaved: (val) {
        final newSets = List<ExerciseSet>.from(exercise.sets);

        if (statType == 'reps') {
          newSets[setIndex] = set.copyWith(reps: val.toInt());
        } else if (statType == 'rest') {
          newSets[setIndex] = set.copyWith(restTimeSeconds: val.toInt());
        }

        final newExercise = exercise.copyWith(sets: newSets);

        if (supersetExerciseIndex == null) {
          _updateItem(WorkoutItem.single(exercise: newExercise));
        } else {
          if (_item is SupersetWorkoutItem) {
            final newExercises = List<Exercise>.from((_item as SupersetWorkoutItem).exercises);
            newExercises[supersetExerciseIndex] = newExercise;
            _updateItem(WorkoutItem.superset(exercises: newExercises));
          }
        }
      },
    );
  }

  Widget _buildSingleDetail(Exercise exercise) {
    return ListView(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
      children: [
        if (exercise.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 24.0),
            child: Text(
              exercise.description,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Serie',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Ripetizioni e recupero target',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _addNewSet(exercise),
              icon: const Icon(Icons.add),
              label: const Text('Aggiungi'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (exercise.sets.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32.0),
            child: Center(
              child: Text(
                'Nessuna serie aggiunta.\nClicca "Aggiungi" per iniziare.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500),
              ),
            ),
          ),
        ...exercise.sets.asMap().entries.map((entry) {
          final setIndex = entry.key;
          final set = entry.value;
          return AppCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: () {},
              onLongPress: () => _duplicateSet(exercise, setIndex),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${setIndex + 1}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildSetStat(set.repsLabel, 'Rip',
                              onTap: () => _editSetStat(exercise, setIndex, set, statType: 'reps')),
                          _buildSetStat('${set.restTimeSeconds}s', 'Rec',
                              onTap: () => _editSetStat(exercise, setIndex, set, statType: 'rest')),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () async {
                        final confirm = await ConfirmDeleteDialog.show(context);
                        if (confirm && context.mounted) {
                          final newSets = List<ExerciseSet>.from(exercise.sets)..removeAt(setIndex);
                          _updateItem(WorkoutItem.single(exercise: exercise.copyWith(sets: newSets)));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        LinkedProgressionSettings(exercise: exercise, onPlanChanged: (e) => _replaceExercise(e, null)),
      ],
    );
  }

  Widget _buildSetStat(String value, String label, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildSupersetDetail(List<Exercise> exercises) {
    return ListView(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
      children: [
        ...exercises.asMap().entries.map((entry) {
          final exIndex = entry.key;
          final exercise = entry.value;
          return AppCard(
            color: Theme.of(context).colorScheme.surface,
            margin: const EdgeInsets.only(bottom: 24.0),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    border: Border(
                      bottom: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          exercise.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blueAccent),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Modifica',
                            onPressed: () => _editSupersetExercise(exercise, exIndex),
                          ),
                          const SizedBox(width: 16),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final confirm = await ConfirmDeleteDialog.show(context,
                                  message:
                                      'Sei sicuro di voler eliminare?\nLo storico degli allenamenti resta disponibile in Analisi.');
                              if (confirm && context.mounted) {
                                final newExercises = List<Exercise>.from(exercises)..removeAt(exIndex);
                                _updateItem(WorkoutItem.superset(exercises: newExercises));
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (exercise.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: Text(
                            exercise.description,
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ),
                      ...exercise.sets.asMap().entries.map((setEntry) {
                        final setIndex = setEntry.key;
                        final set = setEntry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: InkWell(
                            onTap: () {},
                            onLongPress: () => _duplicateSet(exercise, setIndex, supersetExerciseIndex: exIndex),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 30,
                                    child: Text(
                                      'S${setIndex + 1}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                                      children: [
                                        _buildSetStat(set.repsLabel, 'Rip',
                                            onTap: () => _editSetStat(exercise, setIndex, set,
                                                supersetExerciseIndex: exIndex, statType: 'reps')),
                                        _buildSetStat('${set.restTimeSeconds}s', 'Rec',
                                            onTap: () => _editSetStat(exercise, setIndex, set,
                                                supersetExerciseIndex: exIndex, statType: 'rest')),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () async {
                                      final confirm = await ConfirmDeleteDialog.show(context);
                                      if (confirm && context.mounted) {
                                        final newSets = List<ExerciseSet>.from(exercise.sets)..removeAt(setIndex);
                                        final newExercise = exercise.copyWith(sets: newSets);
                                        final newExercises = List<Exercise>.from(exercises);
                                        newExercises[exIndex] = newExercise;
                                        _updateItem(WorkoutItem.superset(exercises: newExercises));
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      LinkedProgressionSettings(exercise: exercise, onPlanChanged: (e) => _replaceExercise(e, exIndex)),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _addNewSet(exercise, supersetExerciseIndex: exIndex),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Aggiungi Serie'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.primary,
                            side: BorderSide(color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        ElevatedButton.icon(
          onPressed: _addSupersetExercise,
          icon: const Icon(Icons.add),
          label: const Text('Nuovo esercizio in superserie'),
        ),
      ],
    );
  }

  Future<void> _addSupersetExercise() async {
    final picked = await ExercisePickerSheet.show(context, title: 'Nuovo esercizio in superserie');
    if (picked == null || !mounted || _item is! SupersetWorkoutItem) return;
    _updateItem(WorkoutItem.superset(exercises: [
      ...(_item as SupersetWorkoutItem).exercises,
      exerciseFromPicked(picked, const Uuid().v4()),
    ]));
  }

  Future<void> _editSupersetExercise(Exercise exercise, int index) async {
    final edit = await EditExerciseSheet.show(context, exercise);
    if (edit == null || !mounted) return;
    final (updated, renamed) = await applyExerciseEdit(context, exercise, edit);
    if (!mounted) return;
    if (renamed) {
      final fresh = context.read<WorkoutCubit>().sessionById(widget.planId, widget.sessionId)?.items;
      if (fresh != null && widget.itemIndex < fresh.length) _item = fresh[widget.itemIndex];
    }
    if (_item is! SupersetWorkoutItem) return;
    final exercises = List<Exercise>.from((_item as SupersetWorkoutItem).exercises);
    if (index >= exercises.length) return;
    exercises[index] = updated;
    _updateItem(WorkoutItem.superset(exercises: exercises));
  }
}


class _KeepAlive extends StatefulWidget {
  final Widget child;

  const _KeepAlive({required this.child});

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}


/// Durante l'allenamento, a esercizio fatto: "Prossimo: … →" oppure
/// "Termina allenamento" se era l'ultimo (FR-05 §5.3). Il prossimo
/// sostituisce questa pagina, così "indietro" torna sempre alla seduta.
class _TrainingNext extends StatelessWidget {
  final String planId;
  final String sessionId;
  final int itemIndex;

  const _TrainingNext({required this.planId, required this.sessionId, required this.itemIndex});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TrainingCubit?>()?.state.active;
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    if (t == null || t.sessionId != sessionId) return const SizedBox.shrink();
    final session = context.read<WorkoutCubit>().sessionById(planId, sessionId);
    if (session == null || itemIndex >= session.items.length) return const SizedBox.shrink();
    final now = DateTime.now();
    if (!isItemDone(session.items[itemIndex], logs, now)) return const SizedBox.shrink();
    final next = nextItemIndex(session, logs, now, after: itemIndex);
    final style = FilledButton.styleFrom(minimumSize: const Size(44, 52));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: next == null
          ? FilledButton.icon(
              key: const Key('training-next'),
              style: style,
              onPressed: () => finishTraining(context, t, replace: true),
              icon: const Icon(Icons.flag),
              label: const Text('Termina allenamento'),
            )
          : FilledButton(
              key: const Key('training-next'),
              style: style,
              onPressed: () => openSessionItem(context, planId, session, next, replace: true),
              child: Text(
                'Prossimo: ${session.items[next].map(single: (s) => s.exercise.name, superset: (s) => 'superserie')} →',
                overflow: TextOverflow.ellipsis,
              ),
            ),
    );
  }
}
