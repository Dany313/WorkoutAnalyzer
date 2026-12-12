import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/core/error/failures.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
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

Future<(WorkoutCubit, WorkoutLogCubit)> pumpApp(
  WidgetTester tester,
  Widget home, {
  required FakePlanRepository plans,
  required FakeLogRepository logs,
  RestTimerCubit? timers,
}) async {
  final planCubit = WorkoutCubit(repository: plans);
  final logCubit = WorkoutLogCubit(repository: logs);
  final timerCubit = timers ?? RestTimerCubit(platform: FakeTimerPlatform(), isForeground: () => true);
  addTearDown(timerCubit.close);
  await planCubit.loadPlans();
  await logCubit.load();
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: planCubit),
      BlocProvider.value(value: logCubit),
      BlocProvider.value(value: timerCubit),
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
