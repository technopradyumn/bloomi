import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkHelper {
  static Future<bool> hasInternet() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty ||
          (results.contains(ConnectivityResult.none) && results.length == 1)) {
        return false;
      }
      final lookup = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 4));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
