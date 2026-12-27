import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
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
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.appInk,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenSide,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BloomiPastelHeroBanner(
                title: 'Quick Log',
                subtitle: context.tr('home_quick_log_hint'),
                imageAsset: 'assets/images/home_hero_bloomi.jpg',
                icon: CupertinoIcons.sparkles,
              ),
              const SizedBox(height: AppSpacing.lg),

              const BloomiSectionHeader(
                title: 'Log Nutrition & Habits',
                icon: CupertinoIcons.plus_circle_fill,
              ),
              const SizedBox(height: AppSpacing.sm),

              // Grid of 2x2 pastel actions matching HomeVitalMiniCard vibe
              Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      context: context,
                      icon: CupertinoIcons.search,
                      bgLight: const Color(0xFFE5F8F3),
                      bgDark: const Color(0xFF13332E),
                      accentLight: const Color(0xFF0D9488),
                      accentDark: const Color(0xFF2DD4BF),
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
                      bgLight: const Color(0xFFFFF0E4),
                      bgDark: const Color(0xFF352014),
                      accentLight: const Color(0xFFEA580C),
                      accentDark: const Color(0xFFFB923C),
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
                      bgLight: const Color(0xFFE3F3FD),
                      bgDark: const Color(0xFF142B3A),
                      accentLight: const Color(0xFF0284C7),
                      accentDark: const Color(0xFF38BDF8),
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
                      bgLight: const Color(0xFFF1ECFF),
                      bgDark: const Color(0xFF241C3D),
                      accentLight: const Color(0xFF7C3AED),
                      accentDark: const Color(0xFFA78BFA),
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
              const SizedBox(height: AppSpacing.lg),

              const BloomiSectionHeader(
                title: 'More Tracking',
                icon: CupertinoIcons.flame_fill,
                accentLight: Color(0xFFEA580C),
                accentDark: Color(0xFFFB923C),
              ),
              const SizedBox(height: AppSpacing.sm),
              BloomiGroupedCard(
                children: [
                  BloomiSettingRow(
                    icon: Icons.fitness_center_rounded,
                    accentLight: const Color(0xFFEA580C),
                    accentDark: const Color(0xFFFB923C),
                    title: 'Log a Workout',
                    subtitle: 'Track exercise duration & burned calories',
                    showDivider: true,
                    onTap: () {
                      if (context.canPop()) context.pop();
                      context.push(_isPremium ? '/health/workout' : '/settings/premium');
                    },
                  ),
                  BloomiSettingRow(
                    icon: CupertinoIcons.gauge,
                    accentLight: const Color(0xFF0D9488),
                    accentDark: const Color(0xFF2DD4BF),
                    title: 'Log Body Values',
                    subtitle: 'Weight, waist, hip, BP & glucose',
                    onTap: () {
                      if (context.canPop()) context.pop();
                      context.push(_isPremium ? '/health/manual-body' : '/settings/premium');
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required Color bgLight,
    required Color bgDark,
    required Color accentLight,
    required Color accentDark,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool showProBadge = false,
  }) {
    final isDark = context.isDarkMode;
    final bg = isDark ? bgDark : bgLight;
    final accent = isDark ? accentDark : accentLight;
    final badgeBg = isDark ? accent.withAlpha(45) : Colors.white;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accent.withAlpha(isDark ? 60 : 42),
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withAlpha(isDark ? 20 : 14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withAlpha(isDark ? 35 : 22),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: accent, size: 20),
                  ),
                  if (showProBadge) const ProBadgePill(),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: context.appInk,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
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
