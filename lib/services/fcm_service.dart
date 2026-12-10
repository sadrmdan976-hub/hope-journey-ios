/// Firebase Cloud Messaging is intentionally disabled in version 1.5.
///
/// The app currently uses local notifications while it is running. Background
/// push requires a Firebase project, a server-side token endpoint and an FCM
/// sender on the Python backend. The existing server.py has no push-token
/// endpoint, so nothing is called from here yet.
///
/// To enable later:
///   1. Add firebase_core and firebase_messaging in pubspec.yaml.
///   2. Put google-services.json in android/app/ and GoogleService-Info.plist
///      in ios/Runner/.
///   3. Uncomment the implementation below and call
///      FcmService.initializeIfConfigured() from main().
///   4. Add the token upload endpoint on the server (see docs/FIREBASE_SETUP.md).
///
/// Example (kept commented so the current build has no Firebase dependency):
///
/// import 'package:firebase_core/firebase_core.dart';
/// import 'package:firebase_messaging/firebase_messaging.dart';
///
/// class FcmService {
///   `static Future<void> initializeIfConfigured() async {`
///     await Firebase.initializeApp();
///     final messaging = FirebaseMessaging.instance;
///     await messaging.requestPermission(alert: true, badge: true, sound: true);
///     final token = await messaging.getToken();
///     // Send `token` to POST /api/patient/push-token once the server adds it.
///     FirebaseMessaging.onMessage.listen((message) {
///       // Show a local notification with NotificationService.
///     });
///   }
/// }
class FcmService {
  static const bool enabled = false;

  static Future<void> initializeIfConfigured() async {
    // No-op until google-services.json and the Firebase dependencies exist.
    return;
  }
}
