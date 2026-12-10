import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/patient.dart';
import 'url_utils.dart';

class ApiException implements Exception {
  final String message;
  final int status;

  ApiException(this.message, [this.status = 0]);

  bool get unauthorized => status == 401 || status == 403;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _http = client ?? http.Client(),
        baseUrl = baseUrl ?? '';

  final http.Client _http;
  String baseUrl;
  String? cookie;
  String? csrfToken;

  Uri _uri(String path) {
    final base =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$base$path');
  }

  Map<String, String> _headers({bool json = true, bool withAuth = true}) {
    final h = <String, String>{
      'Accept': 'application/json',
      'User-Agent': 'HopeJourney-Flutter/1.7',
    };
    if (json) h['Content-Type'] = 'application/json; charset=utf-8';
    if (withAuth) {
      if (cookie != null && cookie!.isNotEmpty) h['Cookie'] = cookie!;
      if (csrfToken != null && csrfToken!.isNotEmpty && !json) {
        h['X-CSRF-Token'] = csrfToken!;
      }
    }
    return h;
  }

  Map<String, String> _mutationHeaders() {
    final h = _headers(json: true);
    if (cookie != null && cookie!.isNotEmpty) h['Cookie'] = cookie!;
    if (csrfToken != null && csrfToken!.isNotEmpty) h['X-CSRF-Token'] = csrfToken!;
    return h;
  }

  Future<Map<String, dynamic>> _decode(http.Response res) async {
    Map<String, dynamic> data = <String, dynamic>{};
    if (res.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = (data['error'] ?? data['message'] ?? 'تعذّر إتمام العملية').toString();
      throw ApiException(msg, res.statusCode);
    }
    return data;
  }

