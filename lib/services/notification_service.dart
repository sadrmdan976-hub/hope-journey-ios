import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'notification_intent.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  static const String chatChannelId = 'hope_chat';
  static const String updatesChannelId = 'hope_updates';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Called when the patient taps a notification (foreground, background or
  /// cold start). The payload is decoded by [AppState.handleNotificationPayload].
  void Function(String? payload)? onTap;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@drawable/ic_stat_hope');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: darwin, macOS: darwin);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) => onTap?.call(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      final payload = launch?.notificationResponse?.payload;
      if (payload != null) {
        // Delay until the first frame so the callback can update AppState.
        Future<void>(() => onTap?.call(payload));
      }
    }
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        chatChannelId,
        'دردشة الإدارة',
        description: 'رسائل الإدارة المركزية في رحلة أمل',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        updatesChannelId,
        'تحديثات الطلبات والمستندات',
        description: 'حالة الطلبات والمستندات والإشعارات العامة',
        importance: Importance.defaultImportance,
      ),
    );
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidOk = await android?.requestNotificationsPermission();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosOk = await ios?.requestPermissions(alert: true, badge: true, sound: true);
    return androidOk ?? iosOk ?? false;
  }

  Future<bool> areEnabled() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return true;
  }

  Future<void> showChat({
    required int id,
    required String title,
    required String body,
    String refId = '',
  }) {
    return _show(
      id,
      title,
      body,
      chatChannelId,
      high: true,
      intent: NotificationIntent(NotificationTarget.chat, refId: refId),
    );
  }

  Future<void> showUpdate({
    required int id,
    required String title,
    required String body,
    NotificationIntent? intent,
  }) {
    return _show(
      id,
      title,
      body,
      updatesChannelId,
      high: false,
      intent: intent ?? const NotificationIntent(NotificationTarget.notifications),
    );
  }

  Future<void> _show(
    int id,
    String title,
    String body,
    String channelId, {
    required bool high,
    required NotificationIntent intent,
  }) async {
    if (!_initialized) await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        high ? 'دردشة الإدارة' : 'تحديثات الطلبات والمستندات',
        channelDescription: high ? 'رسائل الإدارة المركزية' : 'تحديثات المنصة',
        importance: high ? Importance.high : Importance.defaultImportance,
        priority: high ? Priority.high : Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: encodeNotificationPayload(intent),
    );
  }
}
