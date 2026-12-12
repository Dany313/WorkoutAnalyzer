import 'package:go_router/go_router.dart';
import '../../features/workout/domain/entities/workout_plan.dart';
import '../../features/workout/domain/entities/workout_session.dart';
import '../../features/workout/domain/entities/workout_item.dart';
import '../../features/update/presentation/update_page.dart';
import '../../features/backup/presentation/backup_page.dart';
import '../../features/library/presentation/exercise_detail_page.dart';
import '../../features/library/presentation/exercises_page.dart';
import '../../features/training/presentation/training_summary_page.dart';
import '../../features/workout/presentation/pages/analytics_page.dart';
import '../../features/workout/presentation/pages/workout_plans_page.dart';
import '../../features/workout/presentation/pages/workout_plan_detail_page.dart';
import '../../features/workout/presentation/pages/workout_session_page.dart';
import '../../features/workout/presentation/pages/workout_item_detail_page.dart';

final appRouter = buildRouter();

/// Router dell'app (i test ne creano uno nuovo per ogni prova).
GoRouter buildRouter({String initialLocation = '/', Object? initialExtra}) => GoRouter(
      initialLocation: initialLocation,
      initialExtra: initialExtra,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const WorkoutPlansPage(),
        ),
        GoRoute(
          path: '/updates',
          builder: (context, state) => const UpdatePage(),
        ),
        GoRoute(
          path: '/backup',
          builder: (context, state) =>
              BackupPage(initialText: state.extra as String?),
        ),
        GoRoute(
          path: '/exercises',
          builder: (context, state) => ExercisesPage(
              initialFilter:
                  state.extra as ExerciseFilter? ?? const AllExercises()),
        ),
        GoRoute(
          path: '/exercises/:id',
          builder: (context, state) =>
              ExerciseDetailPage(id: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/training/:id',
          builder: (context, state) => TrainingSummaryPage(id: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/analytics',
          builder: (context, state) => const AnalyticsPage(),
        ),
        GoRoute(
          path: '/plan/:id',
          builder: (context, state) {
            final plan = state.extra as WorkoutPlan;
            return WorkoutPlanDetailPage(plan: plan);
          },
        ),
        GoRoute(
          path: '/plan/:planId/session/:sessionId',
          builder: (context, state) {
            final session = state.extra as WorkoutSession;
            final planId = state.pathParameters['planId']!;
            return WorkoutSessionPage(session: session, planId: planId);
          },
        ),
        GoRoute(
          path: '/plan/:planId/session/:sessionId/item/:itemIndex',
          builder: (context, state) {
            final item = state.extra as WorkoutItem;
            final planId = state.pathParameters['planId']!;
            final sessionId = state.pathParameters['sessionId']!;
            final itemIndex = int.parse(state.pathParameters['itemIndex']!);
            return WorkoutItemDetailPage(
              item: item,
              planId: planId,
              sessionId: sessionId,
              itemIndex: itemIndex,
            );
          },
        ),
      ],
    );
