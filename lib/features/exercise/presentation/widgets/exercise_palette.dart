import 'package:bloomi/core/constants/app_colors.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

class ExerciseCategoryStyle {
  const ExerciseCategoryStyle({
    required this.bgLight,
    required this.bgDark,
    required this.accentLight,
    required this.accentDark,
    required this.icon,
  });

  final Color bgLight;
  final Color bgDark;
  final Color accentLight;
  final Color accentDark;
  final IconData icon;

  Color bg(BuildContext context) => context.isDarkMode ? bgDark : bgLight;
  Color accent(BuildContext context) =>
      context.isDarkMode ? accentDark : accentLight;
}

ExerciseCategoryStyle styleForCategory(String categoryId, String colorToken) {
  switch (categoryId) {
    case 'warm_up':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFFFF8E1),
        bgDark: Color(0xFF302814),
        accentLight: Color(0xFFD97706),
        accentDark: Color(0xFFFBBF24),
        icon: CupertinoIcons.sun_max_fill,
      );
    case 'full_body':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFFFEFE6),
        bgDark: Color(0xFF332119),
        accentLight: Color(0xFFEA580C),
        accentDark: Color(0xFFFB923C),
        icon: CupertinoIcons.flame_fill,
      );
    case 'cardio':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFFFF0E4),
        bgDark: Color(0xFF352014),
        accentLight: Color(0xFFE67700),
        accentDark: Color(0xFFFFA94D),
        icon: CupertinoIcons.bolt_fill,
      );
    case 'upper_body':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFE3F3FD),
        bgDark: Color(0xFF142B3A),
        accentLight: Color(0xFF0284C7),
        accentDark: Color(0xFF38BDF8),
        icon: CupertinoIcons.arrow_up_circle_fill,
      );
    case 'lower_body':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFE5F8F3),
        bgDark: Color(0xFF13332E),
        accentLight: Color(0xFF0D9488),
        accentDark: Color(0xFF2DD4BF),
        icon: CupertinoIcons.arrow_down_circle_fill,
      );
    case 'core':
    case 'core_abs':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFF1ECFF),
        bgDark: Color(0xFF241C3D),
        accentLight: Color(0xFF7C3AED),
        accentDark: Color(0xFFA78BFA),
        icon: CupertinoIcons.shield_fill,
      );
    case 'back_posture':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFF5EEFF),
        bgDark: Color(0xFF261D3A),
        accentLight: Color(0xFF9333EA),
        accentDark: Color(0xFFC084FC),
        icon: CupertinoIcons.person_fill,
      );
    case 'office_desk':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFFFF8E1),
        bgDark: Color(0xFF312814),
        accentLight: Color(0xFFB45309),
        accentDark: Color(0xFFFCD34D),
        icon: CupertinoIcons.briefcase_fill,
      );
    case 'balance_mobility':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFFFF0E4),
        bgDark: Color(0xFF342218),
        accentLight: Color(0xFFEA580C),
        accentDark: Color(0xFFFB923C),
        icon: CupertinoIcons.compass_fill,
      );
    case 'yoga':
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFE8F9F2),
        bgDark: Color(0xFF142E28),
        accentLight: Color(0xFF059669),
        accentDark: Color(0xFF34D399),
        icon: CupertinoIcons.sparkles,
      );
    case 'stretching':
    default:
      return const ExerciseCategoryStyle(
        bgLight: Color(0xFFECF6FD),
        bgDark: Color(0xFF152836),
        accentLight: Color(0xFF0369A1),
        accentDark: Color(0xFF7DD3FC),
        icon: CupertinoIcons.wind,
      );
  }
}

String formatMinutesLabel(double totalSeconds) {
  final mins = (totalSeconds / 60.0).ceil();
  return mins <= 1 ? '1' : '$mins';
}
