import 'package:workout_analyzer/features/training/data/training_repository.dart';
import 'package:workout_analyzer/features/training/domain/training.dart';
import 'package:workout_analyzer/features/training/presentation/training_bar.dart';
import 'package:workout_analyzer/features/training/presentation/training_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/core/error/failures.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
import 'package:workout_analyzer/core/routes/app_router.dart';
import 'package:workout_analyzer/features/library/data/library_repository.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:workout_analyzer/features/timer/rest_timer_cubit.dart';
import 'package:workout_analyzer/features/timer/rest_timer_platform.dart';
import 'package:workout_analyzer/features/timer/rest_timer_widgets.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/repositories/workout_log_repository.dart';
import 'package:workout_analyzer/features/workout/domain/repositories/workout_repository.dart';
import 'package:workout_analyzer/features/workout/presentation/bloc/workout_cubit.dart';
import 'package:workout_analyzer/features/workout/presentation/bloc/workout_log_cubit.dart';

class FakeLogRepository implements WorkoutLogRepository {
  final Map<String, WorkoutLog> store;
  FakeLogRepository([List<WorkoutLog> initial = const []]) : store = {for (final l in initial) l.id: l};

  @override
  Future<Either<Failure, List<WorkoutLog>>> getAllLogs() async => Right(store.values.toList());
  @override
  Future<Either<Failure, void>> saveLog(WorkoutLog log) async => Right(store[log.id] = log);
  @override
  Future<Either<Failure, void>> deleteLog(String id) async => Right(store.remove(id));
}

class FakePlanRepository implements WorkoutRepository {
  final Map<String, WorkoutPlan> store;
  FakePlanRepository(List<WorkoutPlan> plans) : store = {for (final p in plans) p.id: p};

  @override
  Future<Either<Failure, List<WorkoutPlan>>> getWorkoutPlans() async => Right(store.values.toList());
  @override
  Future<Either<Failure, WorkoutPlan>> getWorkoutPlan(String id) async => Right(store[id]!);
  @override
  Future<Either<Failure, void>> saveWorkoutPlan(WorkoutPlan plan) async => Right(store[plan.id] = plan);
  @override
  Future<Either<Failure, void>> deleteWorkoutPlan(String id) async => Right(store.remove(id));
}

/// Libreria in memoria che scrive nelle stesse schede e nello stesso storico finti.
class FakeLibraryRepository implements LibraryRepository {
  final Map<String, ExerciseDefinition> store;
  final FakePlanRepository plans;
  final FakeLogRepository logs;
  FakeLibraryRepository(this.plans, this.logs, [List<ExerciseDefinition> initial = const []])
      : store = {for (final d in initial) d.id: d};

  @override
  Future<List<ExerciseDefinition>> getAll() async => store.values.toList();

  Set<String> dismissed = {};
  final done = <String>{};
  @override
  Future<bool> isDone(String step) async => done.contains(step);
  @override
  Future<void> markDone(String step) async => done.add(step);
  @override
  Future<Set<String>> dismissedPairs() async => dismissed;
  @override
  Future<void> saveDismissedPairs(Set<String> pairs) async => dismissed = pairs;

  @override
  Future<void> apply({
    List<ExerciseDefinition> definitions = const [],
    List<WorkoutPlan> plans = const [],
    List<WorkoutLog> logs = const [],
  }) async {
    for (final d in definitions) {
      store[d.id] = d;
    }
    for (final p in plans) {
      this.plans.store[p.id] = p;
    }
    for (final l in logs) {
      this.logs.store[l.id] = l;
    }
  }
}

/// Un piccolo catalogo per i test.
const testCatalog = [
  ExerciseDefinition(
      id: 'seed.bench',
      name: 'Panca piana con bilanciere',
      aliases: ['bench press'],
      primaryMuscle: MuscleGroup.petto,
      secondaryMuscles: [MuscleGroup.spalle, MuscleGroup.tricipiti],
      equipment: Equipment.bilanciere),
  ExerciseDefinition(
      id: 'seed.incline_db',
      name: 'Panca inclinata con manubri',
      primaryMuscle: MuscleGroup.petto,
      equipment: Equipment.manubri),
  ExerciseDefinition(
      id: 'seed.squat',
      name: 'Squat con bilanciere',
      aliases: ['squat'],
      primaryMuscle: MuscleGroup.quadricipiti,
      equipment: Equipment.bilanciere),
];

