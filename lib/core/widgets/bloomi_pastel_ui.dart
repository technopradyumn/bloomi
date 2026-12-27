import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shared Home-screen-matched pastel UI components so Food Diary, Workout,
/// Quick Log, Health, Profile, and Settings all share one cohesive vibe.

class BloomiPastelHeroBanner extends StatelessWidget {
  const BloomiPastelHeroBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageAsset,
    this.icon,
    this.accentLight = const Color(0xFF059669),
    this.accentDark = const Color(0xFF34D399),
    this.bgTopLight = const Color(0xFFEAF7F2),
    this.bgBottomLight = const Color(0xFFECF6FD),
    this.bgTopDark = const Color(0xFF152924),
    this.bgBottomDark = const Color(0xFF182430),
    this.trailing,
  });

  final String title;
  final String subtitle;
  final String? imageAsset;
  final IconData? icon;
  final Color accentLight;
  final Color accentDark;
  final Color bgTopLight;
  final Color bgBottomLight;
  final Color bgTopDark;
  final Color bgBottomDark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? accentDark : accentLight;
    final topColor = isDark ? bgTopDark : bgTopLight;
    final bottomColor = isDark ? bgBottomDark : bgBottomLight;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withAlpha(isDark ? 65 : 85),
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isDark
                  ? accent.withAlpha(42)
                  : Colors.white.withAlpha(225),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accent.withAlpha(isDark ? 70 : 60),
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withAlpha(isDark ? 28 : 20),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: imageAsset != null
                ? Image.asset(
                    imageAsset!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      icon ?? Icons.eco_rounded,
                      color: accent,
                      size: 24,
                    ),
                  )
                : Icon(
                    icon ?? Icons.eco_rounded,
                    color: accent,
                    size: 24,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 17.5,
                    height: 1.1,
                    color: context.appInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: context.appSlate,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class BloomiSectionHeader extends StatelessWidget {
  const BloomiSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.accentLight = const Color(0xFF0D9488),
    this.accentDark = const Color(0xFF2DD4BF),
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final IconData? icon;
  final Color accentLight;
  final Color accentDark;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? accentDark : accentLight;

    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: accent.withAlpha(isDark ? 45 : 28),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: accent),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 17.5,
              color: context.appInk,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withAlpha(isDark ? 38 : 22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 11,
                    color: accent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class BloomiIconBadge extends StatelessWidget {
  const BloomiIconBadge({
    super.key,
    required this.icon,
    required this.accent,
    this.size = 40,
    this.iconSize = 19,
    this.borderRadius = 13,
  });

  final IconData icon;
  final Color accent;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark
            ? accent.withAlpha(42)
            : Color.alphaBlend(accent.withAlpha(24), Colors.white),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: accent.withAlpha(isDark ? 65 : 42),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withAlpha(isDark ? 24 : 18),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, size: iconSize, color: accent),
    );
  }
}

class BloomiGroupedCard extends StatelessWidget {
  const BloomiGroupedCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
    this.borderColor,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor ?? context.appBorderColor),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class BloomiSettingRow extends StatelessWidget {
  const BloomiSettingRow({
    super.key,
    required this.icon,
    required this.accentLight,
    required this.accentDark,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = false,
  });

  final IconData icon;
  final Color accentLight;
  final Color accentDark;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final accent = context.isDarkMode ? accentDark : accentLight;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Row(
              children: [
                BloomiIconBadge(
                  icon: icon,
                  accent: accent,
                  size: 40,
                  iconSize: 19,
                  borderRadius: 13,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: context.appInk,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.appSlate,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: context.appSlate,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 66,
            endIndent: 16,
            color: context.appBorderColor.withAlpha(170),
          ),
      ],
    );
  }
}
