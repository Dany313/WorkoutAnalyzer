import '../../../../core/utils/format.dart';
import '../entities/exercise.dart';
import '../entities/workout_item.dart';
import '../entities/workout_log.dart';
import '../entities/workout_plan.dart';
import 'log_queries.dart';
import 'progression.dart';
import 'workout_stats.dart';
import '../../../training/domain/training.dart';
import '../../../training/domain/training_summary.dart';
import '../../../library/domain/exercise_definition.dart';
import '../../../library/domain/library_logic.dart';
import '../../../library/domain/muscle_stats.dart';

const String aiInstructions = '''
Sei un personal trainer esperto di allenamento con i pesi e programmazione della forza e dell'ipertrofia. Stai analizzando i dati di allenamento di un tuo assistito, che li ha registrati con un'app.

Sotto trovi:
- la scheda (il programma con serie, ripetizioni target e recuperi);
- il diario degli allenamenti realmente svolti, con carichi, ripetizioni, recuperi, RPE (quando indicato) e note;
- un riepilogo per esercizio calcolato dall'app.

Analizza i dati e rispondi in italiano, in modo chiaro e pratico, con queste sezioni:
1. **Cosa sta andando bene**: progressi e punti di forza.
2. **Dove puoi spingere di più**: esercizi in cui il carico o le ripetizioni possono aumentare (es. target raggiunto con RPE basso).
3. **Dove hai esagerato**: segnali di eccesso o affaticamento (RPE 9,5-10 ripetuti, ripetizioni sotto il target, recuperi troppo brevi, cali di prestazione).
4. **Esercizi fermi**: possibili cause e come sbloccarli.
5. **Piano per le prossime 2 settimane**: per ogni esercizio, carico e ripetizioni consigliati per le prossime sedute.

Basati solo sui dati forniti, senza inventarne. Se i dati non bastano per una valutazione affidabile, dillo e fammi le domande che ti servono (es. obiettivo, esperienza, sonno, dolori).''';

String _setsTarget(Exercise planExercise, List<WorkoutLog> logs, DateTime now, Map<String, ExerciseDefinition> defs) {
  final exercise = withLibrarySettings(planExercise, defs);
  final muscle = defs[exercise.definitionId]?.primaryMuscle;
  final name = muscle == null ? exercise.name : '${exercise.name} (${muscle.label.toLowerCase()})';
  final note = defs[exercise.definitionId]?.note;
  final noteText = note == null ? '' : '; nota fissa: ${note.replaceAll('\n', ' / ')}';
  final sets = exercise.sets;
  if (sets.isEmpty) return '$name: nessuna serie impostata$noteText';
  final reps = sets.map((s) => s.repsLabel).toList();
  final allSame = reps.every((r) => r == reps.first);
  final repsText = allSame ? '${sets.length}×${reps.first}' : '${sets.length} serie da ${reps.join('/')} rip';
  final next = suggestNext(exercise, logsForExercise(logs, exercise.name, definitionId: exercise.definitionId), now: now);
  final nextText = next.isNone ? '' : '; prossimo passo suggerito dall\'app: ${next.title}';
  return '$name: $repsText, recupero ${formatRest(sets.first.restTimeSeconds)}$nextText$noteText';
}

String _loggedSet(LoggedSet s) {
  final base = s.weight > 0 ? '${s.reps}×${formatNumber(s.weight)} kg' : '${s.reps} rip';
  return s.rpe == null ? base : '$base (RPE ${formatNumber(s.rpe!)})';
}