  Future<Map<String, dynamic>> getJson(String path, {Duration? timeout}) async {
    final res = await _http
        .get(_uri(path), headers: _headers())
        .timeout(timeout ?? const Duration(seconds: 25));
    return _decode(res);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
    Duration? timeout,
  }) async {
    final res = await _http
        .post(
          _uri(path),
          headers: auth ? _mutationHeaders() : _headers(json: true, withAuth: false),
          body: jsonEncode(body),
        )
        .timeout(timeout ?? const Duration(seconds: 30));
    return _decode(res);
  }

  Future<bool> health(String base) async {
    try {
      final b = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      final res = await _http
          .get(Uri.parse('$b/api/health'), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Patient> login(String phone, String password) async {
    final res = await _http
        .post(
          _uri('/api/patient/login'),
          headers: _headers(json: true, withAuth: false),
          body: jsonEncode({'phone': phone, 'password': password}),
        )
        .timeout(const Duration(seconds: 30));
    final data = await _decode(res);
    return _acceptSession(res, data);
  }

  Future<Patient> register({
    required String name,
    required String phone,
    required String city,
    required String email,
    required String role,
    required String password,
    required bool consent,
    String emailCode = '',
  }) async {
    final res = await _http
        .post(
          _uri('/api/register'),
          headers: _headers(json: true, withAuth: false),
          body: jsonEncode({
            'name': name,
            'phone': phone,
            'city': city,
            'email': email,
            'role': role,
            'password': password,
            'consent': consent,
            if (emailCode.isNotEmpty) 'emailCode': emailCode,
          }),
        )
        .timeout(const Duration(seconds: 30));
    final data = await _decode(res);
    return _acceptSession(res, data);
  }

  Patient _acceptSession(http.Response res, Map<String, dynamic> data) {
    final patientJson = data['patient'];
    if (patientJson is! Map<String, dynamic>) {
      throw ApiException('بيانات الدخول غير صالحة', 401);
    }
    final newCookie = extractSessionCookie(res.headers['set-cookie']);
    if (newCookie == null) {
      throw ApiException('لم تصل جلسة الدخول من الخادم', 500);
    }
    cookie = newCookie;
    csrfToken = (data['csrfToken'] ?? '').toString();
    return Patient.fromJson(patientJson);
  }

  Future<Map<String, dynamic>> emailStatus() =>
      getJson('/api/email/status');

  Future<Map<String, dynamic>> sendEmailCode({
    required String email,
    required String purpose,
    String name = '',
  }) {
    return postJson(
      '/api/email/code',
      {'email': email, 'purpose': purpose, 'name': name},
      auth: false,
    );
  }

  Future<Map<String, dynamic>> forgotPassword(String email) {
    return postJson(
      '/api/patient/password/forgot',
      {'email': email},
      auth: false,
    );
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return postJson(
      '/api/patient/password/reset',
      {'email': email, 'code': code, 'newPassword': newPassword},
      auth: false,
    );
  }

  Future<Map<String, dynamic>> caseFile() => getJson('/api/patient/case');

  Future<Map<String, dynamic>> saveCase(Map<String, dynamic> values) {
    return postJson('/api/patient/case', values);
  }

  Future<Map<String, dynamic>> requests() => getJson('/api/requests');

  Future<Patient> session() async {
    final data = await getJson('/api/patient/session');
    final patientJson = data['patient'];
    if (patientJson is! Map<String, dynamic>) {
      throw ApiException('انتهت الجلسة — سجّل الدخول من جديد', 401);
    }
    csrfToken = (data['csrfToken'] ?? csrfToken ?? '').toString();
    return Patient.fromJson(patientJson);
  }

  Future<void> logout() async {
    try {
      await postJson('/api/patient/logout', <String, dynamic>{});
    } catch (_) {}
    cookie = null;
    csrfToken = null;
  }

  Future<Map<String, dynamic>> uploadDocument({
    required Uint8List bytes,
    required String fileName,
    required String category,
  }) async {
    if (cookie == null) throw ApiException('سجّل الدخول أولًا', 401);
    if (csrfToken == null || csrfToken!.isEmpty) {
      throw ApiException('انتهت الجلسة — سجّل الدخول من جديد', 401);
    }
    if (bytes.isEmpty) throw ApiException('الملف فارغ', 400);
    if (bytes.length > 8 * 1024 * 1024) {
      throw ApiException('حجم الصورة أكبر من 8 ميجابايت', 413);
    }
    final req = http.Request('POST', _uri('/api/documents/upload'));
    req.headers.addAll({
      'Accept': 'application/json',
      'User-Agent': 'HopeJourney-Flutter/1.7',
      'Content-Type': 'image/jpeg',
      'Cookie': cookie!,
      'X-CSRF-Token': csrfToken!,
      'X-File-Name': Uri.encodeComponent(fileName),
      'X-Document-Category': category,
    });
    req.bodyBytes = bytes;
    final streamed = await _http
        .send(req)
        .timeout(const Duration(seconds: 120));
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String city,
    required String role,
  }) {
    return postJson('/api/patient/profile', {
      'name': name,
      'city': city,
      'role': role,
    });
  }

  Future<Map<String, dynamic>> chatMessages({int after = 0}) {
    return getJson('/api/chat/messages?after=$after');
  }

  Future<Map<String, dynamic>> chatState() => getJson('/api/chat/state');

  Future<Map<String, dynamic>> sendChat(String body) {
    return postJson('/api/chat/send', {'body': body});
  }

  Future<Map<String, dynamic>> markChatRead(int upto) {
    return postJson('/api/chat/read', {'upto': upto});
  }

  Future<Map<String, dynamic>> notifications() => getJson('/api/notifications');

  Future<Map<String, dynamic>> markNotificationsRead({int? id, bool all = false}) {
    if (all) return postJson('/api/notifications/read', {'all': true});
    return postJson('/api/notifications/read', {'id': id ?? 0});
  }

  // ------------------------------------------------------------ partner API

  Future<Map<String, dynamic>> partnerLogin(String username, String password) async {
    final res = await _http
        .post(
          _uri('/api/auth/login'),
          headers: _headers(json: true, withAuth: false),
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 30));
    final data = await _decode(res);
    if (data['user'] is! Map<String, dynamic>) {
      throw ApiException('بيانات دخول الشريك غير صالحة', 401);
    }
    final newCookie = extractSessionCookie(res.headers['set-cookie']);
    if (newCookie == null) {
      throw ApiException('لم تصل جلسة الدخول من الخادم', 500);
    }
    cookie = newCookie;
    csrfToken = (data['csrfToken'] ?? '').toString();
    return data;
  }

  Future<Map<String, dynamic>> portalOverview() => getJson('/api/portal/overview');

  Future<Map<String, dynamic>> donorOverview() => getJson('/api/portal/donor');

  Future<Map<String, dynamic>> partnerLogout() async {
    try {
      await postJson('/api/auth/logout', <String, dynamic>{});
    } catch (_) {}
    cookie = null;
    csrfToken = null;
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> savePartnerProfile(Map<String, dynamic> body) {
    return postJson('/api/portal/profile', body);
  }

  Future<Map<String, dynamic>> createService({
    required String title,
    required String category,
    String description = '',
  }) {
    return postJson('/api/portal/services', {
      'title': title,
      'category': category,
      'description': description,
    });
  }

  Future<Map<String, dynamic>> updateService({
    required int id,
    String? title,
    String? category,
    String? description,
    bool? available,
  }) {
    return postJson('/api/portal/services/update', {
      'id': id,
      'title': ?title,
      'category': ?category,
      'description': ?description,
      'available': ?available,
    });
  }

  Future<Map<String, dynamic>> deleteService(int id) {
    return postJson('/api/portal/services/delete', {'id': id});
  }

  Future<Map<String, dynamic>> referralAction(int id, String action) {
    return postJson('/api/portal/referral', {'id': id, 'action': action});
  }

  Future<Map<String, dynamic>> joinPartner(Map<String, dynamic> body) {
    return postJson('/api/public/partner-request', body, auth: false);
  }

  /// Uploads a required document for a pending partner application.
  /// The backend expects the raw file bytes plus identifying headers.
  Future<Map<String, dynamic>> uploadPartnerDocument({
    required String token,
    required String kind,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final request = http.Request('POST', _uri('/api/partner/document'))
      ..headers['X-Application-Token'] = token
      ..headers['X-Document-Kind'] = kind
      ..headers['X-File-Name'] = fileName
      ..headers['Accept'] = 'application/json'
      ..headers['Content-Type'] = 'application/octet-stream'
      ..bodyBytes = bytes;
    final streamed =
        await _http.send(request).timeout(const Duration(seconds: 60));
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  void close() {
    _http.close();
  }
}