class FakeTimerPlatform implements RestTimerPlatform {
  final scheduled = <int, DateTime>{};
  int alerts = 0;
  int permissionRequests = 0;

  @override
  Future<void> requestPermission() async => permissionRequests++;
  @override
  Future<void> schedule(int id, DateTime at, String exerciseName) async => scheduled[id] = at;
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
  @override
  Future<void> alert() async => alerts++;
}

/// Schermo di uno smartphone tipico (360×780 dp).
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Come [pumpApp], ma con il router vero dell'app (per le pagine che navigano).
Future<(WorkoutCubit, WorkoutLogCubit, LibraryCubit)> pumpRouter(
  WidgetTester tester,
  String location, {
  required FakePlanRepository plans,
  required FakeLogRepository logs,
  List<ExerciseDefinition> catalog = testCatalog,
  bool startLibrary = true,
  FakeTrainingRepository? trainings,
  Object? extra,
}) async {
  final planCubit = WorkoutCubit(repository: plans);
  final logCubit = WorkoutLogCubit(repository: logs);
  final timerCubit = RestTimerCubit(platform: FakeTimerPlatform(), isForeground: () => true);
  addTearDown(timerCubit.close);
  final libraryCubit = LibraryCubit(library: FakeLibraryRepository(plans, logs), plans: plans, logs: logs);
  liveTrainingClock = false;
  final trainingCubit = TrainingCubit(repository: trainings ?? FakeTrainingRepository(), logs: logs);
  await trainingCubit.load();
  if (startLibrary) await libraryCubit.start(() async => catalog);
  await planCubit.loadPlans();
  await logCubit.load();
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: planCubit),
      BlocProvider.value(value: logCubit),
      BlocProvider.value(value: timerCubit),
      BlocProvider.value(value: libraryCubit),
      BlocProvider.value(value: trainingCubit),
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: buildRouter(initialLocation: location, initialExtra: extra)),
  ));
  await tester.pumpAndSettle();
  return (planCubit, logCubit, libraryCubit);
}

Future<(WorkoutCubit, WorkoutLogCubit)> pumpApp(
  WidgetTester tester,
  Widget home, {
  required FakePlanRepository plans,
  required FakeLogRepository logs,
  RestTimerCubit? timers,
  List<ExerciseDefinition> catalog = testCatalog,
  FakeTrainingRepository? trainings,
}) async {
  final planCubit = WorkoutCubit(repository: plans);
  final logCubit = WorkoutLogCubit(repository: logs);
  final timerCubit = timers ?? RestTimerCubit(platform: FakeTimerPlatform(), isForeground: () => true);
  addTearDown(timerCubit.close);
  final libraryCubit = LibraryCubit(library: FakeLibraryRepository(plans, logs), plans: plans, logs: logs);
  liveTrainingClock = false;
  final trainingCubit = TrainingCubit(repository: trainings ?? FakeTrainingRepository(), logs: logs);
  await trainingCubit.load();
  await libraryCubit.start(() async => catalog);
  await planCubit.loadPlans();
  await logCubit.load();
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: planCubit),
      BlocProvider.value(value: logCubit),
      BlocProvider.value(value: timerCubit),
      BlocProvider.value(value: libraryCubit),
      BlocProvider.value(value: trainingCubit),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
      builder: (context, child) => RestTimerBarHost(child: child!),
    ),
  ));
  await tester.pumpAndSettle();
  return (planCubit, logCubit);
}


class FakeTrainingRepository implements TrainingRepository {
  final Map<String, Training> store;
  FakeTrainingRepository([List<Training> initial = const []]) : store = {for (final t in initial) t.id: t};

  @override
  Future<List<Training>> getAll() async => store.values.toList()..sort((a, b) => a.startedAt.compareTo(b.startedAt));

  @override
  Future<void> save(Training training) async => store[training.id] = training;

  @override
  Future<void> delete(String id) async => store.remove(id);
}
