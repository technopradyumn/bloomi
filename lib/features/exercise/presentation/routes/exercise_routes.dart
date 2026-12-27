import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/presentation/pages/exercise_detail_page.dart';
import 'package:bloomi/features/exercise/presentation/pages/guided_category_page.dart';
import 'package:bloomi/features/exercise/presentation/pages/guided_library_page.dart';
import 'package:bloomi/features/exercise/presentation/pages/workout_player_page.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> buildExerciseRoutes(GlobalKey<NavigatorState> rootKey) => [
      GoRoute(
        path: '/exercise',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const GuidedLibraryPage(),
        routes: [
          GoRoute(
            path: 'category/:id',
            parentNavigatorKey: rootKey,
            builder: (context, state) => GuidedCategoryPage(
              categoryId: state.pathParameters['id'] ?? '',
            ),
          ),
          GoRoute(
            path: 'detail/:id',
            parentNavigatorKey: rootKey,
            builder: (context, state) => ExerciseDetailPage(
              exerciseId: state.pathParameters['id'] ?? '',
            ),
          ),
          GoRoute(
            path: 'player',
            parentNavigatorKey: rootKey,
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? const {};
              return WorkoutPlayerPage(
                exercises: extra['exercises'] as List<Exercise>?,
                snapshot: extra['snapshot'] as WorkoutSessionSnapshot?,
                workoutTitle:
                    extra['workoutTitle'] as String? ?? 'Guided Workout',
                restDurationSeconds:
                    extra['restDurationSeconds'] as int? ?? 20,
              );
            },
          ),
        ],
      ),
    ];
