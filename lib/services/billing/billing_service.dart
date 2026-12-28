import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:bloomi/core/utils/network_helper.dart';
import 'package:bloomi/services/billing/promo_remote_config_service.dart';
import 'package:bloomi/services/billing/used_promo_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PromoRedeemResult {
  final bool success;
  final String message;
  final String? code;
  final bool isLifetime;
  final int? days;

  const PromoRedeemResult({
    required this.success,
    required this.message,
    this.code,
    this.isLifetime = false,
    this.days,
  });
}

class BillingService {
  BillingService({
    InAppPurchase? iap,
    http.Client? httpClient,
    String? promoRedeemUrl,
    Future<bool> Function()? internetChecker,
  }) : _iap = iap ?? InAppPurchase.instance,
       _httpClient = httpClient ?? http.Client(),
       _promoRedeemUrl = promoRedeemUrl ?? defaultPromoRedeemUrl,
       _internetChecker = internetChecker ?? NetworkHelper.hasInternet {
    _initFuture = _init();
  }

  static const String _premiumPrefKey = 'is_bloomi_premium_unlocked';
  static const String _activePlanPrefKey = 'bloomi_active_store_plan_id';
  static const String _promoUnlockedPrefKey = 'bloomi_promo_unlocked';
  static const String _promoCodePrefKey = 'bloomi_promo_code';
  static const String _promoExpiresAtPrefKey = 'bloomi_promo_expires_at';
  static const String defaultPromoRedeemUrl =
      'https://bloomi-proxy.workers.dev/api/redeem-promo';

  static const String monthlyProductId = 'bloomi_premium_monthly';
  static const String promoOneMonthFreeOfferId = 'promo-1month-free';

  static const Set<String> defaultProductIds = {
    'bloomi_premium_7days_trial',
    'bloomi_premium_monthly',
    'bloomi_premium_3months',
    'bloomi_premium_6months',
    'bloomi_premium_yearly',
  };

  static const Map<String, String> basePlanIds = {
    'bloomi_premium_7days_trial': '7days-base',
    'bloomi_premium_monthly': 'monthly-base',
    'bloomi_premium_3months': '3months-base',
    'bloomi_premium_6months': '6months-base',
    'bloomi_premium_yearly': 'yearly-base',
  };

  final InAppPurchase _iap;
  final http.Client _httpClient;
  final String _promoRedeemUrl;
  final Future<bool> Function() _internetChecker;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final StreamController<bool> _premiumController =
      StreamController<bool>.broadcast();

  late final Future<void> _initFuture;
  Future<bool>? _activeSyncFuture;
  Completer<bool>? _pendingPurchaseCompleter;
  Completer<bool>? _pendingRestoreCompleter;
  GooglePlayPurchaseDetails? _activePlayPurchase;
  GooglePlayProductDetails? _normalMonthlyPlan;
  GooglePlayProductDetails? _promoMonthlyOffer;
  String? _activeStorePlanId;
  String? _pendingAppliedCode;
  bool _isPremiumCache = false;
  bool _isAvailable = false;
  bool _streamSubscribed = false;
  String? _lastError;
  List<ProductDetails> _products = [];
  List<GooglePlayProductDetails> _offerProducts = [];
  final Map<String, GooglePlayProductDetails> normalPlans = {};
  final Map<String, GooglePlayProductDetails> promoOffers = {};

  bool get isAvailable => _isAvailable;
  String? get lastError => _lastError;
  String? get activeStorePlanId => _activeStorePlanId;
  String? get pendingAppliedCode => _pendingAppliedCode;
  List<ProductDetails> get products => _products;
  List<GooglePlayProductDetails> get offerProducts =>
      List.unmodifiable(_offerProducts);
  GooglePlayProductDetails? get normalMonthlyPlan => _normalMonthlyPlan;
  GooglePlayProductDetails? get promoMonthlyOffer => _promoMonthlyOffer;
  Stream<bool> get onPremiumChanged => _premiumController.stream;

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _activeStorePlanId = prefs.getString(_activePlanPrefKey);
    _isPremiumCache = await _calculateIsPremium(prefs);
    _premiumController.add(_isPremiumCache);

