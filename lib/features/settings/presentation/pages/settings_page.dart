import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.arrow_left, color: context.appInk),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Text(
          context.tr('settings'),
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 24,
            color: context.appInk,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          4,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          // Home-matched pastel header banner
          const BloomiPastelHeroBanner(
            title: 'Personalize Bloomi',
            subtitle: 'Theme, reminders, connected devices & wellness goals.',
            icon: CupertinoIcons.slider_horizontal_3,
          ),
          const SizedBox(height: AppSpacing.lg),

          // 1. Preferences & App Appearance
          BloomiSectionHeader(
            title: context.tr('preferences_habits'),
            icon: CupertinoIcons.paintbrush_fill,
            accentLight: const Color(0xFF0D9488),
            accentDark: const Color(0xFF2DD4BF),
          ),
          const SizedBox(height: AppSpacing.sm),
          BloomiGroupedCard(
            children: [
              BloomiSettingRow(
                icon: CupertinoIcons.paintbrush_fill,
                accentLight: const Color(0xFF0D9488),
                accentDark: const Color(0xFF2DD4BF),
                title: context.tr('appearance_theme'),
                subtitle: context.tr('appearance_theme_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/theme'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.bell_fill,
                accentLight: const Color(0xFF0284C7),
                accentDark: const Color(0xFF38BDF8),
                title: 'Notifications',
                subtitle: 'Water, food & workout reminders',
                showDivider: true,
                onTap: () => context.push('/settings/notifications'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.shield_fill,
                accentLight: const Color(0xFF059669),
                accentDark: const Color(0xFF34D399),
                title: context.tr('permissions'),
                subtitle: context.tr('permissions_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/permissions'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.chart_bar_fill,
                accentLight: const Color(0xFFEA580C),
                accentDark: const Color(0xFFFB923C),
                title: context.tr('units_of_measurement'),
                subtitle: context.tr('units_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/units'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.globe,
                accentLight: const Color(0xFF0284C7),
                accentDark: const Color(0xFF38BDF8),
                title: context.tr('app_language'),
                subtitle: context.tr('language_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/language'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.square_grid_2x2_fill,
                accentLight: const Color(0xFFD97706),
                accentDark: const Color(0xFFFBBF24),
                title: context.tr('home_screen_widgets'),
                subtitle: context.tr('widgets_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/widgets'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.radiowaves_right,
                accentLight: const Color(0xFF7C3AED),
                accentDark: const Color(0xFFA78BFA),
                title: context.tr('wear_os_watch_app'),
                subtitle: context.tr('wear_os_sub'),
                onTap: () => context.push('/settings/wear-os'),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // 2. Goals, Wellness & Insights
          BloomiSectionHeader(
            title: context.tr('goals_wellness'),
            icon: CupertinoIcons.scope,
            accentLight: const Color(0xFF059669),
            accentDark: const Color(0xFF34D399),
          ),
          const SizedBox(height: AppSpacing.sm),
          BloomiGroupedCard(
            children: [
              BloomiSettingRow(
                icon: CupertinoIcons.scope,
                accentLight: const Color(0xFF059669),
                accentDark: const Color(0xFF34D399),
                title: context.tr('nutrition_targets'),
                subtitle: context.tr('nutrition_targets_sub'),
                showDivider: true,
                onTap: () => context.push('/plan/goals'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.calendar,
                accentLight: const Color(0xFF0284C7),
                accentDark: const Color(0xFF38BDF8),
                title: context.tr('weekly_recap'),
                subtitle: context.tr('weekly_recap_sub'),
                showDivider: true,
                onTap: () => context.push('/insights/weekly-report'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.rosette,
                accentLight: const Color(0xFFD97706),
                accentDark: const Color(0xFFFBBF24),
                title: context.tr('streaks_milestones'),
                subtitle: context.tr('streaks_sub'),
                onTap: () => context.push('/insights/streaks'),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Connected Devices & Ecosystem
          BloomiSectionHeader(
            title: context.tr('connected_devices'),
            icon: CupertinoIcons.device_desktop,
            accentLight: const Color(0xFF7C3AED),
            accentDark: const Color(0xFFA78BFA),
          ),
          const SizedBox(height: AppSpacing.sm),
          BloomiGroupedCard(
            children: [
              BloomiSettingRow(
                icon: CupertinoIcons.device_desktop,
                accentLight: const Color(0xFF7C3AED),
                accentDark: const Color(0xFFA78BFA),
                title: context.tr('devices_hub'),
                subtitle: context.tr('devices_hub_sub'),
                showDivider: true,
                onTap: () => context.push('/health/devices'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.sun_max_fill,
                accentLight: const Color(0xFF0284C7),
                accentDark: const Color(0xFF38BDF8),
                title: context.tr('surroundings_weather'),
                subtitle: context.tr('surroundings_sub'),
                showDivider: true,
                onTap: () => context.push('/surroundings'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.star_fill,
                accentLight: const Color(0xFFEA580C),
                accentDark: const Color(0xFFFB923C),
                title: context.tr('bloomi_pro'),
                subtitle: context.tr('bloomi_pro_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/premium'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.creditcard_fill,
                accentLight: const Color(0xFF0D9488),
                accentDark: const Color(0xFF2DD4BF),
                title: 'Manage Subscription',
                subtitle: 'View, change, or cancel on Google Play',
                onTap: () async {
                  final uri = Uri.parse(
                    'https://play.google.com/store/account/subscriptions?package=com.bloomi.app.bloomi',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // 4. About & Legal
          BloomiSectionHeader(
            title: context.tr('about_security'),
            icon: CupertinoIcons.info_circle_fill,
            accentLight: const Color(0xFF64748B),
            accentDark: const Color(0xFF94A3B8),
          ),
          const SizedBox(height: AppSpacing.sm),
          BloomiGroupedCard(
            children: [
              BloomiSettingRow(
                icon: CupertinoIcons.info_circle_fill,
                accentLight: const Color(0xFF7C3AED),
                accentDark: const Color(0xFFA78BFA),
                title: context.tr('about_bloomi'),
                subtitle: context.tr('about_bloomi_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/about'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.shield_slash_fill,
                accentLight: const Color(0xFF059669),
                accentDark: const Color(0xFF34D399),
                title: context.tr('privacy_policy'),
                subtitle: context.tr('privacy_policy_sub'),
                showDivider: true,
                onTap: () => context.push('/settings/privacy-policy'),
              ),
              BloomiSettingRow(
                icon: CupertinoIcons.doc_text_fill,
                accentLight: const Color(0xFF0284C7),
                accentDark: const Color(0xFF38BDF8),
                title: context.tr('terms_conditions'),
                subtitle: context.tr('terms_conditions_sub'),
                onTap: () => context.push('/settings/terms'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
