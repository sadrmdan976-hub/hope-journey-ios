import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/patient.dart';
import '../models/partner.dart';
import 'api_client.dart';
import 'notification_intent.dart';
import 'notification_service.dart';
import 'secure_store.dart';
import 'url_utils.dart';

enum AuthStatus { loading, loggedOut, loggedIn }

enum AccountKind { patient, partner }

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
  AccountKind accountKind = AccountKind.patient;
  Patient? patient;
  PartnerUser? partnerUser;
  PartnerProfile? partnerProfile;
  List<String> partnerModules = const [];
  Map<String, dynamic> partnerMeta = const {};
  List<PartnerService> partnerServices = const [];
  List<PartnerReferral> partnerReferrals = const [];
  List<PartnerNeed> partnerNeeds = const [];
  List<PartnerDonation> partnerDonations = const [];
  Map<String, dynamic> partnerStats = const {};
  List<String> partnerServiceCats = const [];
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
  static const String _kAccount = 'account_kind';
  static const String _kNotifLast = 'notif_last_id';
  static const String _kChatAt = 'chat_last_at';
  static const String _kChatUnread = 'chat_last_unread';

  bool get ready => baseUrl.isNotEmpty;

  Future<void> bootstrap() async {
    _prefs = await SharedPreferences.getInstance();
    final storedBase = (await secure.read(_kBase))?.trim() ?? '';
    baseUrl = normalizeBase(storedBase) ?? kDefaultBaseUrl;
    api.baseUrl = baseUrl;
    api.cookie = await secure.read(_kCookie);
    api.csrfToken = await secure.read(_kCsrf);
    accountKind = _prefs?.getString(_kAccount) == 'partner'
        ? AccountKind.partner
        : AccountKind.patient;

    final cookie = api.cookie;
    if (cookie == null || cookie.isEmpty) {
      status = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }
    if (accountKind == AccountKind.partner) {
      await _restorePartner();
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
    accountKind = AccountKind.patient;
    await _saveSession();
    await _prefs?.setString(_kAccount, 'patient');
    status = AuthStatus.loggedIn;
    lastError = null;
    notifyListeners();
    await (permissionRequester?.call() ?? notifications.requestPermissions());
    startPolling();
  }

  // ---------------------------------------------------------------- partner

  static List<String> _moduleKeys(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((m) => '${m['key'] ?? ''}')
        .where((k) => k.isNotEmpty)
        .toList();
  }

  void _applyPartnerUser(Object? value) {
    if (value is Map) {
      partnerUser = PartnerUser.fromJson(value.cast<String, dynamic>());
    }
  }

  Future<void> loginPartner(String username, String password) async {
    api.baseUrl = baseUrl;
    lastError = null;
    final data = await api.partnerLogin(username.trim(), password);
    accountKind = AccountKind.partner;
    _applyPartnerUser(data['user']);
    partnerModules = _moduleKeys(data['modules']);
    await _saveSession();
    await _prefs?.setString(_kAccount, 'partner');
    status = AuthStatus.loggedIn;
    notifyListeners();
    try {
      await loadPartnerOverview(notify: false);
    } catch (_) {
      // Login succeeded; the overview will retry when the partner refreshes.
    }
    notifyListeners();
  }

  /// Submits a public join request for a new association / hospital / donor.
  Future<Map<String, dynamic>> requestPartnerJoin(Map<String, dynamic> body) {
    api.baseUrl = baseUrl;
    return api.joinPartner(body);
  }

  Future<void> _restorePartner() async {
    try {
      await loadPartnerOverview(notify: false);
      status = AuthStatus.loggedIn;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) await _clearSession();
      lastError = e.message;
      status = AuthStatus.loggedOut;
      notifyListeners();
    } catch (_) {
      lastError = 'تعذّر الاتصال بالمنصة. تحقق من الشبكة.';
      status = AuthStatus.loggedOut;
      notifyListeners();
    }
  }

  Future<void> loadPartnerOverview({bool notify = true}) async {
    final base = await api.portalOverview();
    _applyPartnerUser(base['user']);
    partnerModules = _moduleKeys(base['modules']);
    if (base['profile'] is Map) {
      partnerProfile =
          PartnerProfile.fromJson((base['profile'] as Map).cast<String, dynamic>());
    }
    partnerServices = partnerMapList(base['services'])
        .map(PartnerService.fromJson)
        .toList();
    partnerReferrals = partnerMapList(base['referrals'])
        .map(PartnerReferral.fromJson)
        .toList();
    partnerNeeds =
        partnerMapList(base['needs']).map(PartnerNeed.fromJson).toList();
    partnerDonations = const [];
    partnerStats = partnerMap(base['stats']);
    partnerServiceCats = base['serviceCats'] is List
        ? (base['serviceCats'] as List).map((c) => '$c').toList()
        : const [];
    partnerMeta = <String, dynamic>{
      'serverTime': base['serverTime'],
    };
    unreadNotifications =
        partnerInt(base['unreadNotifications'], unreadNotifications);

    if (partnerUser?.isDonor == true) {
      final donor = await api.donorOverview();
      _applyPartnerUser(donor['user'] ?? base['user']);
      if (donor['profile'] is Map) {
        partnerProfile = PartnerProfile.fromJson(
            (donor['profile'] as Map).cast<String, dynamic>());
      }
      partnerNeeds =
          partnerMapList(donor['needs']).map(PartnerNeed.fromJson).toList();
      partnerDonations = partnerMapList(donor['donations'])
          .map(PartnerDonation.fromJson)
          .toList();
      partnerStats = partnerMap(donor['stats']);
      partnerMeta = <String, dynamic>{
        ...partnerMeta,
        'payment': partnerMap(donor['payment']),
      };
    }
    if (notify) notifyListeners();
  }

  Future<void> savePartnerProfile(Map<String, dynamic> values) async {
    final data = await api.savePartnerProfile(values);
    _applyPartnerUser(data['user']);
    if (data['profile'] is Map) {
      partnerProfile =
          PartnerProfile.fromJson((data['profile'] as Map).cast<String, dynamic>());
    }
    notifyListeners();
  }

  Future<void> createPartnerService({
    required String title,
    required String category,
    String description = '',
  }) async {
    await api.createService(
      title: title,
      category: category,
      description: description,
    );
    await loadPartnerOverview();
  }

  Future<void> updatePartnerService({
    required int id,
    String? title,
    String? category,
    String? description,
    bool? available,
  }) async {
    await api.updateService(
      id: id,
      title: title,
      category: category,
      description: description,
      available: available,
    );
    await loadPartnerOverview();
  }

  Future<void> deletePartnerService(int id) async {
    await api.deleteService(id);
    await loadPartnerOverview();
  }

  Future<void> actOnReferral(int id, String action) async {
    await api.referralAction(id, action);
    await loadPartnerOverview();
  }

  Future<void> logout() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (accountKind == AccountKind.partner) {
      await api.partnerLogout();
    } else {
      await api.logout();
    }
    await _clearSession();
    patient = null;
    partnerUser = null;
    partnerProfile = null;
    partnerServices = const [];
    partnerReferrals = const [];
    partnerNeeds = const [];
    partnerDonations = const [];
    partnerStats = const {};
    partnerModules = const [];
    unreadChat = 0;
    unreadNotifications = 0;
    notificationIntent.value = null;
    accountKind = AccountKind.patient;
    await _prefs?.remove(_kAccount);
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
      partnerUser = null;
      partnerProfile = null;
      partnerServices = const [];
      partnerReferrals = const [];
      partnerNeeds = const [];
      partnerDonations = const [];
      partnerStats = const {};
      partnerModules = const [];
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
    if (accountKind == AccountKind.partner) return;
    if (!autoPoll || status != AuthStatus.loggedIn || !_foreground) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 25), (_) => pollNotifications());
    Timer(const Duration(seconds: 2), pollNotifications);
  }

  Future<void> pollNotifications() async {
    if (accountKind == AccountKind.partner) return;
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
    partnerUser = null;
    partnerProfile = null;
    partnerServices = const [];
    partnerReferrals = const [];
    partnerNeeds = const [];
    partnerDonations = const [];
    partnerStats = const {};
    partnerModules = const [];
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
