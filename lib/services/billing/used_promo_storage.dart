import 'package:shared_preferences/shared_preferences.dart';

class UsedPromoStorage {
  static const String _key = 'used_promo_codes';

  static Future<bool> hasUsedCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final used = prefs.getStringList(_key) ?? <String>[];
    return used.contains(normalized);
  }

  static Future<void> markCodeUsed(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final used = List<String>.from(prefs.getStringList(_key) ?? <String>[]);
    if (!used.contains(normalized)) {
      used.add(normalized);
      await prefs.setStringList(_key, used);
    }
  }
}