/// Testo completo (istruzioni + dati) da incollare in una chat AI.
String buildAiExport({
  required List<WorkoutPlan> plans,
  required List<WorkoutLog> logs,
  required int weeks,
  required DateTime now,
  String? planId,

  /// Libreria esercizi: muscoli e impostazioni di progressione.
  Map<String, ExerciseDefinition> definitions = const {},

  /// Allenamenti (FR-05): durata, sensazione e nota.
  List<Training> trainings = const [],
}) {
  final b = StringBuffer()
    ..writeln('# Analisi allenamenti')
    ..writeln()
    ..writeln('## Istruzioni')
    ..writeln(aiInstructions)
    ..writeln()
    ..writeln('## Dati');

  final from = weekStart(now).subtract(Duration(days: 7 * (weeks - 1)));
  final selectedPlans = planId == null ? plans : plans.where((p) => p.id == planId).toList();
  final planNames = {for (final p in plans) p.id: p.name};

  b
    ..writeln('- Periodo: ultime $weeks settimane (dal ${formatDate(from)} al ${formatDate(now)})')
    ..writeln('- Schede: ${planId == null ? 'tutte' : selectedPlans.map((p) => p.name).join(', ')}')
    ..writeln('- Formato serie: ripetizioni×carico. RPE = sforzo percepito (10 = cedimento, 9 = 1 ripetizione in riserva, 8 = 2, 7 = 3).')
    ..writeln('- Indice di forza: media dei massimali stimati (Epley) di tutte le serie della seduta; sale se aumentano peso o ripetizioni.')
    ..writeln();

  b.writeln('### Scheda (programma)');
  if (selectedPlans.isEmpty) b.writeln('Nessuna scheda.');
  for (final plan in selectedPlans) {
    b.writeln('**${plan.name}**');
    for (final session in plan.sessions) {
      b.writeln('- ${session.name}');
      for (final item in session.items) {
        item.map(
          single: (s) => b.writeln('  - ${_setsTarget(s.exercise, logs, now, definitions)}'),
          superset: (s) => b.writeln(
              '  - Superserie: ${s.exercises.map((e) => _setsTarget(e, logs, now, definitions)).join(' + ')}'),
        );
      }
    }
  }
  b.writeln();

  b.writeln('### Diario allenamenti');
  if (logs.isEmpty) b.writeln('Nessun allenamento registrato nel periodo.');
  // Il nome della scheda serve solo se i dati ne coinvolgono più di una.
  final showPlanName = logs.map((l) => l.planId).toSet().length > 1;
  final byDay = <DateTime, List<WorkoutLog>>{};
  for (final log in [...logs]..sort(compareLogs)) {
    byDay.putIfAbsent(dayOf(log.date), () => []).add(log);
  }
  for (final entry in byDay.entries) {
    b.writeln('**${formatDateWithWeekday(entry.key)}**');
    for (final log in entry.value) {
      final parts = [
        log.sets.map(_loggedSet).join(' · '),
        'recupero ${formatRest(log.restSeconds)}',
        if (showPlanName) 'scheda ${planNames[log.planId] ?? 'eliminata'}',
        if (log.note != null && log.note!.trim().isNotEmpty) 'nota: ${log.note!.trim()}',
      ];
      b.writeln('- ${log.exerciseName}: ${parts.join(' — ')}');
    }
  }
  b.writeln();

  final periodTrainings = [
    for (final t in trainings)
      if (!t.isActive && !t.startedAt.isBefore(from) && (planId == null || t.planId == planId)) t,
  ];
  if (periodTrainings.isNotEmpty) {
    b.writeln('### Allenamenti');
    for (final t in periodTrainings) {
      final parts = [
        formatDateWithWeekday(t.startedAt),
        t.sessionName,
        'durata ${t.autoStarted ? 'circa ' : ''}${formatDuration(t.endedAt!.difference(t.startedAt))}',
        if (t.feeling != null) 'sensazione ${t.feeling}/4 ${feelingEmoji[t.feeling]}',
        if (t.note != null && t.note!.trim().isNotEmpty) 'nota: ${t.note!.trim()}',
      ];
      b.writeln('- ${parts.join(' — ')}');
    }
    b.writeln();
  }

  b.writeln('### Riepilogo per esercizio');
  final summaries = summarizeExercises(logs);
  if (summaries.isEmpty) b.writeln('Nessun dato.');
  for (final s in summaries) {
    final first = performance(s.logs.first), last = performance(s.logs.last);
    final withWeight = usesWeight(s.logs.last);
    final records = personalRecords(s.logs)!;
    final single = s.logs.length == 1;
    final parts = [
      single ? '1 seduta' : '${s.logs.length} sedute',
      (withWeight
              ? (single
                  ? 'indice di forza ${formatNumber(_round(last))} kg'
                  : 'indice di forza ${formatNumber(_round(first))} → ${formatNumber(_round(last))} kg')
              : (single
                  ? 'ripetizioni totali ${last.toInt()} (corpo libero)'
                  : 'ripetizioni totali ${first.toInt()} → ${last.toInt()} (corpo libero)')) +
          (s.progression == null
              ? ''
              : ' (${s.progression! >= 0 ? '+' : ''}${s.progression!.toStringAsFixed(1)}%)'),
      if (withWeight) 'carico massimo ${formatNumber(records.topWeight)} kg',
      if (s.avgRpe != null) 'RPE medio ${s.avgRpe!.toStringAsFixed(1)}',
      if (s.stalled) 'FERMO da 3 sedute',
    ];
    b.writeln('- ${s.name}: ${parts.join(', ')}');
  }

  final muscles = muscleVolume(logs, definitions, weeks: weeks, now: now);
  if (!muscles.isEmpty) {
    b
      ..writeln()
      ..writeln('### Serie a settimana per muscolo')
      ..writeln(muscles.completeWeeks == 0
          ? '(settimana in corso; 1 serie per il muscolo principale, 0,5 per i secondari)'
          : '(media di ${muscles.completeWeeks} settimane complete; 1 serie per il muscolo principale, 0,5 per i secondari)');
    for (final m in muscles.muscles) {
      final value = muscles.completeWeeks == 0 ? m.thisWeek : m.average;
      b.writeln('- ${m.muscle.label}: ${value.round()} (questa settimana ${m.thisWeek.round()})');
    }
    if (muscles.withoutMuscle > 0) b.writeln('- Senza muscolo indicato: ${muscles.withoutMuscle.round()}');
  }

  return b.toString().trimRight();
}

double _round(double v) => (v * 10).roundToDouble() / 10;
