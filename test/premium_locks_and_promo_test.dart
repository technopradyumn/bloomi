import 'dart:async';
import 'dart:convert';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/widgets/macro_bars.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/features/food/presentation/pages/custom_food_recipe_page.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:bloomi/features/home/domain/repositories/home_repository.dart';
import 'package:bloomi/features/insights/domain/repositories/insights_repository.dart';
import 'package:bloomi/features/plan/domain/repositories/plan_repository.dart';
import 'package:bloomi/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:bloomi/features/settings/presentation/pages/premium_paywall_page.dart';
import 'package:bloomi/features/settings/presentation/pages/widgets_page.dart';
import 'package:bloomi/features/surroundings/domain/entities/surroundings_entity.dart';
import 'package:bloomi/features/surroundings/domain/repositories/surroundings_repository.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:bloomi/services/billing/promo_remote_config_service.dart';
import 'package:bloomi/services/billing/used_promo_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UnavailableInAppPurchase implements InAppPurchase {
  @override
  Stream<List<PurchaseDetails>> get purchaseStream =>
      const Stream<List<PurchaseDetails>>.empty();

  @override
  Future<bool> isAvailable() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GooglePlayOfferFakeIap implements InAppPurchase {
  final _controller = StreamController<List<PurchaseDetails>>.broadcast();
  PurchaseParam? lastPurchaseParam;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async {
    const wrapper = ProductDetailsWrapper(
      description: 'Monthly Bloomi Premium',
      name: 'Bloomi Premium Monthly',
      productId: 'bloomi_premium_monthly',
      productType: ProductType.subs,
      title: 'Bloomi Premium Monthly (Bloomi)',
      subscriptionOfferDetails: [
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'monthly-base',
          offerId: null,
          offerTags: [],
          offerIdToken: 'token-base',
          pricingPhases: [
            PricingPhaseWrapper(
              billingCycleCount: 0,
              billingPeriod: 'P1M',
              formattedPrice: '₹100.00',
              priceAmountMicros: 100000000,
              priceCurrencyCode: 'INR',
              recurrenceMode: RecurrenceMode.infiniteRecurring,
            ),
          ],
        ),
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'monthly-base',
          offerId: 'promo-1month-free',
          offerTags: [],
          offerIdToken: 'token-promo-1m',
          pricingPhases: [
            PricingPhaseWrapper(
              billingCycleCount: 1,
              billingPeriod: 'P1M',
              formattedPrice: 'Free',
              priceAmountMicros: 0,
              priceCurrencyCode: 'INR',
              recurrenceMode: RecurrenceMode.finiteRecurring,
            ),
            PricingPhaseWrapper(
              billingCycleCount: 0,
              billingPeriod: 'P1M',
              formattedPrice: '₹100.00',
              priceAmountMicros: 100000000,
              priceCurrencyCode: 'INR',
              recurrenceMode: RecurrenceMode.infiniteRecurring,
            ),
          ],
        ),
      ],
    );

    return ProductDetailsResponse(
      productDetails: GooglePlayProductDetails.fromProductDetails(wrapper),
      notFoundIDs: [],
    );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    lastPurchaseParam = purchaseParam;
    _controller.add([
      PurchaseDetails(
        productID: purchaseParam.productDetails.id,
        verificationData: PurchaseVerificationData(
          localVerificationData: 'local',
          serverVerificationData: 'server',
          source: 'google_play',
        ),
        transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
        status: PurchaseStatus.purchased,
      ),
    ]);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedRestorableFakeIap extends _GooglePlayOfferFakeIap {
  _DelayedRestorableFakeIap({required this.restoredProductId});

  final String restoredProductId;
  bool completedRestoredPurchase = false;

  @override
  Future<bool> isAvailable() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return true;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    _controller.add([
      PurchaseDetails(
        productID: restoredProductId,
        verificationData: PurchaseVerificationData(
          localVerificationData: 'local-restored',
          serverVerificationData: 'server-restored',
          source: 'google_play',
        ),
        transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
        status: PurchaseStatus.restored,
      )..pendingCompletePurchase = true,
    ]);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completedRestoredPurchase = true;
  }
}

