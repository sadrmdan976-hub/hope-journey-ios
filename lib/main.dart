import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/app_state.dart';
import 'services/fcm_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final app = AppState();
  NotificationService.instance.onTap = app.handleNotificationPayload;

  try {
    await NotificationService.instance.init();
  } catch (_) {
    // Notifications stay unavailable if the platform refuses initialization.
  }

  // No-op in 1.5; see docs/FIREBASE_SETUP.md and services/fcm_service.dart.
  try {
    await FcmService.initializeIfConfigured();
  } catch (_) {}

  runApp(HopeApp(app: app));
}
