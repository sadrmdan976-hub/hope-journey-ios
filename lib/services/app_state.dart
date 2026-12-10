import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/patient.dart';
import 'api_client.dart';
import 'notification_intent.dart';
import 'notification_service.dart';
import 'secure_store.dart';
import 'url_utils.dart';

enum AuthStatus { loading, loggedOut, loggedIn }

class AppState extends ChangeNotifier {
  AppState({
    NotificationService? notifications,
    ApiClient? api,
    SecureStore? store,
    this.permissionRequester,
    this.autoPoll = true,
  })  : notifications = notifications ?? NotificationService.instance,
        api = api ?? ApiClient(),
        secure = store ?? FlutterSecureStore();

  final ApiClient api;
  final NotificationService notifications;
  final SecureStore secure;
  final Future<bool> Function()? permissionRequester;
  final bool autoPoll;

  SharedPreferences? _prefs;
  AuthStatus status = AuthStatus.loading;
  Patient? patient;
  String baseUrl = kDefaultBaseUrl;
  String? lastError;
  int unreadNotifications = 0;
  int unreadChat = 0;
  bool chatOpen = false;

  /// A notification tap waiting to be consumed by the shell.
  final ValueNotifier<NotificationIntent?> notificationIntent =
      ValueNotifier<NotificationIntent?>(null);

  Timer? _pollTimer;
  bool _polling = false;
  bool _foreground = true;

  static const String _kBase = 'server_base_url';
  static const String _kCookie = 'session_cookie';
  static const String _kCsrf = 'csrf_token';
  static const String _kNotifLast = 'notif_last_id';
  static const String _kChatAt = 'chat_last_at';
  static const String _kChatUnread = 'chat_last_unread';

  bool get ready => baseUrl.isNotEmpty;

