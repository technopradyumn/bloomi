import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/utils/network_helper.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/core/widgets/mascot/mascot_widget.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:bloomi/services/billing/promo_remote_config_service.dart';
import 'package:bloomi/services/billing/used_promo_storage.dart';
import 'package:bloomi/services/widget/widget_sync_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:url_launcher/url_launcher.dart';

class PremiumPaywallPage extends StatefulWidget {
  const PremiumPaywallPage({
    super.key,
    this.internetChecker,
    this.promoValidator,
  });

  final Future<bool> Function()? internetChecker;
  final Future<PromoCodeRule?> Function(String code)? promoValidator;

  @override
  State<PremiumPaywallPage> createState() => _PremiumPaywallPageState();
}

class _PremiumPaywallPageState extends State<PremiumPaywallPage>
    with WidgetsBindingObserver {
  String? _selectedPlanId;
  bool _isLoadingPurchase = false;
  bool _isRestoringPurchases = false;
  bool _isValidatingPromo = false;
  bool _isLoadingProducts = true;
  List<ProductDetails> _storeProducts = [];

  final TextEditingController _promoController = TextEditingController();
  final FocusNode _promoFocusNode = FocusNode();
  String? _appliedPromoCode;
  PromoCodeRule? _appliedRule;
  String? _promoErrorMessage;

  Future<bool> _hasInternet() =>
      (widget.internetChecker ?? NetworkHelper.hasInternet)();

  Future<PromoCodeRule?> _validatePromo(String code) =>
      (widget.promoValidator ?? PromoRemoteConfigService.instance.validateCode)(
        code,
      );

  String get _buttonLabel {
    if (_isLoadingPurchase) return 'Processing...';
    if (_appliedRule != null && _selectedPlanId == _appliedRule!.productId) {
      return 'Start 1 Month Free';
    }
    return 'Subscribe Now';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<SettingsBloc>().add(const LoadSettingsEvent());
    _fetchStoreProducts();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _promoController.dispose();
    _promoFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshEntitlementOnResume();
    }
  }

  Future<void> _refreshEntitlementOnResume() async {
    try {
      final billingService = sl<BillingService>();
      final unlocked = await billingService.syncActiveSubscriptions();
      if (!mounted) return;
      context.read<SettingsBloc>().add(const LoadSettingsEvent());
      if (unlocked) {
        await _syncWidgetsAfterUnlock();
      }
    } catch (_) {}
  }

  Future<void> _fetchStoreProducts() async {
    if (mounted) {
      setState(() => _isLoadingProducts = true);
    }
    try {
      final billingService = sl<BillingService>();
      final products = await billingService
          .loadProducts(BillingService.defaultProductIds);

      final sorted = List<ProductDetails>.from(products)
        ..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));

      if (mounted) {
        setState(() {
          _storeProducts = sorted;
          _isLoadingProducts = false;
          if (_storeProducts.isNotEmpty &&
              !_storeProducts.any((p) => p.id == _selectedPlanId)) {
            final yearly = _storeProducts
                .where((p) => p.id == 'bloomi_premium_yearly')
                .firstOrNull;
            _selectedPlanId = yearly?.id ?? _storeProducts.first.id;
          }
        });
      }

      final restored = await billingService.syncActiveSubscriptions();
      if (restored && mounted) {
        context.read<SettingsBloc>().add(const LoadSettingsEvent());
        await _syncWidgetsAfterUnlock();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingProducts = false);
      }
    }
  }

  Future<void> _syncWidgetsAfterUnlock() async {
    try {
      if (sl.isRegistered<WidgetSyncService>()) {
        await sl<WidgetSyncService>().syncToNativeWidgets();
      }
    } catch (_) {}
  }

  Future<void> _handleApplyPromoCode() async {
    final normalized = _promoController.text.trim().toUpperCase();
    if (normalized.isEmpty) {
      setState(() {
        _promoErrorMessage = 'Invalid or expired promo code.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isValidatingPromo = true;
      _promoErrorMessage = null;
    });

    if (!await _hasInternet()) {
      if (!mounted) return;
      setState(() {
        _isValidatingPromo = false;
        _promoErrorMessage =
            'No internet connection. Please connect to apply a promo code.';
      });
      return;
    }

    if (await UsedPromoStorage.hasUsedCode(normalized)) {
      if (!mounted) return;
      setState(() {
        _isValidatingPromo = false;
        _promoErrorMessage = 'This code has already been used on this device.';
      });
      return;
    }

    final rule = await _validatePromo(normalized);
    if (!mounted) return;

    final billingService = sl<BillingService>();
    final matchingOffer = rule == null
        ? null
        : billingService.promoOffers['${rule.productId}:${rule.offerId}'];

    if (rule == null || matchingOffer == null) {
      setState(() {
        _isValidatingPromo = false;
        _promoErrorMessage = 'Invalid or expired promo code.';
      });
      return;
    }

    setState(() {
      _isValidatingPromo = false;
      _appliedPromoCode = normalized;
      _appliedRule = rule;
      _promoErrorMessage = null;
      _selectedPlanId = rule.productId;
    });
  }

  void _handleChangePromoCode() {
    setState(() {
      _promoController.text = _appliedPromoCode ?? _promoController.text;
      _appliedPromoCode = null;
      _appliedRule = null;
      _promoErrorMessage = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _promoFocusNode.requestFocus();
      }
    });
  }

  void _handleRemovePromoCode() {
    setState(() {
      _appliedPromoCode = null;
      _appliedRule = null;
      _promoErrorMessage = null;
      _promoController.clear();
    });
  }

  Future<void> _handlePurchase() async {
    final planId = _selectedPlanId;
    if (planId == null) return;

    if (!await _hasInternet()) {
      if (!mounted) return;
      BloomiToast.show(
        context,
        message: 'No internet connection. Please connect to subscribe.',
        icon: CupertinoIcons.wifi_exclamationmark,
      );
      return;
    }

    setState(() => _isLoadingPurchase = true);
    final billingService = sl<BillingService>();
    if (billingService.normalPlans.isEmpty && _storeProducts.isEmpty) {
      await billingService.loadProducts(BillingService.defaultProductIds);
    }

    final success = await billingService.subscribe(
      productId: planId,
      appliedRule: _appliedRule,
      appliedCode: _appliedPromoCode,
    );

    if (!mounted) return;
    context.read<SettingsBloc>().add(const LoadSettingsEvent());
    setState(() {
      _isLoadingPurchase = false;
      if (success && _appliedRule?.productId == planId) {
        _appliedPromoCode = null;
        _appliedRule = null;
        _promoController.clear();
      }
    });

    if (success) {
      await _syncWidgetsAfterUnlock();
      if (!mounted) return;
      BloomiToast.show(context, message: 'Welcome to Bloomi Premium! 🌸✨');
    } else {
      BloomiToast.show(
        context,
        message:
            billingService.lastError ??
            'Purchase could not be completed via Google Play.',
        icon: CupertinoIcons.exclamationmark_circle,
      );
    }
  }

  Future<void> _handleRestorePurchases() async {
    if (_isRestoringPurchases || _isLoadingPurchase) return;
    setState(() => _isRestoringPurchases = true);

    final billingService = sl<BillingService>();
    final restored = await billingService.restorePurchases();

    if (!mounted) return;
    context.read<SettingsBloc>().add(const LoadSettingsEvent());
    setState(() => _isRestoringPurchases = false);

    if (restored) {
      await _syncWidgetsAfterUnlock();
      if (!mounted) return;
      BloomiToast.show(
        context,
        message: 'Premium subscription restored from Google Play! 🌸✨',
      );
    } else {
      BloomiToast.show(
        context,
        message:
            billingService.lastError ??
            'No active subscription found for this Google Play account.',
        icon: CupertinoIcons.info_circle,
      );
    }
  }

  String _formatProductTitle(ProductDetails product) {
    final raw = product.title.trim();
    final cleaned = raw.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();
    return cleaned.isNotEmpty ? cleaned : raw;
  }

  String _formatBillingPeriod(ProductDetails product) {
    if (product is GooglePlayProductDetails) {
      final offers = product.productDetails.subscriptionOfferDetails;
      final index = product.subscriptionIndex;
      if (offers != null &&
          index != null &&
          index >= 0 &&
          index < offers.length &&
          offers[index].pricingPhases.isNotEmpty) {
        final iso = offers[index].pricingPhases.first.billingPeriod;
        return _isoPeriodToLabel(iso);
      }
    }
    return '';
  }

  String _isoPeriodToLabel(String iso) {
    switch (iso) {
      case 'P1W':
        return '/ week';
      case 'P1M':
        return '/ month';
      case 'P3M':
        return '/ 3 months';
      case 'P6M':
        return '/ 6 months';
      case 'P1Y':
        return '/ year';
      default:
        final match = RegExp(r'^P(\d+)([DWMY])$').firstMatch(iso);
        if (match == null) return '';
        final count = int.tryParse(match.group(1) ?? '') ?? 1;
        final unit = switch (match.group(2)) {
          'D' => count == 1 ? 'day' : 'days',
          'W' => count == 1 ? 'week' : 'weeks',
          'M' => count == 1 ? 'month' : 'months',
          'Y' => count == 1 ? 'year' : 'years',
          _ => '',
        };
        if (unit.isEmpty) return '';
        return count == 1 ? '/ $unit' : '/ $count $unit';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          'Bloomi Premium',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Baloo 2',
            color: context.appInk,
          ),
        ),
        backgroundColor: context.appSurface,
        foregroundColor: context.appInk,
        elevation: 0,
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          final isPremium = state is SettingsLoaded && state.isPremium;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Center(
                child: Column(
                  children: [
                    const MascotWidget(state: MascotState.cheer, size: 90),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Bloom Without Limits',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Baloo 2',
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'Unlock Guided 3D Workouts, Custom Foods, QR & Barcode Food Scanner, and Home Screen Widgets.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.appSlate,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  boxShadow: context.appCardShadow,
                ),
                child: Column(
                  children: [
                    _buildPerkRow(
                      CupertinoIcons.flame_fill,
                      'Guided 3D Workouts & Voice Coach',
                      '116 guided exercises across 11 categories with male & female 3D trainers, front/side views, and natural voice coaching.',
                      AppColors.mint,
                    ),
                    const Divider(height: 16),
                    _buildPerkRow(
                      CupertinoIcons.square_pencil,
                      'Custom Foods & Recipe Builder',
                      'Create unlimited homemade foods, meals, and multi-ingredient recipes.',
                      AppColors.butter,
                    ),
                    const Divider(height: 16),
                    _buildPerkRow(
                      CupertinoIcons.qrcode_viewfinder,
                      'QR & Barcode Food Scanner',
                      'Instantly scan packaged food barcodes and QR labels to log macros.',
                      AppColors.peach,
                    ),
                    const Divider(height: 16),
                    _buildPerkRow(
                      CupertinoIcons.square_grid_2x2_fill,
                      'Home Screen Widgets & Wear OS',
                      'Live pastel steps, hydration, nutrition & mascot widgets on your home screen.',
                      AppColors.sky,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!isPremium) ...[
                Text(
                  'SELECT YOUR PLAN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: context.appSlate,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_isLoadingProducts)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.cardRadius),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(color: AppColors.mint),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Loading subscription plans from Google Play...',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_storeProducts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(color: context.appBorderColor),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          CupertinoIcons.exclamationmark_circle,
                          color: context.appSoftOrange,
                          size: 28,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Google Play Plans Unavailable',
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: context.appInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Subscription details are loaded directly from Google Play Store. Please check your connection and ensure the app is installed from Google Play.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appSlate,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton.icon(
                          onPressed: _fetchStoreProducts,
                          icon: const Icon(CupertinoIcons.refresh, size: 16),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  ..._storeProducts.map((product) {
                    final isSelected = product.id == _selectedPlanId;
                    final isPromoActive =
                        _appliedPromoCode != null &&
                        _appliedRule?.productId == product.id;
                    final periodLabel = _formatBillingPeriod(product);
                    final normalPrice = periodLabel.isNotEmpty
                        ? '${product.price} $periodLabel'
                        : product.price;
                    final displayPrice = isPromoActive
                        ? 'Free for 1 month, then ${product.price}/month'
                        : normalPrice;

                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedPlanId = product.id),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: context.appSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          border: Border.all(
                            color: isPromoActive
                                ? context.appSoftOrange
                                : (isSelected
                                      ? AppColors.mint
                                      : context.appDivider),
                            width: (isSelected || isPromoActive) ? 2 : 1,
                          ),
                          boxShadow: context.appCardShadow,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              color: isSelected
                                  ? AppColors.mint
                                  : context.appSlate,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _formatProductTitle(product),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: context.appInk,
                                          ),
                                        ),
                                      ),
                                      if (isPromoActive) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: context.appSoftOrange
                                                .withAlpha(35),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '1 Month Free Applied',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: context.appSoftOrange,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    displayPrice,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isPromoActive
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isPromoActive
                                          ? (context.isDarkMode
                                                ? AppColors.darkMint
                                                : AppColors.mintDark)
                                          : context.appSlate,
                                    ),
                                  ),
                                  if (product.description.trim().isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      product.description.trim(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.appSlate,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  _buildPromoCodeSection(context),
                  const SizedBox(height: AppSpacing.md),
                  PillButton(
                    label: _buttonLabel,
                    icon: CupertinoIcons.star_fill,
                    isLoading: _isLoadingPurchase,
                    onPressed: (_isLoadingPurchase || _isRestoringPurchases || _selectedPlanId == null)
                        ? null
                        : _handlePurchase,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: TextButton.icon(
                      onPressed: (_isRestoringPurchases || _isLoadingPurchase)
                          ? null
                          : _handleRestorePurchases,
                      icon: _isRestoringPurchases
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(CupertinoIcons.arrow_clockwise, size: 16),
                      label: Text(
                        _isRestoringPurchases
                            ? 'Checking Google Play...'
                            : 'Restore Purchases',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.mint.withAlpha(51),
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_seal_fill,
                        color: context.appInk,
                        size: 28,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'You are currently enjoying Bloomi Premium! All premium features are active.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.appInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _openManageSubscription,
                  icon: const Icon(
                    CupertinoIcons.arrow_up_right_square,
                    size: 18,
                  ),
                  label: const Text(
                    'Manage Subscription',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.appInk,
                    side: BorderSide(color: context.appBorderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPromoCodeSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: context.appBorderColor),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.ticket_fill,
                size: 18,
                color: context.appSoftOrange,
              ),
              const SizedBox(width: 8),
              Text(
                'Have a promo code?',
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.appInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_appliedPromoCode == null) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoController,
                    focusNode: _promoFocusNode,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(
                      color: context.appInk,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                    onChanged: (_) {
                      if (_promoErrorMessage != null) {
                        setState(() => _promoErrorMessage = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter promo code',
                      hintStyle: TextStyle(
                        color: context.appSlate,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                      ),
                      filled: true,
                      fillColor: context.appBackground,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: context.appBorderColor),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: (_isLoadingPurchase || _isValidatingPromo)
                        ? null
                        : _handleApplyPromoCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: AppColors.ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: _isValidatingPromo
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Apply',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
            if (_promoErrorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _promoErrorMessage!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.appError,
                ),
              ),
            ],
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.mint.withAlpha(45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.mint),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: 18,
                        color: context.isDarkMode
                            ? AppColors.darkMint
                            : AppColors.mintDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Code applied: $_appliedPromoCode — 1 Month Free',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.appInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isLoadingPurchase
                            ? null
                            : _handleChangePromoCode,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 32),
                        ),
                        child: const Text(
                          'Change',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 4),
                      TextButton.icon(
                        onPressed: _isLoadingPurchase
                            ? null
                            : _handleRemovePromoCode,
                        style: TextButton.styleFrom(
                          foregroundColor: context.appError,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 32),
                        ),
                        icon: const Icon(CupertinoIcons.xmark, size: 14),
                        label: const Text(
                          'Remove',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openManageSubscription() async {
    final uri = Uri.parse(
      'https://play.google.com/store/account/subscriptions?package=com.bloomi.app.bloomi',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        BloomiToast.show(
          context,
          message: 'Could not open Google Play subscriptions page.',
        );
      }
    } catch (_) {
      if (mounted) {
        BloomiToast.show(
          context,
          message: 'Could not open Google Play subscriptions page.',
        );
      }
    }
  }

  Widget _buildPerkRow(
    IconData icon,
    String title,
    String subtitle,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withAlpha(89),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: context.appInk, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: context.appInk,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: context.appSlate),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
