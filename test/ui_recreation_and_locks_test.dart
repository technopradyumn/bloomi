import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/auth/domain/entities/auth_user_entity.dart';
import 'package:bloomi/features/auth/domain/repositories/auth_repository.dart';
import 'package:bloomi/features/auth/domain/usecases/auth_usecases.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloomi/features/auth/presentation/pages/sign_in_page.dart';
import 'package:bloomi/features/food/domain/entities/food_diary_state_entity.dart';
import 'package:bloomi/features/food/presentation/bloc/food_bloc.dart';
import 'package:bloomi/features/food/presentation/pages/food_diary_page.dart';
import 'package:bloomi/features/food/presentation/pages/water_tracker_page.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/pages/health_overview_page.dart';
import 'package:bloomi/features/health/presentation/pages/metric_detail_page.dart';
import 'package:bloomi/features/health/presentation/pages/workout_log_page.dart';
import 'package:bloomi/features/health/presentation/widgets/calories_in_out_card.dart';
import 'package:bloomi/features/home/data/local/home_local_data_source.dart';
import 'package:bloomi/features/home/domain/repositories/home_repository.dart';
import 'package:bloomi/features/plan/data/local/plan_local_data_source.dart';
import 'package:bloomi/features/plan/data/repositories/plan_repository_impl.dart';
import 'package:bloomi/features/plan/domain/repositories/plan_repository.dart';
import 'package:bloomi/features/plan/presentation/pages/meal_suggestion_detail_page.dart';
import 'package:bloomi/features/profile/domain/repositories/profile_repository.dart';
import 'package:bloomi/features/profile/presentation/pages/profile_page.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:bloomi/services/health/health_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestBillingService implements BillingService {
  _TestBillingService({bool initialPremium = false})
    : _isPremium = initialPremium;

  bool _isPremium;
  final _ctrl = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onPremiumChanged => _ctrl.stream;

  @override
  Future<bool> isPremium() async => _isPremium;

  @override
  Future<void> setPremium(bool premium) async {
    _isPremium = premium;
    _ctrl.add(premium);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAuthRepository implements AuthRepository {
  final _ctrl = StreamController<AuthUserEntity?>.broadcast();
  AuthUserEntity? _cached;

  @override
  String get currentUserId => 'test_user';

  @override
  Stream<AuthUserEntity?> get authStateChanges => _ctrl.stream;

  @override
  AuthUserEntity? getCachedUserSync() => _cached;

  @override
  Future<AuthUserEntity?> checkSession() async => _cached;

  @override
  Future<AuthUserEntity> signIn({required String displayName}) async {
    _cached = AuthUserEntity(
      id: 'test_user',
      email: 'offline@bloomi.app',
      displayName: displayName,
      hasCompletedOnboarding: false,
      isFirstTimeUser: true,
    );
    return _cached!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHealthRepository implements HealthRepository {
  @override
  Future<int> getStepTarget() async => 10000;

  @override
  Future<List<WorkoutLog>> getWorkoutLogsForDate(DateTime date) async => [];

  @override
  Stream<List<WorkoutLog>> watchWorkoutLogs({DateTime? date}) =>
      Stream.value(const []);

  @override
  Stream<HealthOverviewEntity> watchHealthOverview() {
    return Stream.value(
      HealthOverviewEntity(
        bundle: HealthDataBundleEntity(
          steps: 8460,
          heartRate: 74,
          restingHeartRate: 62,
          minHeartRate: 56,
          maxHeartRate: 132,
          activeCalories: 320,
          distanceMeters: 6200,
          spo2Percentage: 98,
          sleepDuration: const Duration(hours: 7, minutes: 30),
          lastUpdated: DateTime.now(),
        ),
        recentBodyEntries: const [],
        todayWorkouts: const [],
        stepGoal: 10000,
        latestWeightKg: 68.5,
      ),
    );
  }

  @override
  Future<HealthDataBundleEntity> getLatestBundle({
    bool forceRefresh = false,
  }) async {
    return HealthDataBundleEntity(
      steps: 8460,
      heartRate: 74,
      restingHeartRate: 62,
      minHeartRate: 56,
      maxHeartRate: 132,
      activeCalories: 320,
      distanceMeters: 6200,
      spo2Percentage: 98,
      sleepDuration: const Duration(hours: 7, minutes: 30),
      lastUpdated: DateTime.now(),
    );
  }

  @override
  Future<MetricRangeData> getMetricRangeData({
    required String metricType,
    required HealthMetricTimeRange range,
  }) async {
    if (metricType == 'steps') {
      switch (range) {
        case HealthMetricTimeRange.day:
          return const MetricRangeData(
            range: HealthMetricTimeRange.day,
            buckets: [
              120, 80, 40, 0, 0, 120, 340, 520, 680, 740, 610, 820,
              490, 530, 640, 710, 880, 1520, 420, 180, 60, 0, 0, 0,
            ],
            axisLabels: ['12AM', '6AM', '12PM', '6PM', '12AM'],
            primaryValue: 8460,
            previousPrimaryValue: 7554,
            minValue: 40,
            avgValue: 353,
            maxValue: 1520,
            totalValue: 8460,
            distanceMeters: 6200,
            caloriesBurned: 320,
            workoutCalories: 0,
            activeMinutes: 72,
            activeDays: 1,
          );
        case HealthMetricTimeRange.week:
          return const MetricRangeData(
            range: HealthMetricTimeRange.week,
            buckets: [4200, 5800, 6100, 7400, 6800, 3790, 8260],
            axisLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
            primaryValue: 42350,
            previousPrimaryValue: 38500,
            minValue: 3790,
            avgValue: 6050,
            maxValue: 8260,
            totalValue: 42350,
            distanceMeters: 31200,
            caloriesBurned: 1680,
            workoutCalories: 0,
            activeMinutes: 360,
            activeDays: 7,
          );
        case HealthMetricTimeRange.month:
          return MetricRangeData(
            range: HealthMetricTimeRange.month,
            buckets: List.generate(30, (i) => 4500.0 + (i % 5) * 600),
            axisLabels: const ['Day 1', 'Day 10', 'Day 20', 'Day 30'],
            primaryValue: 165200,
            previousPrimaryValue: 150000,
            minValue: 4500,
            avgValue: 5507,
            maxValue: 6900,
            totalValue: 165200,
            distanceMeters: 121500,
            caloriesBurned: 6420,
            workoutCalories: 0,
            activeMinutes: 1410,
            activeDays: 28,
          );
        case HealthMetricTimeRange.year:
          return MetricRangeData(
            range: HealthMetricTimeRange.year,
            buckets: List.generate(12, (i) => 140000.0 + i * 2500),
            axisLabels: const ['Jan', 'Apr', 'Jul', 'Oct', 'Dec'],
            primaryValue: 1850000,
            previousPrimaryValue: 1600000,
            minValue: 140000,
            avgValue: 154167,
            maxValue: 167500,
            totalValue: 1850000,
            distanceMeters: 1360000,
            caloriesBurned: 71000,
            workoutCalories: 0,
            activeMinutes: 15600,
            activeDays: 290,
          );
      }
    }
    return MetricRangeData(
      range: range,
      buckets: range == HealthMetricTimeRange.day
          ? const [64, 68, 72, 74, 80, 76, 74]
          : const [70, 72, 74, 73, 75, 72, 74],
      axisLabels: range == HealthMetricTimeRange.day
          ? const ['12AM', '6AM', '12PM', '6PM', '12AM']
          : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      primaryValue: 74,
      previousPrimaryValue: 73,
      minValue: 56,
      avgValue: 74,
      maxValue: 132,
      totalValue: 74,
      distanceMeters: 0,
      caloriesBurned: 0,
      workoutCalories: 0,
      activeMinutes: 0,
      secondaryValue: 62,
      activeDays: range == HealthMetricTimeRange.day ? 1 : 7,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHealthService implements HealthService {
  @override
  Future<bool> hasPermissions() async => true;

  @override
  Future<HealthConnectAvailability> checkHealthConnectAvailability() async =>
      HealthConnectAvailability.available;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestPlanRepository implements PlanRepository {
  double _waterMl = 2500;

  @override
  Future<void> updateWaterTarget(double waterMl) async {
    _waterMl = waterMl;
  }

  @override
  Future<Target> getTargets() async => Target(
    id: 't1',
    userId: 'test_user',
    calories: 2000,
    protein: 70,
    carbs: 210,
    fat: 48,
    fibre: 24,
    waterMl: _waterMl,
    steps: 10000,
    sleepHours: 8,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    isDirty: false,
    deleted: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHomeRepository implements HomeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestProfileRepository implements ProfileRepository {
  @override
  Stream<UserProfile?> watchProfile() => Stream.value(
    UserProfile(
      id: 'test_user',
      userId: 'test_user',
      name: 'Riya',
      heightCm: 165,
      gender: 'female',
      dietType: 'Vegetarian',
      language: 'en',
      units: 'metric',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isDirty: false,
      deleted: false,
    ),
  );

  @override
  Stream<Target?> watchTargets() => Stream.value(null);

  @override
  Stream<BodyEntry?> watchLatestWeight() => Stream.value(null);

  @override
  Stream<BodyEntry?> watchLatestWaist() => Stream.value(null);

  @override
  Stream<BodyEntry?> watchLatestHip() => Stream.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestFoodBloc extends Bloc<FoodEvent, FoodState> implements FoodBloc {
  _TestFoodBloc()
    : super(
        FoodLoadedState(
          selectedDate: DateTime.now(),
          diaryState: FoodDiaryStateEntity.empty(DateTime.now()),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase testDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();

    testDb = AppDatabase(NativeDatabase.memory());
    sl.registerSingleton<AppDatabase>(testDb);
    sl.registerSingleton<BillingService>(_TestBillingService());
    sl.registerSingleton<HealthRepository>(_TestHealthRepository());
    sl.registerSingleton<HealthService>(_TestHealthService());
    sl.registerSingleton<PlanRepository>(_TestPlanRepository());
    sl.registerSingleton<ProfileRepository>(_TestProfileRepository());
  });

  tearDown(() async {
    unawaited(testDb.close());
    await sl.reset();
  });

  testWidgets(
    'SignInPage renders recreated welcome UI without TextField and signs in on Get Started',
    (tester) async {
      final authRepo = _TestAuthRepository();
      final authBloc = AuthBloc(
        checkAuthSession: CheckAuthSessionUseCase(authRepo),
        signIn: SignInUseCase(authRepo),
        signOut: SignOutUseCase(authRepo),
        setOnboardingCompleted: SetOnboardingCompletedUseCase(authRepo),
        setUnder18: SetUnder18UseCase(authRepo),
        authRepository: authRepo,
      );

      final router = GoRouter(
        initialLocation: '/sign-in',
        routes: [
          GoRoute(
            path: '/sign-in',
            builder: (_, _) => const SignInPage(),
          ),
          GoRoute(
            path: '/onboarding/intro',
            builder: (_, _) => const Scaffold(body: Text('Onboarding Intro')),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      expect(find.byType(TextField), findsNothing);
      expect(find.text('Bloomi'), findsOneWidget);
      expect(find.text('Track. Improve. Thrive.'), findsOneWidget);
      expect(find.text('Your Health,\nOur Priority'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(authBloc.state, isA<AuthAuthenticatedState>());
      expect(find.text('Onboarding Intro'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      router.dispose();
      unawaited(authBloc.close());
    },
  );

  testWidgets(
    'MetricDetailPage shows Image 2 stats & insight for Steps free, locks Heart Rate until Premium',
    (tester) async {
      // 1. Steps detail is accessible for free users with stats & insight UI
      await tester.pumpWidget(
        const MaterialApp(home: MetricDetailPage(metricType: 'steps')),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(find.text('Steps'), findsWidgets);
      expect(find.text('8,460'), findsOneWidget);
      expect(find.text('Day'), findsOneWidget);
      expect(find.text('Week'), findsOneWidget);
      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Year'), findsOneWidget);
      expect(find.text('Distance'), findsOneWidget);
      expect(find.text('Calories'), findsOneWidget);
      expect(find.text('Active Time'), findsOneWidget);
      expect(find.text("You're on track!"), findsOneWidget);

      await tester.tap(find.text('Week'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(find.text('42,350'), findsOneWidget);
      expect(find.text('8,460'), findsNothing);
      expect(find.text('vs last 7 days'), findsOneWidget);

      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(find.text('165,200'), findsOneWidget);
      expect(find.text('vs last 30 days'), findsOneWidget);

      await tester.tap(find.text('Year'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(find.text('1,850,000'), findsOneWidget);
      expect(find.text('vs last year'), findsOneWidget);

      // 2. Heart Rate is locked when free
      await tester.pumpWidget(
        const MaterialApp(home: MetricDetailPage(metricType: 'heart_rate')),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      expect(find.byType(PremiumLockView), findsOneWidget);
      expect(find.text('Heart Rate Insights 🔒'), findsOneWidget);

      // 3. Heart Rate unlocks and shows Image 2 stats & insight when Premium
      await sl<BillingService>().setPremium(true);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      expect(find.byType(PremiumLockView), findsNothing);
      expect(find.text('74'), findsOneWidget);
      expect(find.text('Resting'), findsOneWidget);
      expect(find.text('Minimum'), findsOneWidget);
      expect(find.text('Peak'), findsOneWidget);
    },
  );

  testWidgets(
    'HealthOverviewPage shows Steps count free and locks other vitals & workouts when free',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HealthOverviewPage()));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();

      expect(find.text('8460'), findsOneWidget);
      expect(find.text('Premium'), findsWidgets);
      expect(find.text('74'), findsNothing);
      expect(find.text('98%'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Calories In vs Out'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Calories In vs Out'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text("Today's Workouts"),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text("Today's Workouts"), findsOneWidget);
    },
  );

  testWidgets(
    'WorkoutLogPage, CaloriesInOutCard, MealSuggestionDetailPage, and FoodDiaryPage Snacks/Suggestions lock for free users',
    (tester) async {
      // WorkoutLogPage
      await tester.pumpWidget(const MaterialApp(home: WorkoutLogPage()));
      await tester.pump();
      expect(find.byType(PremiumLockView), findsOneWidget);

      // MealSuggestionDetailPage
      await tester.pumpWidget(
        const MaterialApp(home: MealSuggestionDetailPage()),
      );
      await tester.pump();
      expect(find.byType(PremiumLockView), findsOneWidget);

      // CaloriesInOutCard
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: CaloriesInOutCard())),
      );
      await tester.pump();
      expect(find.text('Calories In vs Out'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);

      // FoodDiaryPage Snacks & Meal Suggestions locked
      final foodBloc = _TestFoodBloc();
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<FoodBloc>.value(
            value: foodBloc,
            child: const FoodDiaryPage(),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(find.text('Snacks'), findsOneWidget);
      expect(find.text('PRO'), findsWidgets);

      await foodBloc.close();
    },
  );

  testWidgets(
    'ProfilePage displays Premium badge when subscribed and Free member pill otherwise',
    (tester) async {
      final authRepo = _TestAuthRepository();
      final authBloc = AuthBloc(
        checkAuthSession: CheckAuthSessionUseCase(authRepo),
        signIn: SignInUseCase(authRepo),
        signOut: SignOutUseCase(authRepo),
        setOnboardingCompleted: SetOnboardingCompletedUseCase(authRepo),
        setUnder18: SetUnder18UseCase(authRepo),
        authRepository: authRepo,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: const ProfilePage(),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(find.text('🌸 Bloomi Member'), findsOneWidget);
      expect(find.text('👑 Bloomi Premium'), findsNothing);
      expect(find.text('PRO'), findsNothing);

      await sl<BillingService>().setPremium(true);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      expect(find.text('👑 Bloomi Premium'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);

      unawaited(authBloc.close());
    },
  );

  testWidgets(
    'WaterTrackerPage lets user edit daily water target and persists to Targets',
    (tester) async {
      final homeLocal = HomeLocalDataSourceImpl(
        testDb,
        userIdProvider: () => 'test_user',
      );
      final planRepo = PlanRepositoryImpl(
        PlanLocalDataSourceImpl(testDb, userIdProvider: () => 'test_user'),
      );
      await sl.unregister<PlanRepository>();
      sl.registerSingleton<PlanRepository>(planRepo);
      sl.registerSingleton<HomeLocalDataSource>(homeLocal);
      sl.registerSingleton<HomeRepository>(_TestHomeRepository());
      sl.registerSingleton<AuthRepository>(_TestAuthRepository());

      await planRepo.updateWaterTarget(2500);

      await tester.pumpWidget(const MaterialApp(home: WaterTrackerPage()));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      expect(find.text('Daily Goal: 2500 ml'), findsOneWidget);

      await tester.tap(find.text('Daily Goal: 2500 ml'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Daily Water Target'), findsOneWidget);
      await tester.tap(find.text('3L (3000ml)'));
      await tester.pump();

      await tester.tap(find.text('Save Target'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Daily Goal: 3000 ml'), findsOneWidget);
      final persisted = await planRepo.getTargets();
      expect(persisted.waterMl, 3000.0);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
    },
  );
}
