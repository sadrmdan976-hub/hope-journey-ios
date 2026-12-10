import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';
import 'report_models.dart';

class AdminApiException implements Exception {
  const AdminApiException(this.message, {this.statusCode, this.kind = 'api'});

  final String message;
  final int? statusCode;
  final String kind;

  bool get isAuth => kind == 'auth' || statusCode == 401;
  bool get isForbidden => statusCode == 403 || statusCode == 409;

  @override
  String toString() => message;
}

class AdminLoginResult {
  const AdminLoginResult({required this.mustChange});

  final bool mustChange;
}

/// Small JSON client for the existing owner API. It keeps the two cookies the
/// backend needs (`hj_admin` gateway cookie and `hope_admin_session`) and the
/// CSRF token returned by the login/session endpoints.
class AdminApiClient {
  AdminApiClient({
    required this.config,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 25),
  }) : _http = httpClient ?? http.Client();

  final AdminConfig config;
  final Duration timeout;
  final http.Client _http;
  final Map<String, String> _cookies = {};
  String _csrf = '';

  String get csrf => _csrf;
  String get cookieHeader =>
      _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': 'ar',
    };
    if (_cookies.isNotEmpty) headers['Cookie'] = cookieHeader;
    if (_csrf.isNotEmpty) headers['X-CSRF-Token'] = _csrf;
    return headers;
  }

  void adoptSession(StoredAdminSession session) {
    _cookies.clear();
    for (final part in session.cookie.split(';')) {
      final trimmed = part.trim();
      final index = trimmed.indexOf('=');
      if (index > 0) {
        _cookies[trimmed.substring(0, index)] = trimmed.substring(index + 1);
      }
    }
    _csrf = session.csrf;
  }

  StoredAdminSession get session =>
      StoredAdminSession(cookie: cookieHeader, csrf: _csrf);

  void clearSession() {
    _cookies.clear();
    _csrf = '';
  }

  Uri _uri(String path) => Uri.parse('${config.baseUrl}$path');

  void _captureCookies(http.Response response) {
    final raw = response.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    final pattern = RegExp(r'(?:^|,\s*)([A-Za-z0-9_.\-]+)=([^;,]*)');
    for (final match in pattern.allMatches(raw)) {
      final name = match.group(1)!;
      final value = match.group(2)!;
      if (value.isEmpty) {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool followRedirects = true,
    bool authenticate = true,
  }) async {
    final request = http.Request(method, _uri(path))
      ..followRedirects = followRedirects
      ..headers.addAll(_headers);
    if (authenticate && _csrf.isNotEmpty && method != 'GET') {
      request.headers['X-CSRF-Token'] = _csrf;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request).timeout(timeout);
    } on TimeoutException {
      throw const AdminApiException(
        'انتهت مهلة الاتصال بالخادم. تحقّق من الإنترنت وحاول مرة أخرى.',
        kind: 'network',
      );
    } catch (_) {
      throw const AdminApiException(
        'تعذّر الوصول إلى الخادم. تحقّق من الاتصال ثم أعد المحاولة.',
        kind: 'network',
      );
    }
    final bytes = await streamed.stream.toBytes();
    final response = http.Response.bytes(
      bytes,
      streamed.statusCode,
      headers: streamed.headers.map((k, v) => MapEntry(k, v)),
      request: request,
    );
    _captureCookies(response);
    return response;
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  Never _fail(http.Response response) {
    final data = _decode(response);
    final message = asText(data['error']).trim();
    final status = response.statusCode;
    if (status == 401) {
      throw AdminApiException(
        message.isEmpty ? 'انتهت جلسة الإدارة. سجّل الدخول من جديد.' : message,
        statusCode: status,
        kind: 'auth',
      );
    }
    if (status == 403 || status == 409) {
      throw AdminApiException(
        message.isEmpty ? 'الطلب غير مسموح في هذه الجلسة.' : message,
        statusCode: status,
        kind: 'auth',
      );
    }
    throw AdminApiException(
      message.isEmpty ? 'تعذّر تنفيذ الطلب (${response.statusCode}).' : message,
      statusCode: status,
    );
  }

  Map<String, dynamic> _ok(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _decode(response);
    }
    _fail(response);
  }

  /// Plants the tunnel gateway cookie. Over the public tunnel this call is
  /// required before the PIN login; on a loopback connection it is harmless.
  Future<void> enter() async {
    if (config.entryToken.trim().isEmpty) {
      throw const AdminApiException(
        'رمز ربط جهاز المالك غير محفوظ. أعد إعداده من شاشة الربط.',
        kind: 'auth',
      );
    }
    final response = await _send(
      'GET',
      '/admin/enter?token=${Uri.encodeQueryComponent(config.entryToken)}',
      followRedirects: false,
      authenticate: false,
    );
    if (response.statusCode == 403) {
      throw const AdminApiException(
        'رمز ربط جهاز المالك غير صحيح أو منتهي. راجع إعداد المالك.',
        statusCode: 403,
        kind: 'auth',
      );
    }
    if (response.statusCode >= 400) _fail(response);
  }

  Future<AdminLoginResult> login(String pin) async {
    final response = await _send(
      'POST',
      '/api/admin/login',
      body: {'pin': pin},
      authenticate: false,
    );
    final data = _ok(response);
    _csrf = asText(data['csrfToken']);
    if (_csrf.isEmpty) {
      throw const AdminApiException(
        'استجاب الخادم دون جلسة صالحة. أعد المحاولة.',
        kind: 'auth',
      );
    }
    return AdminLoginResult(mustChange: asBool(data['mustChange']));
  }

  /// Revalidates a session restored from the keychain. Returns the CSRF token
  /// when the server still accepts the cookie.
  Future<bool> restore() async {
    if (_cookies.isEmpty) return false;
    final response = await _send('GET', '/api/admin/session');
    if (response.statusCode == 403) return false;
    if (response.statusCode >= 400) return false;
    final data = _decode(response);
    if (asBool(data['authenticated'])) {
      final token = asText(data['csrfToken']);
      if (token.isNotEmpty) _csrf = token;
      return _csrf.isNotEmpty;
    }
    return false;
  }

  Future<String> changePin(
    String currentPin,
    String newPin,
    String confirmPin,
  ) async {
    final response = await _send(
      'POST',
      '/api/admin/password',
      body: {
        'currentPin': currentPin,
        'newPin': newPin,
        'confirmPin': confirmPin,
      },
    );
    final data = _ok(response);
    final token = asText(data['csrfToken']);
    if (token.isNotEmpty) _csrf = token;
    return _csrf;
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/admin/logout', body: const {});
    } catch (_) {
      // A dead session still logs out locally.
    } finally {
      clearSession();
    }
  }

  Future<AdminOverview> overview() async {
    final response = await _send('GET', '/api/admin/overview');
    return AdminOverview.fromJson(_ok(response));
  }

  Future<List<AdminRequest>> requests({String? query}) async {
    // The overview is the existing consolidated admin feed. Reports have a
    // separate endpoint; the mobile shell filters this list locally.
    final overview = await this.overview();
    return overview.requests;
  }

  Future<NotificationFeed> notifications() async {
    final response = await _send('GET', '/api/notifications?as=admin');
    return NotificationFeed.fromJson(_ok(response));
  }

  Future<int> markNotificationsRead({int? id}) async {
    final response = await _send(
      'POST',
      '/api/notifications/read',
      body: id == null ? {'as': 'admin', 'all': true} : {'as': 'admin', 'id': id},
    );
    return asInt(_ok(response)['unread']);
  }

  Future<List<ChatThread>> chatThreads() async {
    final response = await _send('GET', '/api/admin/chat/threads');
    return asMapList(_ok(response)['threads']).map(ChatThread.fromJson).toList();
  }

  Future<ChatMessagesPage> chatMessages(
    ChatThread thread, {
    int after = 0,
  }) async {
    final response = await _send(
      'GET',
      '/api/admin/chat/messages?role=${thread.role}&owner=${thread.ownerId}&after=$after',
    );
    return ChatMessagesPage.fromJson(_ok(response));
  }

  Future<ChatMessage> sendChatMessage(ChatThread thread, String body) async {
    final response = await _send(
      'POST',
      '/api/admin/chat/send',
      body: {'role': thread.role, 'owner': thread.ownerId, 'body': body},
    );
    return ChatMessage.fromJson(asMap(_ok(response)['message']));
  }

  Future<int> markChatRead(ChatThread thread, int upto) async {
    final response = await _send(
      'POST',
      '/api/admin/chat/read',
      body: {'role': thread.role, 'owner': thread.ownerId, 'upto': upto},
    );
    return asInt(_ok(response)['unread']);
  }

  Future<List<CaseSummary>> cases({String? query}) async {
    final suffix = (query == null || query.trim().isEmpty)
        ? ''
        : '?q=${Uri.encodeQueryComponent(query.trim())}';
    final response = await _send('GET', '/api/admin/cases$suffix');
    return asMapList(_ok(response)['cases']).map(CaseSummary.fromJson).toList();
  }

  Future<CaseDetail> caseDetail(int id) async {
    final response = await _send('GET', '/api/admin/case?id=$id');
    return CaseDetail.fromJson(_ok(response));
  }

  Future<void> reviewDocument(
    int documentId,
    String status, {
    String reason = '',
  }) async {
    final response = await _send(
      'POST',
      '/api/documents/review',
      body: {'documentId': documentId, 'status': status, 'reason': reason},
    );
    _ok(response);
  }

  Future<void> setRequestStatus(String id, String status) async {
    final response = await _send(
      'POST',
      '/api/admin/status',
      body: {'id': id, 'status': status},
    );
    _ok(response);
  }

  Future<void> referRequest(String id, int userId, String note) async {
    final response = await _send(
      'POST',
      '/api/admin/refer',
      body: {'id': id, 'userId': userId, 'note': note},
    );
    _ok(response);
  }

  Future<void> partnerAction(int id, String action, {String note = ''}) async {
    final response = await _send(
      'POST',
      '/api/admin/partner-request',
      body: {'id': id, 'action': action, 'note': note},
    );
    _ok(response);
  }

  Future<void> createUser({
    required String role,
    required String name,
    required String username,
    required String password,
    String org = '',
    String city = '',
    String phone = '',
    String email = '',
  }) async {
    final response = await _send(
      'POST',
      '/api/admin/users',
      body: {
        'role': role,
        'name': name,
        'username': username,
        'password': password,
        'org': org,
        'city': city,
        'phone': phone,
        'email': email,
      },
    );
    _ok(response);
  }

  Future<void> setUserStatus(int id, String status) async {
    final response = await _send(
      'POST',
      '/api/admin/users/status',
      body: {'id': id, 'status': status},
    );
    _ok(response);
  }

  Future<void> setUserPassword(int id, String password) async {
    final response = await _send(
      'POST',
      '/api/admin/users/password',
      body: {'id': id, 'password': password},
    );
    _ok(response);
  }

  Future<void> setPatientPassword(int patientId, String newPassword) async {
    final response = await _send(
      'POST',
      '/api/admin/patients/password',
      body: {'patientId': patientId, 'newPassword': newPassword},
    );
    _ok(response);
  }

  Future<Donation> createDonation({
    int? donorUserId,
    required String donorName,
    String donorPhone = '',
    String requestId = '',
    required String amount,
    required String donatedAt,
    required String supportingDocument,
    String notes = '',
  }) async {
    final response = await _send(
      'POST',
      '/api/admin/donations',
      body: {
        'donorUserId': ?donorUserId,
        'donorName': donorName,
        'donorPhone': donorPhone,
        'requestId': requestId,
        'amount': amount,
        'method': 'cash',
        'donatedAt': donatedAt,
        'supportingDocument': supportingDocument,
        'notes': notes,
      },
    );
    return Donation.fromJson(asMap(_ok(response)['donation']));
  }

  Future<void> cancelDonation(int id, String reason) async {
    final response = await _send(
      'POST',
      '/api/admin/donations/cancel',
      body: {'id': id, 'reason': reason},
    );
    _ok(response);
  }

  Future<void> donationReceipt(int id, String action, {String reason = ''}) async {
    final response = await _send(
      'POST',
      '/api/admin/donations/receipt',
      body: {'id': id, 'action': action, 'reason': reason},
    );
    _ok(response);
  }

  Future<void> updateNeed({
    required String requestId,
    required String title,
    required String description,
    required String target,
    required bool published,
  }) async {
    final response = await _send(
      'POST',
      '/api/admin/needs',
      body: {
        'id': requestId,
        'title': title,
        'description': description,
        'target': target,
        'published': published,
      },
    );
    _ok(response);
  }

  Future<FinancePayload> finance({int? year}) async {
    final suffix = year == null ? '' : '?year=$year';
    final response = await _send('GET', '/api/admin/finance$suffix');
    return FinancePayload.fromJson(_ok(response));
  }

  Future<IntelligencePayload> intelligence({int months = 6}) async {
    final response = await _send('GET', '/api/admin/intelligence?months=$months');
    return IntelligencePayload.fromJson(_ok(response));
  }

  Future<ReportPayload> requestReport({
    String from = '',
    String to = '',
    String kind = '',
    String status = '',
    String priority = '',
    String provider = '',
    String query = '',
  }) async {
    final params = <String, String>{
      if (from.isNotEmpty) 'from': from,
      if (to.isNotEmpty) 'to': to,
      if (kind.isNotEmpty) 'kind': kind,
      if (status.isNotEmpty) 'status': status,
      if (priority.isNotEmpty) 'priority': priority,
      if (provider.isNotEmpty) 'provider': provider,
      if (query.isNotEmpty) 'q': query,
    };
    final suffix = params.isEmpty
        ? ''
        : '?${params.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final response = await _send('GET', '/api/admin/reports/requests$suffix');
    return ReportPayload.fromJson(_ok(response));
  }
}
