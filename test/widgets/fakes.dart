import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/core/error/failures.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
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
}) async {
  final planCubit = WorkoutCubit(repository: plans);
  final logCubit = WorkoutLogCubit(repository: logs);
  await planCubit.loadPlans();
  await logCubit.load();
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: planCubit),
      BlocProvider.value(value: logCubit),
    ],
    child: MaterialApp(theme: AppTheme.lightTheme, home: home),
  ));
  await tester.pumpAndSettle();
  return (planCubit, logCubit);
}