  Future<void> bootstrap() async {
    _prefs = await SharedPreferences.getInstance();
    baseUrl = (await secure.read(_kBase))?.trim() ?? '';
    if (baseUrl.isEmpty) baseUrl = kDefaultBaseUrl;
    api.baseUrl = baseUrl;
    api.cookie = await secure.read(_kCookie);
    api.csrfToken = await secure.read(_kCsrf);

    final cookie = api.cookie;
    if (cookie == null || cookie.isEmpty) {
      status = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }
    try {
      patient = await api.session();
      await _saveSession();
      status = AuthStatus.loggedIn;
      notifyListeners();
      startPolling();
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _clearSession();
      } else {
        lastError = e.message;
      }
      status = AuthStatus.loggedOut;
      notifyListeners();
    } catch (_) {
      lastError = 'تعذّر الاتصال بالمنصة. تحقق من الشبكة.';
      status = AuthStatus.loggedOut;
      notifyListeners();
    }
  }

  Future<void> login(String phone, String password) async {
    api.baseUrl = baseUrl;
    lastError = null;
    final p = await api.login(phone.trim(), password);
    await _completeAuth(p);
  }

  Future<void> register({
    required String name,
    required String phone,
    required String city,
    required String email,
    required String role,
    required String password,
    required bool consent,
    String emailCode = '',
  }) async {
    api.baseUrl = baseUrl;
    lastError = null;
    final p = await api.register(
      name: name,
      phone: phone,
      city: city,
      email: email,
      role: role,
      password: password,
      consent: consent,
      emailCode: emailCode,
    );
    await _completeAuth(p);
  }

  Future<void> _completeAuth(Patient p) async {
    patient = p;
    await _saveSession();
    status = AuthStatus.loggedIn;
    lastError = null;
    notifyListeners();
    await (permissionRequester?.call() ?? notifications.requestPermissions());
    startPolling();
  }

  Future<void> logout() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    await api.logout();
    await _clearSession();
    patient = null;
    unreadChat = 0;
    unreadNotifications = 0;
    notificationIntent.value = null;
    status = AuthStatus.loggedOut;
    notifyListeners();
  }

  /// Owner-only: changes the backend address and stores it securely.
  Future<bool> setServer(String raw) async {
    final norm = normalizeBase(raw);
    if (norm == null) {
      lastError = 'عنوان غير صالح — مثال: https://example.trycloudflare.com';
      notifyListeners();
      return false;
    }
    final ok = await api.health(norm);
    if (!ok) {
      lastError = 'تعذّر الوصول إلى المنصة على هذا العنوان.';
      notifyListeners();
      return false;
    }
    final hostChanged = baseUrl.isNotEmpty && !sameHost(baseUrl, norm);
    if (hostChanged) {
      _pollTimer?.cancel();
      _pollTimer = null;
      await _clearSession();
      patient = null;
      unreadChat = 0;
      unreadNotifications = 0;
      status = AuthStatus.loggedOut;
    }
    baseUrl = norm;
    api.baseUrl = norm;
    await secure.write(_kBase, norm);
    lastError = null;
    notifyListeners();
    return true;
  }

  Future<void> saveProfile({
    required String name,
    required String city,
    required String role,
  }) async {
    final data = await api.updateProfile(name: name, city: city, role: role);
    final p = data['patient'];
    if (p is Map<String, dynamic>) {
      patient = Patient.fromJson(p);
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> loadCase() => api.caseFile();

  Future<Map<String, dynamic>> saveCase(Map<String, dynamic> values) async {
    final data = await api.saveCase(values);
    notifyListeners();
    return data;
  }

  Future<void> markNotificationRead({int? id, bool all = false}) async {
    try {
      final data = await api.markNotificationsRead(id: id, all: all);
      unreadNotifications = (data['unread'] as num?)?.toInt() ?? unreadNotifications;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) await _expireSession();
      rethrow;
    }
  }

  void openNotification(NotificationIntent? intent) {
    if (intent != null) notificationIntent.value = intent;
  }

  void handleNotificationPayload(String? payload) {
    openNotification(decodeNotificationPayload(payload));
  }

  Future<void> refreshPatient() async {
    try {
      patient = await api.session();
      await _saveSession();
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) await _expireSession();
    }
  }

  Future<void> markChatRead(int upto) async {
    if (upto <= 0) return;
    try {
      final data = await api.markChatRead(upto);
      unreadChat = (data['unread'] as num?)?.toInt() ?? 0;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) await _expireSession();
    }
  }

  Future<void> refreshUnread() async {
    if (status != AuthStatus.loggedIn) return;
    await pollNotifications();
  }

  Future<void> handleUnauthorized() => _expireSession();

  void setForeground(bool value) {
    _foreground = value;
    if (_foreground) {
      if (status == AuthStatus.loggedIn) {
        startPolling();
        pollNotifications();
      }
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (!autoPoll || status != AuthStatus.loggedIn || !_foreground) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 25), (_) => pollNotifications());
    Timer(const Duration(seconds: 2), pollNotifications);
  }

  Future<void> pollNotifications() async {
    if (status != AuthStatus.loggedIn || _polling) return;
    _polling = true;
    try {
      final chat = await api.chatState();
      final notif = await api.notifications();

      unreadChat = (chat['unread'] as num?)?.toInt() ?? unreadChat;
      unreadNotifications = (notif['unread'] as num?)?.toInt() ?? unreadNotifications;
      notifyListeners();

      final prefs = _prefs;
      if (prefs != null) {
        final chatPrimed = prefs.containsKey(_kChatAt);
        final body = (chat['lastBody'] ?? '').toString();
        final at = (chat['lastAt'] ?? '').toString();
        final sender = (chat['lastSender'] ?? '').toString();
        final lastAt = prefs.getString(_kChatAt) ?? '';
        final lastUnread = prefs.getInt(_kChatUnread) ?? 0;
        final hasNew = at.isNotEmpty && (at != lastAt || unreadChat > lastUnread);
        if (chatPrimed && hasNew && unreadChat > 0 && sender == 'admin' && !chatOpen) {
          await notifications.showChat(
            id: 9001,
            title: 'رسالة من الإدارة المركزية',
            body: body.length > 180 ? '${body.substring(0, 179)}…' : body,
            refId: (chat['lastId'] ?? '').toString(),
          );
        }
        await prefs.setString(_kChatAt, at);
        await prefs.setInt(_kChatUnread, unreadChat);

        final notifPrimed = prefs.containsKey(_kNotifLast);
        final list = notif['notifications'];
        if (list is List) {
          var lastId = prefs.getInt(_kNotifLast) ?? 0;
          var maxId = lastId;
          final fresh = <Map<String, dynamic>>[];
          for (final raw in list) {
            if (raw is! Map) continue;
            final item = Map<String, dynamic>.from(raw);
            final id = (item['id'] as num?)?.toInt() ?? 0;
            if (id > maxId) maxId = id;
            if (id > lastId && item['read'] != true) fresh.add(item);
          }
          if (notifPrimed && fresh.isNotEmpty) {
            fresh.sort((a, b) => ((a['id'] as num?)?.toInt() ?? 0)
                .compareTo((b['id'] as num?)?.toInt() ?? 0));
            final start = fresh.length > 2 ? fresh.length - 2 : 0;
            for (var i = start; i < fresh.length; i++) {
              final item = fresh[i];
              final id = (item['id'] as num?)?.toInt() ?? 0;
              await notifications.showUpdate(
                id: 9200 + (id % 100),
                title: (item['title'] ?? 'تحديث جديد').toString(),
                body: (item['body'] ?? '').toString(),
                intent: NotificationIntent.fromNotification(item),
              );
            }
          }
          if (maxId > lastId) await prefs.setInt(_kNotifLast, maxId);
        }
      }
    } on ApiException catch (e) {
      if (e.unauthorized) await _expireSession();
    } catch (_) {
      // Offline: keep the current data and retry on the next tick.
    } finally {
      _polling = false;
    }
  }

  Future<void> _expireSession() async {
    _pollTimer?.cancel();
    await _clearSession();
    patient = null;
    unreadChat = 0;
    unreadNotifications = 0;
    status = AuthStatus.loggedOut;
    notifyListeners();
  }

  Future<void> _saveSession() async {
    if (api.cookie != null) await secure.write(_kCookie, api.cookie!);
    if (api.csrfToken != null) await secure.write(_kCsrf, api.csrfToken!);
  }

  Future<void> _clearSession() async {
    api.cookie = null;
    api.csrfToken = null;
    await secure.delete(_kCookie);
    await secure.delete(_kCsrf);
    await _prefs?.remove(_kChatAt);
    await _prefs?.remove(_kChatUnread);
    await _prefs?.remove(_kNotifLast);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    notificationIntent.dispose();
    api.close();
    super.dispose();
  }
}