    await _ensureStoreReady();

    if (_isAvailable) {
      try {
        await loadProducts(defaultProductIds);
        if (!kIsWeb &&
            Platform.isAndroid &&
            identical(_iap, InAppPurchase.instance)) {
          // Call internal method directly to avoid deadlocking on _initFuture.
          await _syncActiveSubscriptionsInternal();
        }
      } catch (e) {
        debugPrint('BillingService subscription init error: $e');
      }
    }
  }

  /// Checks Google Play / App Store availability and attaches the purchase
  /// stream listener once. Safe to call again when resuming if the store was
  /// previously unavailable.
  Future<bool> _ensureStoreReady() async {
    if (!_isAvailable) {
      try {
        _isAvailable = await _iap.isAvailable().catchError((
          Object e,
          StackTrace st,
        ) {
          debugPrint('BillingService store availability check: $e');
          return false;
        });
      } catch (e) {
        _isAvailable = false;
      }
    }

    if (_isAvailable && !_streamSubscribed) {
      try {
        _subscription = _iap.purchaseStream.listen(
          _onPurchaseDetailsUpdate,
          onDone: () {
            _streamSubscribed = false;
            _subscription?.cancel();
          },
          onError: (Object error) {
            debugPrint('BillingService purchase stream error: $error');
            _lastError = error.toString();
            _pendingAppliedCode = null;
            _completePendingPurchase(false);
            _completePendingRestore(false);
          },
        );
        _streamSubscribed = true;
      } catch (e) {
        debugPrint('BillingService stream listen error: $e');
      }
    }

    return _isAvailable;
  }

  /// Automatically unlocks Premium in debug/development builds running on a
  /// real Android/iOS device or emulator, while keeping release builds paid
  /// and unit/widget tests (`FLUTTER_TEST`) testing real lock/unlock behavior.
  static bool get isDevPremiumUnlocked {
    if (!kDebugMode || kIsWeb) return false;
    try {
      return (Platform.isAndroid || Platform.isIOS) &&
          !Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  Future<bool> _calculateIsPremium(SharedPreferences prefs) async {
    if (isDevPremiumUnlocked) {
      return true;
    }

    final isStoreUnlocked = prefs.getBool(_premiumPrefKey) ?? false;
    if (isStoreUnlocked) {
      return true;
    }

    final isPromoUnlocked = prefs.getBool(_promoUnlockedPrefKey) ?? false;
    if (isPromoUnlocked) {
      final expiresAtMs = prefs.getInt(_promoExpiresAtPrefKey) ?? 0;
      if (expiresAtMs == 0 ||
          DateTime.now().millisecondsSinceEpoch < expiresAtMs) {
        return true;
      }
      await prefs.remove(_promoUnlockedPrefKey);
      await prefs.remove(_promoCodePrefKey);
      await prefs.remove(_promoExpiresAtPrefKey);
    }

    return false;
  }

  /// Queries Google Play directly for active subscriptions (on startup / resume)
  /// so reinstalls and new devices using the same Google Play email restore
  /// premium automatically, Play Store promo codes are detected, and
  /// expired/cancelled subscriptions revoke access automatically.
  Future<bool> syncActiveSubscriptions() async {
    await _initFuture;
    return _syncActiveSubscriptionsInternal();
  }

  Future<bool> _syncActiveSubscriptionsInternal() {
    final inFlight = _activeSyncFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _performSyncActiveSubscriptions();
    _activeSyncFuture = future;
    future.whenComplete(() {
      if (identical(_activeSyncFuture, future)) {
        _activeSyncFuture = null;
      }
    });
    return future;
  }

  Future<bool> _performSyncActiveSubscriptions() async {
    if (!await _ensureStoreReady()) {
      _lastError = 'Google Play Store is not available on this device.';
      return isPremium();
    }

    if (!kIsWeb &&
        Platform.isAndroid &&
        identical(_iap, InAppPurchase.instance)) {
      try {
        // Query Google Play directly without gating on a separate DNS check,
        // because Play Services maintains its own connection and local cache
        // of active subscriptions for the signed-in Google account.
        final addition = _iap
            .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        final response = await addition.queryPastPurchases();

        debugPrint(
          'BillingService queryPastPurchases: count=${response.pastPurchases.length}, '
          'error=${response.error?.code}:${response.error?.message}',
        );

        GooglePlayPurchaseDetails? activeSub;
        for (final purchase in response.pastPurchases) {
          final isOwned =
              purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored ||
              purchase.billingClientPurchase.purchaseState ==
                  PurchaseStateWrapper.purchased;

          debugPrint(
            'BillingService purchase found: productID=${purchase.productID}, '
            'status=${purchase.status}, '
            'purchaseState=${purchase.billingClientPurchase.purchaseState}, '
            'isAcknowledged=${purchase.billingClientPurchase.isAcknowledged}',
          );

          if (isOwned && purchase.pendingCompletePurchase) {
            try {
              await _iap.completePurchase(purchase);
            } catch (e) {
              // Never let an acknowledgment error block unlocking premium.
              debugPrint('BillingService completePurchase error: $e');
            }
          }

          if (isOwned) {
            activeSub ??= purchase;
          }
        }

        // If Google Play returned an active purchase, ALWAYS unlock it —
        // even if the companion inapp query reported a non-OK error code.
        if (activeSub != null) {
          _lastError = null;
          _activePlayPurchase = activeSub;
          _activeStorePlanId = activeSub.productID;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_activePlanPrefKey, activeSub.productID);
          await setPremium(true);
          return true;
        }

        if (response.error == null) {
          _activePlayPurchase = null;
          _activeStorePlanId = null;
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_activePlanPrefKey);
          await setPremium(false);
          return await isPremium();
        } else {
          final errMsg =
              'Google Play error (${response.error!.code}): ${response.error!.message}';
          debugPrint('BillingService $errMsg');
          _lastError = errMsg;
          // Preserve existing local entitlement on transient Play Store error.
          return await isPremium();
        }
      } catch (e) {
        debugPrint('BillingService syncActiveSubscriptions error: $e');
        _lastError = 'Google Play sync failed: $e';
        return await isPremium();
      }
    }

    return _restoreViaStreamInternal();
  }

  /// Returns true if the user currently has a time-limited promo trial active.
  Future<bool> isTrialActive() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_premiumPrefKey) ?? false) return false;
    if (!(prefs.getBool(_promoUnlockedPrefKey) ?? false)) return false;

    final expiresAtMs = prefs.getInt(_promoExpiresAtPrefKey) ?? 0;
    if (expiresAtMs == 0) return false;
    return DateTime.now().millisecondsSinceEpoch < expiresAtMs;
  }

  /// Returns remaining days on an active time-limited promo trial (0 if none/lifetime).
  Future<int> getTrialDaysRemaining() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_promoUnlockedPrefKey) ?? false)) return 0;

    final expiresAtMs = prefs.getInt(_promoExpiresAtPrefKey) ?? 0;
    if (expiresAtMs == 0) return 0;

    final remainingMs = expiresAtMs - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs <= 0) return 0;
    return (remainingMs / Duration.millisecondsPerDay).ceil();
  }

  Future<String?> getActivePromoCode() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_promoUnlockedPrefKey) ?? false)) return null;
    final expiresAtMs = prefs.getInt(_promoExpiresAtPrefKey) ?? 0;
    if (expiresAtMs > 0 &&
        DateTime.now().millisecondsSinceEpoch >= expiresAtMs) {
      return null;
    }
    return prefs.getString(_promoCodePrefKey);
  }

  Future<DateTime?> getPromoExpiry() async {
    final prefs = await SharedPreferences.getInstance();
    final expiresAtMs = prefs.getInt(_promoExpiresAtPrefKey) ?? 0;
    if (expiresAtMs <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(expiresAtMs);
  }

  String? _extractOfferId(GooglePlayProductDetails details) {
    final offers = details.productDetails.subscriptionOfferDetails;
    final index = details.subscriptionIndex;
    if (offers == null || index == null || index < 0 || index >= offers.length) {
      return null;
    }
    return offers[index].offerId;
  }

  GooglePlayProductDetails? getOfferProduct(String productId, String offerId) {
    return promoOffers['$productId:$offerId'];
  }

  Future<List<ProductDetails>> loadProducts([
    Set<String> productIds = defaultProductIds,
  ]) async {
    if (!await _ensureStoreReady()) return [];
    try {
      final response = await _iap.queryProductDetails(productIds);
      if (response.error == null) {
        final regularPlans = <ProductDetails>[];
        final offers = <GooglePlayProductDetails>[];
        GooglePlayProductDetails? normalMonthly;
        GooglePlayProductDetails? promoMonthly;
        normalPlans.clear();
        promoOffers.clear();

        for (final details in response.productDetails) {
          if (details is GooglePlayProductDetails) {
            final offerId = _extractOfferId(details);
            if (offerId == null) {
              regularPlans.add(details);
              normalPlans[details.id] = details;
              if (details.id == monthlyProductId) {
                normalMonthly = details;
              }
            } else {
              offers.add(details);
              promoOffers['${details.id}:$offerId'] = details;
              if (details.id == monthlyProductId &&
                  offerId == promoOneMonthFreeOfferId) {
                promoMonthly = details;
              }
            }
          } else {
            regularPlans.add(details);
          }
        }

        _products = regularPlans;
        _offerProducts = offers;
        _normalMonthlyPlan = normalMonthly;
        _promoMonthlyOffer = promoMonthly;
      } else {
        debugPrint('BillingService product query error: ${response.error}');
        _lastError = response.error?.message;
      }
    } catch (e) {
      debugPrint('BillingService loadProducts error: $e');
      _lastError = e.toString();
    }
    return _products;
  }

  Future<bool> buyProduct(ProductDetails product) async {
    if (!_isAvailable) {
      _lastError = 'Google Play Store is not available on this device.';
      return false;
    }

    late final PurchaseParam purchaseParam;
    if (product is GooglePlayProductDetails) {
      final isSwitching =
          !kIsWeb &&
          Platform.isAndroid &&
          _activePlayPurchase != null &&
          _activePlayPurchase!.productID != product.id;

      purchaseParam = GooglePlayPurchaseParam(
        productDetails: product,
        offerToken: product.offerToken,
        changeSubscriptionParam: isSwitching
            ? ChangeSubscriptionParam(oldPurchaseDetails: _activePlayPurchase!)
            : null,
      );
    } else {
      purchaseParam = PurchaseParam(productDetails: product);
    }

    try {
      return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('BillingService buyProduct error: $e');
      _lastError = e.toString();
      return false;
    }
  }

  Future<bool> subscribe({
    required String productId,
    PromoCodeRule? appliedRule,
    String? appliedCode,
  }) async {
    _lastError = null;
    if (!await _internetChecker()) {
      _lastError = 'No internet connection. Please connect to subscribe.';
      return false;
    }
    if (!_isAvailable) {
      _lastError =
          'Google Play Billing is unavailable. Install from Play Store Internal Testing to test purchases.';
      return false;
    }

    if (_products.isEmpty && normalPlans.isEmpty) {
      await loadProducts(defaultProductIds);
    }

    ProductDetails? target;
    if (appliedRule != null && appliedRule.productId == productId) {
      target = promoOffers['${appliedRule.productId}:${appliedRule.offerId}'];
      _pendingAppliedCode = appliedCode?.trim().toUpperCase();
    } else {
      _pendingAppliedCode = null;
    }

    target ??= normalPlans[productId];
    if (target == null) {
      for (final item in _products) {
        if (item.id == productId) {
          target = item;
          break;
        }
      }
    }

    if (target == null) {
      _pendingAppliedCode = null;
      _lastError =
          'Selected plan ($productId) is not available in Google Play Console yet.';
      return false;
    }

    final completer = Completer<bool>();
    _pendingPurchaseCompleter = completer;

    final launched = await buyProduct(target);
    if (!launched) {
      _pendingAppliedCode = null;
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      _pendingPurchaseCompleter = null;
      return false;
    }

    return completer.future.timeout(
      const Duration(minutes: 3),
      onTimeout: () {
        _pendingPurchaseCompleter = null;
        return _isPremiumCache;
      },
    );
  }

  Future<bool> buyOffer(
    GooglePlayProductDetails promoOffer, {
    String? appliedCode,
  }) async {
    _lastError = null;
    if (!await _internetChecker()) {
      _lastError = 'No internet connection. Please connect to subscribe.';
      return false;
    }
    if (!_isAvailable) {
      _lastError =
          'Google Play Billing is unavailable. Install from Play Store Internal Testing to test purchases.';
      return false;
    }

    _pendingAppliedCode = appliedCode?.trim().toUpperCase();
    final completer = Completer<bool>();
    _pendingPurchaseCompleter = completer;

    final launched = await buyProduct(promoOffer);
    if (!launched) {
      _pendingAppliedCode = null;
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      _pendingPurchaseCompleter = null;
      return false;
    }

    return completer.future.timeout(
      const Duration(minutes: 3),
      onTimeout: () {
        _pendingPurchaseCompleter = null;
        return _isPremiumCache;
      },
    );
  }

  Future<bool> buyWithOneMonthFreeOffer({String? appliedCode}) async {
    _lastError = null;
    if (!_isAvailable) {
      _lastError =
          'Google Play Billing is unavailable. Install from Play Store Internal Testing to test purchases.';
      return false;
    }

    if (_promoMonthlyOffer == null) {
      await loadProducts(defaultProductIds);
    }

    final offer = _promoMonthlyOffer;
    if (offer == null) {
      _lastError =
          'Developer-determined offer ($promoOneMonthFreeOfferId) is not available in Google Play Console yet.';
      return false;
    }

    return buyOffer(offer, appliedCode: appliedCode);
  }

  Future<bool> buyPlanById(String planId) {
    return subscribe(productId: planId);
  }

  Future<bool> restorePurchases() async {
    _lastError = null;
    await _initFuture;
    if (!await _ensureStoreReady()) {
      _lastError =
          'Google Play Billing is unavailable. Cannot restore Play Store purchases.';
      return isPremium();
    }

    if (!kIsWeb &&
        Platform.isAndroid &&
        identical(_iap, InAppPurchase.instance)) {
      return _syncActiveSubscriptionsInternal();
    }

    if (!await _internetChecker()) {
      _lastError = 'No internet connection.';
      return isPremium();
    }

    return _restoreViaStreamInternal();
  }

  Future<bool> _restoreViaStreamInternal() async {
    final completer = Completer<bool>();
    _pendingRestoreCompleter = completer;

    try {
      await _iap.restorePurchases();
      final restored = await completer.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () async {
          _pendingRestoreCompleter = null;
          if (_lastError == null) {
            await setPremium(false);
          }
          return isPremium();
        },
      );
      return restored;
    } catch (e) {
      debugPrint('BillingService restorePurchases error: $e');
      _lastError = e.toString();
      _pendingRestoreCompleter = null;
      return isPremium();
    }
  }

  Future<PromoRedeemResult> redeemPromoCode(
    String rawCode, {
    String? userId,
    String? idToken,
  }) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return const PromoRedeemResult(
        success: false,
        message: 'Please enter a promo code.',
      );
    }

    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (idToken != null && idToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $idToken';
      }

      final response = await _httpClient
          .post(
            Uri.parse(_promoRedeemUrl),
            headers: headers,
            body: jsonEncode({
              'code': code,
              if (userId != null && userId.isNotEmpty) 'userId': userId,
            }),
          )
          .timeout(const Duration(seconds: 12));

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {}

      if (response.statusCode == 200 && data['valid'] == true) {
        final days = (data['days'] as num?)?.toInt();
        final plan = (data['plan'] as String?) ?? 'lifetime';
        final isLifetime = plan == 'lifetime' || days == null || days <= 0;
        final expiresAtMs = isLifetime
            ? 0
            : DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_promoUnlockedPrefKey, true);
        await prefs.setString(_promoCodePrefKey, code);
        await prefs.setInt(_promoExpiresAtPrefKey, expiresAtMs);

        _isPremiumCache = true;
        _premiumController.add(true);

        return PromoRedeemResult(
          success: true,
          code: code,
          isLifetime: isLifetime,
          days: isLifetime ? null : days,
          message: (data['message'] as String?) ??
              (isLifetime
                  ? 'Promo code applied! Bloomi Premium unlocked.'
                  : 'Promo code applied! $days days of Bloomi Premium unlocked.'),
        );
      }

      final err =
          (data['error'] as String?) ??
          (data['message'] as String?) ??
          'Invalid or expired promo code.';
      return PromoRedeemResult(success: false, message: err);
    } catch (e) {
      debugPrint('BillingService redeemPromoCode error: $e');
      return const PromoRedeemResult(
        success: false,
        message:
            'Could not verify promo code. Check your internet connection and try again.',
      );
    }
  }

  Future<void> clearPromo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_promoUnlockedPrefKey);
    await prefs.remove(_promoCodePrefKey);
    await prefs.remove(_promoExpiresAtPrefKey);
    _isPremiumCache = await _calculateIsPremium(prefs);
    _premiumController.add(_isPremiumCache);
  }

  void _completePendingPurchase(bool result) {
    final completer = _pendingPurchaseCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
    _pendingPurchaseCompleter = null;
  }

  void _completePendingRestore(bool result) {
    final completer = _pendingRestoreCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
    _pendingRestoreCompleter = null;
  }

  Future<void> _onPurchaseDetailsUpdate(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    for (final purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        debugPrint('Purchase pending for ${purchaseDetails.productID}');
        _lastError = 'Purchase is pending approval in Google Play.';
      } else if (purchaseDetails.status == PurchaseStatus.canceled) {
        debugPrint('Purchase canceled for ${purchaseDetails.productID}');
        _lastError = 'Purchase was canceled.';
        _pendingAppliedCode = null;
        _completePendingPurchase(false);
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        debugPrint('Purchase error: ${purchaseDetails.error}');
        _lastError = purchaseDetails.error?.message ?? 'Purchase failed.';
        _pendingAppliedCode = null;
        _completePendingPurchase(false);
      } else if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        if (purchaseDetails is GooglePlayPurchaseDetails) {
          _activePlayPurchase = purchaseDetails;
        }
        _activeStorePlanId = purchaseDetails.productID;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_activePlanPrefKey, purchaseDetails.productID);

        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }

        if (purchaseDetails.status == PurchaseStatus.purchased &&
            _pendingAppliedCode != null) {
          await UsedPromoStorage.markCodeUsed(_pendingAppliedCode!);
          _pendingAppliedCode = null;
        }

        await setPremium(true);
        _completePendingPurchase(true);
        _completePendingRestore(true);
        continue;
      }

      if (purchaseDetails.pendingCompletePurchase) {
        await _iap.completePurchase(purchaseDetails);
      }
    }
  }

  Future<bool> isPremium() async {
    final prefs = await SharedPreferences.getInstance();
    _isPremiumCache = await _calculateIsPremium(prefs);
    return _isPremiumCache;
  }

  Future<void> setPremium(bool premium) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumPrefKey, premium);
    if (!premium) {
      _activePlayPurchase = null;
      _activeStorePlanId = null;
      await prefs.remove(_activePlanPrefKey);
    }
    _isPremiumCache = await _calculateIsPremium(prefs);
    _premiumController.add(_isPremiumCache);
  }

  void dispose() {
    _subscription?.cancel();
    _premiumController.close();
  }
}