class _FakeBillingService implements BillingService {
  _FakeBillingService({bool initialPremium = false})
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

class _StubHomeRepository implements HomeRepository {
  @override
  Stream<HomeDashboardEntity> watchDashboardData({required String userName}) =>
      const Stream.empty();

  @override
  Future<HomeDashboardEntity> getDashboardData({required String userName}) async {
    return const HomeDashboardEntity(
      greeting: 'Hello',
      userName: 'Friend',
      mascotState: MascotState.happy,
      targetCalories: 2000,
      consumedCalories: 500,
      protein: MacroData(
        name: 'Protein',
        currentGrams: 20,
        targetGrams: 70,
        color: AppColors.peach,
      ),
      carbs: MacroData(
        name: 'Carbs',
        currentGrams: 60,
        targetGrams: 210,
        color: AppColors.sky,
      ),
      fat: MacroData(
        name: 'Fat',
        currentGrams: 15,
        targetGrams: 48,
        color: AppColors.butter,
      ),
      fibre: MacroData(
        name: 'Fibre',
        currentGrams: 8,
        targetGrams: 24,
        color: AppColors.mint,
      ),
      targetWaterMl: 2500,
      consumedWaterMl: 750,
      streakDays: 2,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubHealthRepository implements HealthRepository {
  @override
  Future<int> getStepTarget() async => 10000;

  @override
  Future<HealthDataBundleEntity> getLatestBundle({
    bool forceRefresh = false,
  }) async =>
      HealthDataBundleEntity(
        steps: 2500,
        heartRate: 72,
        restingHeartRate: 64,
        minHeartRate: 56,
        maxHeartRate: 120,
        sleepDuration: const Duration(hours: 7),
        spo2Percentage: 98,
        weightKg: 68,
        activeCalories: 120,
        distanceMeters: 1900,
        systolicBp: 118,
        diastolicBp: 76,
        lastUpdated: DateTime.now(),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubPlanRepository implements PlanRepository {
  @override
  Future<Target> getTargets() async => Target(
        id: 't1',
        userId: 'u1',
        calories: 2000,
        protein: 70,
        carbs: 210,
        fat: 48,
        fibre: 24,
        waterMl: 2500,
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

class _StubInsightsRepository implements InsightsRepository {
  @override
  Future<int> getCurrentStreak() async => 2;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubSurroundingsRepository implements SurroundingsRepository {
  @override
  Future<SurroundingsEntity?> getSurroundingsData({
    bool forceRefresh = false,
  }) async =>
      null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
  });

  tearDown(() async {
    await sl.reset();
  });

  test('BillingService product IDs and basePlanIds match Play Console config', () {
    expect(
      BillingService.defaultProductIds,
      equals({
        'bloomi_premium_7days_trial',
        'bloomi_premium_monthly',
        'bloomi_premium_3months',
        'bloomi_premium_6months',
        'bloomi_premium_yearly',
      }),
    );
    expect(
      BillingService.basePlanIds,
      equals({
        'bloomi_premium_7days_trial': '7days-base',
        'bloomi_premium_monthly': 'monthly-base',
        'bloomi_premium_3months': '3months-base',
        'bloomi_premium_6months': '6months-base',
        'bloomi_premium_yearly': 'yearly-base',
      }),
    );
  });

  test('BillingService separates normal monthly plan from promo-1month-free offer', () async {
    final fakeIap = _GooglePlayOfferFakeIap();
    final billingService = BillingService(
      iap: fakeIap,
      internetChecker: () async => true,
    );
    await Future<void>.delayed(Duration.zero);

    // Default products list contains only the regular base plan (offerId == null)
    expect(billingService.products.length, equals(1));
    expect(billingService.normalMonthlyPlan, isNotNull);
    expect(billingService.normalMonthlyPlan!.offerToken, equals('token-base'));
    expect(billingService.normalMonthlyPlan!.price, equals('₹100.00'));

    // Developer-determined promo offer is stored separately and hidden from default list
    expect(billingService.promoMonthlyOffer, isNotNull);
    expect(
      billingService.promoMonthlyOffer!.offerToken,
      equals('token-promo-1m'),
    );

    final ok = await billingService.buyWithOneMonthFreeOffer();
    expect(ok, isTrue);
    expect(fakeIap.lastPurchaseParam, isA<GooglePlayPurchaseParam>());
    expect(
      (fakeIap.lastPurchaseParam as GooglePlayPurchaseParam).offerToken,
      equals('token-promo-1m'),
    );
    expect(await billingService.isPremium(), isTrue);

    billingService.dispose();
  });

  test('BillingService does not unlock free premium when store unavailable', () async {
    final billingService = BillingService(iap: _UnavailableInAppPurchase());
    await Future<void>.delayed(Duration.zero);

    expect(await billingService.isPremium(), isFalse);
    expect(await billingService.buyPlanById('bloomi_premium_monthly'), isFalse);
    expect(await billingService.restorePurchases(), isFalse);
    expect(await billingService.isPremium(), isFalse);

    billingService.dispose();
  });

  test('BillingService redeems valid lifetime and timed promo codes', () async {
    final mockClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final code = body['code'] as String;
      if (code == 'BLOOMI100') {
        return http.Response(
          jsonEncode({
            'valid': true,
            'code': 'BLOOMI100',
            'plan': 'lifetime',
            'message': 'Lifetime unlocked!',
          }),
          200,
        );
      }
      if (code == 'TRIAL30') {
        return http.Response(
          jsonEncode({
            'valid': true,
            'code': 'TRIAL30',
            'plan': 'days',
            'days': 30,
            'message': '30 days unlocked!',
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({'valid': false, 'error': 'Invalid promo code'}),
        404,
      );
    });

    final billingService = BillingService(
      iap: _UnavailableInAppPurchase(),
      httpClient: mockClient,
    );
    await Future<void>.delayed(Duration.zero);

    expect(await billingService.isPremium(), isFalse);

    final invalidRes = await billingService.redeemPromoCode('BADCODE');
    expect(invalidRes.success, isFalse);
    expect(await billingService.isPremium(), isFalse);

    final trialRes = await billingService.redeemPromoCode('trial30');
    expect(trialRes.success, isTrue);
    expect(trialRes.days, equals(30));
    expect(await billingService.isPremium(), isTrue);
    expect(await billingService.isTrialActive(), isTrue);
    expect(await billingService.getActivePromoCode(), equals('TRIAL30'));

    await billingService.clearPromo();
    expect(await billingService.isPremium(), isFalse);

    final lifetimeRes = await billingService.redeemPromoCode('bloomi100');
    expect(lifetimeRes.success, isTrue);
    expect(lifetimeRes.isLifetime, isTrue);
    expect(await billingService.isPremium(), isTrue);
    expect(await billingService.isTrialActive(), isFalse);

    billingService.dispose();
  });

  testWidgets('CustomFoodRecipePage locks for free users and unlocks for premium',
      (tester) async {
    final fakeBilling = _FakeBillingService(initialPremium: false);
    sl.registerSingleton<BillingService>(fakeBilling);

    await tester.pumpWidget(
      const MaterialApp(home: CustomFoodRecipePage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bloomi Premium Feature'), findsOneWidget);
    expect(find.text('Custom Foods & Recipes 🍳'), findsOneWidget);
    expect(find.text('Single Food'), findsNothing);

    await fakeBilling.setPremium(true);
    await tester.pumpAndSettle();

    expect(find.text('Single Food'), findsOneWidget);
    expect(find.text('Recipe Builder'), findsOneWidget);
  });

  testWidgets('WidgetsPage locks home widgets for free users and unlocks for premium',
      (tester) async {
    final fakeBilling = _FakeBillingService(initialPremium: false);
    sl.registerSingleton<BillingService>(fakeBilling);
    sl.registerSingleton<HomeRepository>(_StubHomeRepository());
    sl.registerSingleton<HealthRepository>(_StubHealthRepository());
    sl.registerSingleton<PlanRepository>(_StubPlanRepository());
    sl.registerSingleton<InsightsRepository>(_StubInsightsRepository());
    sl.registerSingleton<SurroundingsRepository>(_StubSurroundingsRepository());

    await tester.pumpWidget(
      const MaterialApp(home: WidgetsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bloomi Premium Feature'), findsOneWidget);
    expect(find.text('Unlock Widget with Premium 👑'), findsAtLeastNWidgets(1));
    expect(find.text('Add to Home Screen 📱'), findsNothing);

    await fakeBilling.setPremium(true);
    await tester.pumpAndSettle();

    expect(find.text('Add to Home Screen 📱'), findsAtLeastNWidgets(1));
    expect(find.text('Unlock Widget with Premium 👑'), findsNothing);
  });

  test('PromoRemoteConfigService parses promo_codes_json case-insensitively', () {
    const sampleJson = '''
    {
      "BLOOMI30FREE": { "productId": "bloomi_premium_monthly", "offerId": "promo-1month-free" },
      "VIP1MONTH": { "productId": "bloomi_premium_monthly", "offerId": "promo-1month-free" }
    }
    ''';

    final rule1 = PromoRemoteConfigService.parseRuleFromJson(
      sampleJson,
      ' bloomi30free ',
    );
    expect(rule1, isNotNull);
    expect(rule1!.productId, equals('bloomi_premium_monthly'));
    expect(rule1.offerId, equals('promo-1month-free'));

    final rule2 = PromoRemoteConfigService.parseRuleFromJson(
      sampleJson,
      'vip1month',
    );
    expect(rule2, isNotNull);
    expect(PromoRemoteConfigService.parseRuleFromJson(sampleJson, 'INVALID'), isNull);
    expect(PromoRemoteConfigService.parseRuleFromJson('{}', 'BLOOMI30FREE'), isNull);
  });

  test('UsedPromoStorage enforces once-per-device usage', () async {
    expect(await UsedPromoStorage.hasUsedCode('BLOOMI30FREE'), isFalse);
    await UsedPromoStorage.markCodeUsed('bloomi30free');
    expect(await UsedPromoStorage.hasUsedCode('BLOOMI30FREE'), isTrue);
    expect(await UsedPromoStorage.hasUsedCode('  bloomi30free '), isTrue);
  });

  test('BillingService blocks subscribe when offline', () async {
    final fakeIap = _GooglePlayOfferFakeIap();
    final billingService = BillingService(
      iap: fakeIap,
      internetChecker: () async => false,
    );
    await Future<void>.delayed(Duration.zero);

    final ok = await billingService.subscribe(
      productId: 'bloomi_premium_monthly',
    );
    expect(ok, isFalse);
    expect(
      billingService.lastError,
      equals('No internet connection. Please connect to subscribe.'),
    );
    billingService.dispose();
  });

  testWidgets('PremiumPaywallPage promo code state machine checks internet, Remote Config, once-per-device, change/remove, and purchases promo-1month-free',
      (tester) async {
    await setupServiceLocator();
    await sl.unregister<BillingService>();
    final fakeIap = _GooglePlayOfferFakeIap();
    final billingService = BillingService(
      iap: fakeIap,
      internetChecker: () async => true,
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    sl.registerSingleton<BillingService>(billingService);

    bool online = false;
    const remoteJson = '''
    {
      "BLOOMI30FREE": { "productId": "bloomi_premium_monthly", "offerId": "promo-1month-free" },
      "VIP1MONTH": { "productId": "bloomi_premium_monthly", "offerId": "promo-1month-free" }
    }
    ''';

    final settingsBloc = sl<SettingsBloc>();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<SettingsBloc>.value(
          value: settingsBloc,
          child: PremiumPaywallPage(
            internetChecker: () async => online,
            promoValidator: (code) async =>
                PromoRemoteConfigService.parseRuleFromJson(remoteJson, code),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    // Only normal Monthly base plan is visible initially
    expect(find.text('Bloomi Premium Monthly'), findsOneWidget);
    expect(find.text('₹100.00 / month'), findsOneWidget);
    expect(find.text('1 Month Free Applied'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pump();

    // 0. Offline -> shows no internet message
    await tester.enterText(find.byType(TextField), 'BLOOMI30FREE');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(
      find.text('No internet connection. Please connect to apply a promo code.'),
      findsOneWidget,
    );

    // Go online
    online = true;

    // 1. Enter invalid code -> shows error
    await tester.enterText(find.byType(TextField), 'BADCODE');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(find.text('Invalid or expired promo code.'), findsOneWidget);

    // 2. Enter valid code (lowercase) -> applies 1-month-free offer
    await tester.enterText(find.byType(TextField), 'bloomi30free');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();

    expect(find.text('Code applied: BLOOMI30FREE — 1 Month Free'), findsOneWidget);
    expect(find.text('1 Month Free Applied'), findsOneWidget);
    expect(find.text('Free for 1 month, then ₹100.00/month'), findsOneWidget);
    expect(find.text('Start 1 Month Free'), findsOneWidget);

    // 3. Tap Change -> returns to TextField pre-filled
    await tester.tap(find.text('Change'));
    await tester.pump();
    expect(find.text('Apply'), findsOneWidget);

    // 4. Re-apply with VIP1MONTH and tap Remove -> resets back to normal pricing
    await tester.enterText(find.byType(TextField), 'VIP1MONTH');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(find.text('Code applied: VIP1MONTH — 1 Month Free'), findsOneWidget);

    await tester.tap(find.text('Remove'));
    await tester.pump();
    expect(find.text('₹100.00 / month'), findsOneWidget);
    expect(find.text('1 Month Free Applied'), findsNothing);

    // 5. Apply BLOOMI30FREE and subscribe -> uses promo-1month-free offerToken & marks code used
    await tester.enterText(find.byType(TextField), 'BLOOMI30FREE');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pump();
    await tester.tap(find.text('Start 1 Month Free'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(fakeIap.lastPurchaseParam, isA<GooglePlayPurchaseParam>());
    expect(
      (fakeIap.lastPurchaseParam as GooglePlayPurchaseParam).offerToken,
      equals('token-promo-1m'),
    );
    expect(await billingService.isPremium(), isTrue);
    expect(await UsedPromoStorage.hasUsedCode('BLOOMI30FREE'), isTrue);

    billingService.dispose();
  });

  test(
    'BillingService syncActiveSubscriptions awaits async init and restores PurchaseStatus.restored on reinstall',
    () async {
      final fakeIap = _DelayedRestorableFakeIap(
        restoredProductId: 'bloomi_premium_3months',
      );
      final billingService = BillingService(
        iap: fakeIap,
        internetChecker: () async => false,
      );

      final emissions = <bool>[];
      final sub = billingService.onPremiumChanged.listen(emissions.add);

      // Call immediately after construction without waiting for _init().
      final synced = await billingService.syncActiveSubscriptions();

      expect(synced, isTrue);
      expect(await billingService.isPremium(), isTrue);
      expect(
        billingService.activeStorePlanId,
        equals('bloomi_premium_3months'),
      );
      expect(fakeIap.completedRestoredPurchase, isTrue);
      expect(emissions, contains(true));

      await sub.cancel();
      billingService.dispose();
    },
  );
}
