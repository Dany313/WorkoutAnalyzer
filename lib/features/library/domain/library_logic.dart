import 'package:uuid/uuid.dart';

import '../../workout/domain/entities/exercise.dart';
import '../../workout/domain/entities/workout_item.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import 'exercise_definition.dart';

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', //
  'ï': 'i', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n',
};

/// Testo per la ricerca: minuscolo, senza accenti, spazi compressi.
String searchKey(String text) {
  final lower = text.trim().toLowerCase();
  final buffer = StringBuffer();
  for (final ch in lower.split('')) {
    buffer.write(_accents[ch] ?? ch);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

/// Chiave usata per collegare un nome a una definizione: è la stessa
/// regola con cui lo storico veniva già unito (maiuscole e spazi).
String linkKey(String name) => WorkoutLog.exerciseKeyFor(name);

/// Ricerca istantanea su nome e alias, senza distinzione di maiuscole e accenti.
/// Prima i nomi che iniziano con il testo, poi quelli che lo contengono.
List<ExerciseDefinition> searchDefinitions(List<ExerciseDefinition> all, String query) {
  final q = searchKey(query);
  if (q.isEmpty) return [];
  final tokens = q.split(' ');
  int? score(ExerciseDefinition d) {
    final name = searchKey(d.name);
    if (name.startsWith(q)) return 0;
    if (tokens.every(name.contains)) return 1;
    for (final alias in d.aliases.map(searchKey)) {
      if (alias.startsWith(q)) return 2;
      if (tokens.every(alias.contains)) return 3;
    }
    return null;
  }

  final scored = [
    for (final d in all)
      if (score(d) case final s?) (d, s),
  ]..sort((a, b) {
      final byScore = a.$2.compareTo(b.$2);
      return byScore != 0 ? byScore : a.$1.name.compareTo(b.$1.name);
    });
  return [for (final (d, _) in scored) d];
}

/// Uso di un esercizio: quante sedute registrate e l'ultima.
class DefinitionUsage {
  final int sessions;
  final DateTime? lastDate;
  const DefinitionUsage(this.sessions, this.lastDate);
  static const none = DefinitionUsage(0, null);
}

Map<String, DefinitionUsage> usageByDefinition(Iterable<WorkoutLog> logs) {
  final counts = <String, int>{};
  final last = <String, DateTime>{};
  for (final l in logs) {
    final id = l.definitionId;
    if (id == null) continue;
    counts[id] = (counts[id] ?? 0) + 1;
    if (last[id] == null || l.date.isAfter(last[id]!)) last[id] = l.date;
  }
  return {for (final id in counts.keys) id: DefinitionUsage(counts[id]!, last[id])};
}

/// Prima gli esercizi usati (dal più recente), poi gli altri in ordine alfabetico.
List<ExerciseDefinition> sortByUsage(List<ExerciseDefinition> defs, Map<String, DefinitionUsage> usage) {
  int compare(ExerciseDefinition a, ExerciseDefinition b) {
    final la = usage[a.id]?.lastDate, lb = usage[b.id]?.lastDate;
    if (la != null && lb != null) return lb.compareTo(la);
    if (la != null) return -1;
    if (lb != null) return 1;
    return searchKey(a.name).compareTo(searchKey(b.name));
  }

  return [...defs]..sort(compare);
}

/// Esercizi usati di recente (massimo [limit]).
List<ExerciseDefinition> recentDefinitions(List<ExerciseDefinition> defs, Iterable<WorkoutLog> logs, {int limit = 8}) {
  final usage = usageByDefinition(logs);
  return sortByUsage(defs.where((d) => usage.containsKey(d.id)).toList(), usage).take(limit).toList();
}

/// Tutti gli esercizi di tutte le schede.
Iterable<Exercise> allExercises(Iterable<WorkoutPlan> plans) => plans
    .expand((p) => p.sessions)
    .expand((s) => s.items)
    .expand((i) => i.map(single: (x) => [x.exercise], superset: (x) => x.exercises));

/// Dove è usata una definizione: (scheda, seduta).
List<(WorkoutPlan, String sessionId, String sessionName)> usedIn(Iterable<WorkoutPlan> plans, String definitionId) => [
      for (final p in plans)
        for (final s in p.sessions)
          if (s.items
              .expand((i) => i.map(single: (x) => [x.exercise], superset: (x) => x.exercises))
              .any((e) => e.definitionId == definitionId))
            (p, s.id, s.name),
    ];

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Nomi così simili da essere probabilmente lo stesso esercizio.
bool looksLikeDuplicate(String a, String b) {
  final x = searchKey(a), y = searchKey(b);
  if (x == y) return true;
  final shorter = x.length <= y.length ? x : y, longer = x.length <= y.length ? y : x;
  if (shorter.length >= 4 && longer.contains(shorter)) return true;
  return shorter.length >= 5 && _levenshtein(x, y) <= 3;
}

String pairKey(String a, String b) => a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

/// Coppie di possibili doppioni tra gli esercizi dell'utente (usati in una
/// scheda o con storico), escludendo quelle già segnate come diverse.
List<(ExerciseDefinition, ExerciseDefinition)> findDuplicates(
  List<ExerciseDefinition> defs, {
  required Set<String> inUse,
  Set<String> dismissed = const {},
}) {
  final mine = defs.where((d) => inUse.contains(d.id)).toList();
  final pairs = <(ExerciseDefinition, ExerciseDefinition)>[];
  for (var i = 0; i < mine.length; i++) {
    for (var j = i + 1; j < mine.length; j++) {
      final a = mine[i], b = mine[j];
      if (!a.isCustom && !b.isCustom) continue;
      if (dismissed.contains(pairKey(a.id, b.id))) continue;
      if (looksLikeDuplicate(a.name, b.name)) pairs.add((a, b));
    }
  }
  return pairs;
}

/// Cosa serve per collegare schede e storico alla libreria.
class LinkResult {
  /// Definizioni nuove (esercizi personali) o aggiornate (catalogo adottato con il nome dell'utente).
  final List<ExerciseDefinition> definitions;
  final List<WorkoutPlan> changedPlans;

  /// id registrazione → id definizione
  final Map<String, String> logLinks;

  const LinkResult(this.definitions, this.changedPlans, this.logLinks);

  bool get isEmpty => definitions.isEmpty && changedPlans.isEmpty && logLinks.isEmpty;
}

Iterable<Exercise> _exercisesOf(WorkoutItem item) => item.map(single: (x) => [x.exercise], superset: (x) => x.exercises);

/// Collega ogni esercizio delle schede e ogni registrazione a una definizione.
///
/// - Stesso nome (maiuscole e spazi a parte) → stessa definizione, come già
///   succedeva per lo storico.
/// - Nome uguale a un alias del catalogo (es. "Panca piana") → quella voce del
///   catalogo, che prende il nome scritto dall'utente: in app non cambia nulla
///   di visibile, ma l'esercizio ottiene muscoli e attrezzo. Una voce viene
///   presa da un solo nome, così storici prima separati restano separati.
/// - Altrimenti si crea un esercizio personale con quel nome.
///
/// Non tocca ciò che è già collegato a una definizione esistente.
LinkResult planLinks({
  required List<ExerciseDefinition> definitions,
  required List<WorkoutPlan> plans,
  required List<WorkoutLog> logs,
  String Function()? newId,

  /// Muscolo indicato nel JSON importato (`"muscle": "petto"`), per nome.
  Map<String, MuscleGroup> muscleHints = const {},
}) {
  final makeId = newId ?? () => 'custom.${const Uuid().v4()}';
  final byId = {for (final d in definitions) d.id: d};
  final byKey = <String, ExerciseDefinition>{};
  final byAlias = <String, ExerciseDefinition>{};
  // Prima gli esercizi visibili: a parità di nome vincono su quelli archiviati.
  for (final d in [...visibleDefinitions(definitions), ...definitions.where((d) => d.archived)]) {
    byKey.putIfAbsent(linkKey(d.name), () => d);
  }
  for (final d in visibleDefinitions(definitions)) {
    for (final a in d.aliases) {
      final k = linkKey(a);
      if (!byKey.containsKey(k)) byAlias.putIfAbsent(k, () => d);
    }
  }

  /// Segue le unioni fino all'esercizio attuale.
  String resolve(String id) {
    var current = id;
    for (var i = 0; i < 10; i++) {
      final next = byId[current]?.mergedInto;
      if (next == null || !byId.containsKey(next)) break;
      current = next;
    }
    return current;
  }

  // Definizioni già in uso: non possono essere adottate da un altro nome.
  final claimed = <String>{
    for (final e in plans.expand((p) => p.sessions).expand((s) => s.items).expand(_exercisesOf))
      if (e.definitionId != null && byId.containsKey(e.definitionId)) e.definitionId!,
    for (final l in logs)
      if (l.definitionId != null && byId.containsKey(l.definitionId)) l.definitionId!,
  };
  final changed = <String, ExerciseDefinition>{};

  ExerciseDefinition definitionFor(String name) {
    final key = linkKey(name);
    final existing = byKey[key];
    // Un esercizio unito porta a quello che lo ha sostituito.
    if (existing != null && existing.mergedInto != null) {
      final target = byId[resolve(existing.id)];
      if (target != null && !target.archived) return target;
    }
    // Un esercizio eliminato torna in libreria se viene usato di nuovo.
    if (existing != null && existing.archived) {
      final restored = existing.copyWith(archived: false);
      byKey[key] = restored;
      byId[restored.id] = restored;
      claimed.add(restored.id);
      changed[restored.id] = restored;
      return restored;
    }
    if (existing != null) {
      claimed.add(existing.id);
      return existing;
    }
    final seed = byAlias[key];
    if (seed != null && !claimed.contains(seed.id)) {
      final adopted = seed.copyWith(
        name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
        aliases: [seed.name, ...seed.aliases.where((a) => linkKey(a) != key)],
      );
      byKey[key] = adopted;
      byId[adopted.id] = adopted;
      claimed.add(adopted.id);
      changed[adopted.id] = adopted;
      return adopted;
    }
    final d = ExerciseDefinition(
      id: makeId(),
      name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
      isCustom: true,
      primaryMuscle: muscleHints[key],
    );
    byKey[key] = d;
    byId[d.id] = d;
    claimed.add(d.id);
    changed[d.id] = d;
    return d;
  }

  Exercise link(Exercise e) {
    final id = e.definitionId;
    if (id != null && byId.containsKey(id)) {
      final target = resolve(id);
      return target == id ? e : e.copyWith(definitionId: target, name: byId[target]!.name);
    }
    return e.copyWith(definitionId: definitionFor(e.name).id);
  }

  final changedPlans = <WorkoutPlan>[];
  final exerciseDefs = <String, (String, String)>{}; // id esercizio → (chiave nome, definizione)
  for (final plan in plans) {
    var planChanged = false;
    final sessions = [
      for (final s in plan.sessions)
        s.copyWith(items: [
          for (final item in s.items)
            item.map(
              single: (x) {
                final e = link(x.exercise);
                if (e != x.exercise) planChanged = true;
                exerciseDefs[e.id] = (linkKey(e.name), e.definitionId!);
                return WorkoutItem.single(exercise: e);
              },
              superset: (x) {
                final list = [for (final e in x.exercises) link(e)];
                for (var i = 0; i < list.length; i++) {
                  if (list[i] != x.exercises[i]) planChanged = true;
                  exerciseDefs[list[i].id] = (linkKey(list[i].name), list[i].definitionId!);
                }
                return WorkoutItem.superset(exercises: list);
              },
            ),
        ]),
    ];
    if (planChanged) changedPlans.add(plan.copyWith(sessions: sessions));
  }

  final logLinks = <String, String>{};
  for (final l in logs) {
    if (l.definitionId != null && byId.containsKey(l.definitionId)) {
      final target = resolve(l.definitionId!);
      if (target != l.definitionId) logLinks[l.id] = target;
      continue;
    }
    final fromPlan = exerciseDefs[l.exerciseId];
    logLinks[l.id] = fromPlan != null && fromPlan.$1 == l.exerciseKey ? fromPlan.$2 : definitionFor(l.exerciseName).id;
  }
  return LinkResult(changed.values.toList(), changedPlans, logLinks);
}

/// Rinomina un esercizio ovunque: definizione, copie del nome nelle schede e
/// nello storico. Il vecchio nome resta come alias, così la ricerca lo trova.
(ExerciseDefinition, List<WorkoutPlan>, List<WorkoutLog>) renameEverywhere(
  ExerciseDefinition def,
  String newName,
  List<WorkoutPlan> plans,
  List<WorkoutLog> logs,
) {
  final name = newName.trim().replaceAll(RegExp(r'\s+'), ' ');
  final aliases = [
    if (searchKey(def.name) != searchKey(name) && !def.aliases.any((a) => searchKey(a) == searchKey(def.name))) def.name,
    ...def.aliases.where((a) => searchKey(a) != searchKey(name)),
  ];
  final renamed = def.copyWith(name: name, aliases: aliases);
  final changedPlans = [
    for (final p in plans)
      if (relinkPlan(p, def.id, renamed) case final changed?) changed,
  ];
  final changedLogs = [
    for (final l in logs)
      if (l.definitionId == def.id && l.exerciseName != name) l.copyWith(exerciseName: name),
  ];
  return (renamed, changedPlans, changedLogs);
}

/// Sostituisce, in una scheda, ogni esercizio collegato a [fromId] con
/// la definizione [to] (id e nome). Restituisce null se non cambia nulla.
WorkoutPlan? relinkPlan(WorkoutPlan plan, String fromId, ExerciseDefinition to) {
  var changed = false;
  Exercise fix(Exercise e) {
    if (e.definitionId != fromId) return e;
    changed = true;
    return e.copyWith(definitionId: to.id, name: to.name);
  }

  final sessions = [
    for (final s in plan.sessions)
      s.copyWith(items: [
        for (final item in s.items)
          item.map(
            single: (x) => WorkoutItem.single(exercise: fix(x.exercise)),
            superset: (x) => WorkoutItem.superset(exercises: x.exercises.map(fix).toList()),
          ),
      ]),
  ];
  return changed ? plan.copyWith(sessions: sessions) : null;
}

/// Esercizi visibili nella libreria (non eliminati né uniti).
List<ExerciseDefinition> visibleDefinitions(Iterable<ExerciseDefinition> defs) =>
    [for (final d in defs) if (!d.archived) d];

/// Id degli esercizi usati in una scheda o con almeno una seduta registrata.
Set<String> definitionsInUse(Iterable<WorkoutPlan> plans, Iterable<WorkoutLog> logs) => {
      for (final e in allExercises(plans))
        if (e.definitionId != null) e.definitionId!,
      for (final l in logs)
        if (l.definitionId != null) l.definitionId!,
    };

bool isInAnyPlan(Iterable<WorkoutPlan> plans, String definitionId) =>
    allExercises(plans).any((e) => e.definitionId == definitionId);

/// Unisce [from] in [into]: un unico storico, le schede usano [into].
/// [from] resta archiviato e il suo nome diventa un alias di [into].
({
  ExerciseDefinition into,
  ExerciseDefinition from,
  List<WorkoutPlan> plans,
  List<WorkoutLog> logs,
}) mergeEverywhere(
  ExerciseDefinition from,
  ExerciseDefinition into,
  List<WorkoutPlan> plans,
  List<WorkoutLog> logs,
) {
  final known = {searchKey(into.name), ...into.aliases.map(searchKey)};
  final extra = [
    for (final a in [from.name, ...from.aliases])
      if (known.add(searchKey(a))) a,
  ];
  final merged = into.copyWith(
    aliases: [...into.aliases, ...extra],
    primaryMuscle: into.primaryMuscle ?? from.primaryMuscle,
    secondaryMuscles: into.secondaryMuscles.isEmpty ? from.secondaryMuscles : into.secondaryMuscles,
    equipment: into.equipment ?? from.equipment,
  );
  return (
    into: merged,
    from: from.copyWith(archived: true, mergedInto: merged.id),
    plans: [
      for (final p in plans)
        if (relinkPlan(p, from.id, merged) case final changed?) changed,
    ],
    logs: [
      for (final l in logs)
        if (l.definitionId == from.id) l.copyWith(definitionId: merged.id, exerciseName: merged.name),
    ],
  );
}

/// In quale esercizio unire una coppia di doppioni: resta quello con più
/// sedute; a parità, quello del catalogo, poi quello con il muscolo indicato.
(ExerciseDefinition from, ExerciseDefinition into) mergeDirection(
  ExerciseDefinition a,
  ExerciseDefinition b,
  Map<String, DefinitionUsage> usage,
) {
  int score(ExerciseDefinition d) =>
      (usage[d.id]?.sessions ?? 0) * 4 + (d.isCustom ? 0 : 2) + (d.primaryMuscle != null ? 1 : 0);
  return score(b) > score(a) ? (a, b) : (b, a);
}

/// L'esercizio della scheda con le impostazioni di progressione della libreria
/// (FR-04 §11.4): sono le stesse in tutte le schede.
Exercise withLibrarySettings(Exercise e, Map<String, ExerciseDefinition> definitions) {
  final d = e.definitionId == null ? null : definitions[e.definitionId];
  if (d == null) return e;
  return e.copyWith(weightIncrement: d.weightIncrement, progressionEnabled: d.progressionEnabled);
}

/// Una volta sola, al passaggio alla 1.11.0: le impostazioni di progressione
/// scelte nelle schede passano alla libreria (se più schede differiscono,
/// vince la prima diversa dal valore predefinito).
List<ExerciseDefinition> adoptPlanSettings(List<ExerciseDefinition> definitions, List<WorkoutPlan> plans) {
  final byId = {for (final d in definitions) d.id: d};
  final changed = <String, ExerciseDefinition>{};
  for (final e in allExercises(plans)) {
    final d = changed[e.definitionId] ?? byId[e.definitionId];
    if (d == null) continue;
    var updated = d;
    if (e.weightIncrement != 2.5 && d.weightIncrement == 2.5) updated = updated.copyWith(weightIncrement: e.weightIncrement);
    if (!e.progressionEnabled && d.progressionEnabled) updated = updated.copyWith(progressionEnabled: false);
    if (updated != d) changed[d.id] = updated;
  }
  return changed.values.toList();
}

/// Muscoli indicati in un JSON di scheda (`"muscle": "petto"` accanto al nome),
/// per collegare gli esercizi nuovi già con il loro muscolo.
Map<String, MuscleGroup> muscleHintsFromJson(Object? json) {
  final hints = <String, MuscleGroup>{};
  void visit(Object? node) {
    if (node is Map) {
      final name = node['name'], muscle = node['muscle'];
      if (name is String && muscle is String) {
        final m = MuscleGroup.values.where((g) => g.name == searchKey(muscle) || searchKey(g.label) == searchKey(muscle));
        if (m.isNotEmpty) hints[linkKey(name)] = m.first;
      }
      node.values.forEach(visit);
    } else if (node is List) {
      node.forEach(visit);
    }
  }

  visit(json);
  return hints;
}
