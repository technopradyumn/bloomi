import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

class PromoCodeRule {
  final String productId;
  final String offerId;

  const PromoCodeRule({required this.productId, required this.offerId});
}

class PromoRemoteConfigService {
  PromoRemoteConfigService._();
  static final PromoRemoteConfigService instance = PromoRemoteConfigService._();

  static const String _paramKey = 'promo_codes_json';
  bool _initialized = false;

  Future<void> init() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(minutes: 5),
        ),
      );
      await remoteConfig.setDefaults(const {_paramKey: '{}'});
      _initialized = true;
      try {
        await remoteConfig.fetchAndActivate();
      } catch (_) {
        // Uses cached/default values if offline at startup
      }
    } catch (_) {}
  }

  Future<PromoCodeRule?> validateCode(String input) async {
    final normalized = input.trim().toUpperCase();
    if (normalized.isEmpty) return null;
    if (Firebase.apps.isEmpty) return null;

    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      if (!_initialized) {
        await init();
      }
      try {
        await remoteConfig.fetchAndActivate();
      } catch (_) {}

      final rawJson = remoteConfig.getString(_paramKey);
      return parseRuleFromJson(rawJson, normalized);
    } catch (_) {
      return null;
    }
  }

  static PromoCodeRule? parseRuleFromJson(String rawJson, String input) {
    final normalized = input.trim().toUpperCase();
    if (normalized.isEmpty || rawJson.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;

      for (final entry in decoded.entries) {
        if (entry.key.trim().toUpperCase() == normalized &&
            entry.value is Map<String, dynamic>) {
          final map = entry.value as Map<String, dynamic>;
          final productId = map['productId'] as String?;
          final offerId = map['offerId'] as String?;
          if (productId != null &&
              productId.isNotEmpty &&
              offerId != null &&
              offerId.isNotEmpty) {
            return PromoCodeRule(productId: productId, offerId: offerId);
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
