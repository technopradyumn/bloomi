import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/home/domain/repositories/home_repository.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key});

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    _checkPremium();
    if (sl.isRegistered<BillingService>()) {
      _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
        if (mounted) setState(() => _isPremium = val);
      });
    }
  }

  Future<void> _checkPremium() async {
    if (!sl.isRegistered<BillingService>()) return;
    final prem = await sl<BillingService>().isPremium();
    if (mounted) setState(() => _isPremium = prem);
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(CupertinoIcons.arrow_left, color: context.appInk),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
          tooltip: context.tr('back'),
        ),
        title: Text(
          context.tr('home_quick_actions'),
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.appInk,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenSide,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home_quick_log_hint'),
                style: TextStyle(fontSize: 13, color: context.appSlate),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Grid of 2x2 actions
              Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      context: context,
                      icon: CupertinoIcons.search,
                      color: AppColors.mint,
                      title: context.tr('food_quick_search'),
                      subtitle: 'Browse 1,000+ foods',
                      onTap: () {
                        if (context.canPop()) context.pop();
                        context.push('/food/search');
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _buildActionTile(
                      context: context,
                      icon: CupertinoIcons.qrcode_viewfinder,
                      color: AppColors.peach,
                      title: context.tr('food_quick_barcode'),
                      subtitle: 'QR & barcode scan',
                      showProBadge: !_isPremium,
                      onTap: () {
                        if (context.canPop()) context.pop();
                        context.push('/food/barcode');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      context: context,
                      icon: CupertinoIcons.drop_fill,
                      color: AppColors.sky,
                      title: context.tr('food_quick_water'),
                      subtitle: '+250 ml glass',
                      onTap: () async {
                        await sl<HomeRepository>().logWater(ml: 250);
                        if (context.mounted) {
                          if (context.canPop()) context.pop();
                          BloomiToast.show(
                            context,
                            message: 'Logged 250 ml of water! Stay refreshed.',
                            icon: CupertinoIcons.drop_fill,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _buildActionTile(
                      context: context,
                      icon: CupertinoIcons.square_pencil,
                      color: AppColors.butter,
                      title: context.tr('food_quick_custom'),
                      subtitle: 'Add custom recipe',
                      showProBadge: !_isPremium,
                      onTap: () {
                        if (context.canPop()) context.pop();
                        context.push('/food/custom');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool showProBadge = false,
  }) {
    final isDark = context.isDarkMode;
    return Material(
      color: color.withAlpha(isDark ? 60 : 50),
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? color.withAlpha(180) : color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: context.appInk, size: 22),
                  ),
                  if (showProBadge) const ProBadgePill(),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.appInk,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: context.appSlate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
