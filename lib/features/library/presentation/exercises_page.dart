import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_card.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_state.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';
import 'exercise_detail_page.dart';
import 'exercise_picker_sheet.dart';
import 'library_cubit.dart';

/// Filtro della pagina Esercizi: tutti, un muscolo o "senza muscolo".
sealed class ExerciseFilter {
  const ExerciseFilter();
}

class AllExercises extends ExerciseFilter {
  const AllExercises();
}

class ByMuscle extends ExerciseFilter {
  final MuscleGroup muscle;
  const ByMuscle(this.muscle);
}

class WithoutMuscle extends ExerciseFilter {
  const WithoutMuscle();
}

/// Pagina "Esercizi" (FR-04 §6.2): per consultare e sistemare la libreria.
class ExercisesPage extends StatefulWidget {
  final ExerciseFilter initialFilter;
  const ExercisesPage({super.key, this.initialFilter = const AllExercises()});

  @override
  State<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends State<ExercisesPage> {
  late ExerciseFilter _filter = widget.initialFilter;
  final _query = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(ExerciseDefinition d) => switch (_filter) {
        AllExercises() => true,
        ByMuscle(:final muscle) => d.primaryMuscle == muscle || d.secondaryMuscles.contains(muscle),
        WithoutMuscle() => d.primaryMuscle == null,
      };

  Future<void> _create([String name = '']) async {
    final picked = await ExercisePickerSheet.show(context, startCreating: name);
    if (picked == null || !mounted) return;
    openExerciseDetail(context, picked.definition.id);
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryCubit>().state;
    final logs = context.select<WorkoutLogCubit, List<WorkoutLog>>((c) => c.state.logs);
    final plans = context.select<WorkoutCubit, List<WorkoutPlan>>(
        (c) => c.state.maybeWhen(loaded: (p) => p, orElse: () => const <WorkoutPlan>[]));

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                key: const Key('library-search'),
                controller: _query,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Cerca un esercizio…',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (_) => setState(() {}),
              )
            : const Text('Esercizi'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Chiudi ricerca' : 'Cerca',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _query.clear();
            }),
          ),
        ],
      ),
      body: _body(context, library, logs, plans),
    );
  }

  Widget _body(BuildContext context, LibraryState library, List<WorkoutLog> logs, List<WorkoutPlan> plans) {
    if (!library.loaded) return const _Skeleton();
    if (library.error != null && library.definitions.isEmpty) {
      return _ErrorState(onRetry: () => context.read<LibraryCubit>().load());
    }

    final usage = usageByDefinition(logs);
    final text = _query.text.trim();
    final base = text.isEmpty ? sortByUsage(library.definitions, usage) : searchDefinitions(library.definitions, text);
    final items = base.where(_matches).toList();
    final duplicates = text.isEmpty
        ? findDuplicates(library.definitions,
            inUse: definitionsInUse(plans, logs), dismissed: library.dismissedPairs)
        : const <(ExerciseDefinition, ExerciseDefinition)>[];

    return ListView(
      padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
      children: [
        _FilterBar(
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
        ),
        if (duplicates.isNotEmpty) _DuplicateCard(pair: duplicates.first, usage: usage),
        if (items.isEmpty)
          _NoResults(
            query: text,
            onCreate: text.isEmpty ? null : () => _create(text),
          )
        else
          for (final d in items) _ExerciseTile(definition: d, usage: usage[d.id] ?? DefinitionUsage.none),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.add),
            label: const Text('Nuovo esercizio'),
            onPressed: () => _create(text),
          ),
        ),
      ],
    );
  }
}

/// Apre il dettaglio di un esercizio della libreria.
void openExerciseDetail(BuildContext context, String id) => context.push('/exercises/$id');

String usageLabel(DefinitionUsage usage) {
  final last = usage.lastDate;
  if (last == null) return 'mai fatto';
  final sessions = usage.sessions == 1 ? '1 seduta' : '${usage.sessions} sedute';
  return '$sessions · ultima ${last.day}/${last.month}';
}

class _ExerciseTile extends StatelessWidget {
  final ExerciseDefinition definition;
  final DefinitionUsage usage;
  const _ExerciseTile({required this.definition, required this.usage});

  @override
  Widget build(BuildContext context) {
    final details = [if (definition.subtitle.isNotEmpty) definition.subtitle, usageLabel(usage)].join(' · ');
    return ListTile(
      minTileHeight: 56,
      title: Text(definition.name),
      subtitle: Text(details),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openExerciseDetail(context, definition.id),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final ExerciseFilter selected;
  final ValueChanged<ExerciseFilter> onSelected;
  const _FilterBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, ExerciseFilter filter, bool isSelected) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            showCheckmark: false,
            label: Text(label),
            selected: isSelected,
            onSelected: (_) => onSelected(filter),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(children: [
        chip('Tutti', const AllExercises(), selected is AllExercises),
        for (final m in MuscleGroup.values)
          chip(m.label, ByMuscle(m), selected is ByMuscle && (selected as ByMuscle).muscle == m),
        chip('Senza muscolo', const WithoutMuscle(), selected is WithoutMuscle),
      ]),
    );
  }
}

/// "Forse sono lo stesso esercizio" (FR-04 §6.4), una coppia alla volta.
class _DuplicateCard extends StatelessWidget {
  final (ExerciseDefinition, ExerciseDefinition) pair;
  final Map<String, DefinitionUsage> usage;
  const _DuplicateCard({required this.pair, required this.usage});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (a, b) = pair;
    final (from, into) = mergeDirection(a, b, usage);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      color: theme.colorScheme.primary.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.merge_type, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Forse sono lo stesso esercizio',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 6),
          Text('${a.name} / ${b.name}', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => context.read<LibraryCubit>().dismissDuplicate(a.id, b.id),
                child: const Text('No, sono diversi'),
              ),
              FilledButton(
                onPressed: () => confirmAndMerge(context, from, into),
                child: const Text('Unisci'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  final VoidCallback? onCreate;
  const _NoResults({required this.query, this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
      child: Column(children: [
        Icon(Icons.search_off, size: 48, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
        const SizedBox(height: 12),
        Text('Nessun esercizio trovato.', style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        if (onCreate != null) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: onCreate, child: Text('Crea «$query»')),
        ],
      ]),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08);
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        );
    return ListView(
      key: const Key('library-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 8; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              bar(180 + (i % 3) * 40, 16),
              const SizedBox(height: 8),
              bar(140, 12),
            ]),
          ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            const Text('Non è stato possibile leggere gli esercizi.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Riprova')),
          ]),
        ),
      );
}
