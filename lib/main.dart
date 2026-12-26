import 'dart:async';
import 'dart:ui';
import 'package:bloomi/app/app.dart';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloomi/features/food/domain/repositories/food_repository.dart';
import 'package:bloomi/services/billing/promo_remote_config_service.dart';
import 'package:bloomi/services/notifications/legacy_notification_cleanup_service.dart';
import 'package:bloomi/services/notifications/reminder_notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting(null, null);
  } catch (_) {}

  try {
    await Firebase.initializeApp();
    await PromoRemoteConfigService.instance.init();
  } catch (e) {
    debugPrint('Firebase initialization skipped/failed: $e');
  }

  // Global Flutter error handling to catch unhandled framework errors and prevent silent freezes
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Bloomi FlutterError: ${details.exceptionAsString()}');
  };

  // Global platform error handling for asynchronous exceptions
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Bloomi PlatformDispatcher Error: $error\n$stack');
    return true; // handled
  };

  // Ensure status bar text and icons are always crisp and dark on light theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  await setupServiceLocator();

  // Cancel reminders scheduled by older app versions without requesting permission.
  try {
    await NotificationCleanupService().cancelPreviouslyScheduledNotifications();
  } catch (e) {
    debugPrint('Legacy notification cleanup failed: $e');
  }

  // Re-apply user-enabled water, food, and workout reminders without prompting.
  try {
    await sl<ReminderNotificationService>().syncAllSchedules();
  } catch (e) {
    debugPrint('Reminder notification sync failed: $e');
  }

  // Pre-seed offline food items in SQLite in background
  unawaited(
    sl<FoodRepository>().ensureSeeded().catchError((Object e) {
      debugPrint('Background food seed error: $e');
      return 0;
    }),
  );

  // Check auth session asynchronously
  final authBloc = sl<AuthBloc>();
  authBloc.add(const AuthCheckSessionRequested());

  runApp(const BloomiApp());
}
