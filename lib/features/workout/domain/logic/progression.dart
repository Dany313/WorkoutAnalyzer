import '../../../../core/utils/format.dart';
import '../entities/exercise.dart';
import '../entities/exercise_set.dart';
import '../entities/workout_log.dart';
import 'log_prefill.dart';
import 'workout_stats.dart';

/// Tipo di suggerimento (regole R1…R7 della FR-03).
enum ProgressionKind { increaseWeight, consolidate, addReps, hold, deloadHint, makeHarder, none }

/// Prossimo passo suggerito per un esercizio, già pronto per la card "Oggi".
class ProgressionSuggestion {
  final ProgressionKind kind;

  /// Valori da precompilare.
  final List<LoggedSet> sets;
  final String title;
  final String reason;
  final WorkoutLog? basedOn;

  const ProgressionSuggestion({
    required this.kind,
    required this.sets,
    required this.title,
    required this.reason,
    this.basedOn,
  });

  static const none = ProgressionSuggestion(kind: ProgressionKind.none, sets: [], title: '', reason: '');

  bool get isNone => kind == ProgressionKind.none;

  /// Peso massimo proposto (0 se a corpo libero).
  double get topWeight => sets.fold(0.0, (m, s) => s.weight > m ? s.weight : m);
}

/// Oltre questo intervallo l'ultima seduta è "troppo vecchia" per salire di peso.
const staleAfterDays = 28;

/// RPE medio oltre il quale si consolida invece di aumentare.
const hardRpe = 9.0;

/// Arrotonda al multiplo di 0,5 kg più vicino, senza mai scendere
/// sotto (o restare uguale a) [previous] quando si aumenta.
double roundIncrease(double previous, double increment) {
  var w = ((previous + increment) * 2).round() / 2;
  if (w <= previous) w = (previous * 2).floor() / 2 + 0.5;
  return w;
}

ExerciseSet _targetFor(List<ExerciseSet> plan, int i) => i < plan.length ? plan[i] : plan.last;

bool _allAtTop(WorkoutLog log, List<ExerciseSet> plan) {
  for (var i = 0; i < log.sets.length; i++) {
    if (log.sets[i].reps < _targetFor(plan, i).topReps) return false;
  }
  return log.sets.isNotEmpty;
}

bool _anyBelowMin(WorkoutLog log, List<ExerciseSet> plan) {
  for (var i = 0; i < log.sets.length; i++) {
    if (log.sets[i].reps < _targetFor(plan, i).reps) return true;
  }
  return false;
}

/// "12/11/10 @ 60 kg" o "3×12 @ 60 kg".
String _describe(WorkoutLog log) {
  final sets = log.sets;
  final first = sets.first;
  final sameWeight = sets.every((s) => s.weight == first.weight);
  final sameReps = sets.every((s) => s.reps == first.reps);
  final kg = first.weight > 0 ? ' @ ${formatNumber(first.weight)} kg' : '';
  if (sameWeight && sameReps) return '${sets.length}×${first.reps}$kg';
  if (sameWeight) return '${sets.map((s) => s.reps).join('/')}$kg';
  return sets.map((s) => s.weight > 0 ? '${s.reps}×${formatNumber(s.weight)}' : '${s.reps}').join(' · ');
}

String _rpeText(double? rpe) => rpe == null ? '' : ' a RPE ${formatNumber((rpe * 2).roundToDouble() / 2)}';

/// Calcola il prossimo passo dall'ultima seduta dell'esercizio.
/// [history] è lo storico dell'esercizio dal più vecchio al più recente.
ProgressionSuggestion suggestNext(Exercise exercise, List<WorkoutLog> history, {required DateTime now}) {
  final plan = exercise.sets;
  if (!exercise.progressionEnabled || plan.isEmpty || history.isEmpty) return ProgressionSuggestion.none;
  final last = history.last;
  if (last.sets.isEmpty) return ProgressionSuggestion.none;

  final classic = prefillDraft(exercise, last).sets;
  final when = '(${last.date.day}/${last.date.month})';
  final rpe = averageRpe(last);
  final weighted = usesWeight(last);
  final allTop = _allAtTop(last, plan);
  final anyBelow = _anyBelowMin(last, plan);
  final hasRange = plan.any((s) => s.isRange);
  final old = DateTime(now.year, now.month, now.day).difference(last.date).inDays > staleAfterDays;

  // Stessi pesi dell'ultima volta, ripetizioni al minimo dell'intervallo (o al target).
  List<LoggedSet> atMinimum() => [
        for (var i = 0; i < classic.length; i++) classic[i].copyWith(reps: _targetFor(plan, i).reps),
      ];

  ProgressionSuggestion make(ProgressionKind kind, List<LoggedSet> sets, String title, String reason) =>
      ProgressionSuggestion(kind: kind, sets: sets, title: title, reason: reason, basedOn: last);

  if (allTop && !weighted) {
    return make(ProgressionKind.makeHarder, classic, 'Massimo raggiunto',
        'Hai raggiunto il massimo: aggiungi zavorra o passa a una variante più difficile.');
  }

  if (allTop) {
    final topNow = topWeight(last);
    if (old) {
      return make(ProgressionKind.hold, classic, 'Riparti da ${formatNumber(topNow)} kg',
          'È passato un po\': riparti dal peso dell\'ultima volta.');
    }
    if (exercise.weightIncrement <= 0) {
      return make(ProgressionKind.consolidate, classic, 'Ripeti ${formatNumber(topNow)} kg',
          'Hai completato tutto: ripeti o aumenta a mano.');
    }
    if (rpe != null && rpe > hardRpe) {
      return make(ProgressionKind.consolidate, classic, 'Ripeti ${formatNumber(topNow)} kg per consolidare',
          'Ottimo, ma era molto dura${_rpeText(rpe)}: ripeti per consolidare.');
    }
    final sets = [
      for (var i = 0; i < classic.length; i++)
        LoggedSet(
          reps: _targetFor(plan, i).reps,
          weight: classic[i].weight > 0 ? roundIncrease(classic[i].weight, exercise.weightIncrement) : 0,
        ),
    ];
    final newTop = sets.fold(0.0, (m, s) => s.weight > m ? s.weight : m);
    return make(
      ProgressionKind.increaseWeight,
      sets,
      'Prova ${formatNumber(newTop)} kg (+${formatNumber(newTop - topNow)})',
      'L\'ultima volta $when hai chiuso ${_describe(last)}${_rpeText(rpe)}.',
    );
  }

  if (!anyBelow && hasRange) {
    return make(ProgressionKind.addReps, classic, 'Punta a una ripetizione in più',
        'L\'ultima volta $when: ${_describe(last)}. Obiettivo: almeno una ripetizione in più.');
  }

  if (!anyBelow) return ProgressionSuggestion.none;

  // Sotto il minimo: si resta sul peso. Se succede di nuovo allo stesso peso, o
  // l'esercizio è fermo da qualche seduta, si suggerisce di valutare uno scarico.
  final previous = history.length >= 2 ? history[history.length - 2] : null;
  final againAtSameWeight =
      previous != null && topWeight(previous) == topWeight(last) && _anyBelowMin(previous, plan);
  if (againAtSameWeight || isStalled(history)) {
    return make(ProgressionKind.deloadHint, atMinimum(), 'Fermo da qualche seduta',
        'Fermo da qualche seduta: puoi provare a scendere del 10% e risalire.');
  }
  return make(ProgressionKind.hold, atMinimum(), 'Stesso peso, completa tutte le serie',
      'L\'ultima volta $when: ${_describe(last)}. Punta a completare tutte le serie.');
}
