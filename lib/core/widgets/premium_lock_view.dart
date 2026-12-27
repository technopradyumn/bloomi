import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

class PremiumLockView extends StatelessWidget {
  const PremiumLockView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.benefits,
    required this.onUnlock,
    this.buttonLabel = 'Unlock with Premium 👑',
    this.scrollable = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<(IconData, String)> benefits;
  final VoidCallback onUnlock;
  final String buttonLabel;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            boxShadow: context.appCardShadow,
            border: Border.all(
              color: context.appSoftOrange.withAlpha(
                context.isDarkMode ? 100 : 70,
              ),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.appSoftOrange.withAlpha(
                    context.isDarkMode ? 40 : 25,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.appSoftOrange.withAlpha(
                      context.isDarkMode ? 140 : 100,
                    ),
                    width: 2,
                  ),
                ),
                child: Icon(icon, color: context.appSoftOrange, size: 40),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.star_circle_fill,
                    color: context.appSoftOrange,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Bloomi Premium Feature',
                    style: TextStyle(
                      fontFamily: 'Baloo 2',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: context.appSoftOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: context.appInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  color: context.appSlate,
                ),
              ),
              if (benefits.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: context.appBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.appBorderColor),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < benefits.length; i++) ...[
                        if (i > 0) const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              benefits[i].$1,
                              size: 16,
                              color: context.isDarkMode
                                  ? AppColors.darkMint
                                  : AppColors.mintDark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                benefits[i].$2,
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.appInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: PillButton(
                  label: buttonLabel,
                  variant: PillButtonVariant.primary,
                  onPressed: onUnlock,
                ),
              ),
            ],
          ),
        );

    if (!scrollable) {
      return card;
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: card,
      ),
    );
  }
}

class ProBadgePill extends StatelessWidget {
  const ProBadgePill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: context.appSoftOrange,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.star_circle_fill,
            size: 11,
            color: context.appBackground,
          ),
          const SizedBox(width: 2),
          Text(
            'PRO',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: context.appBackground,
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumLockedTile extends StatelessWidget {
  const PremiumLockedTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon = CupertinoIcons.lock_fill,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        boxShadow: context.appCardShadow,
        border: Border.all(color: AppColors.softOrange, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.softOrange.withAlpha(30),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.softOrange,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: context.appInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const ProBadgePill(),
                        ],
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.appSlate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  color: context.appSlate,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
