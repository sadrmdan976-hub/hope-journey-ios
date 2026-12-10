import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Baked-in address of the HOPE JOURNEY server. The owner can replace it from
/// the hidden owner dialog without rebuilding the app.
const String kDefaultAdminBaseUrl =
    'https://wide-now-piano-bars.trycloudflare.com';

const String _kBaseKey = 'hj_admin_base_url_v1';
const String _kEntryKey = 'hj_admin_entry_token_v1';
const String _kCookieKey = 'hj_admin_session_cookie_v1';
const String _kCsrfKey = 'hj_admin_session_csrf_v1';

class AdminConfig {
  const AdminConfig({required this.baseUrl, required this.entryToken});

  final String baseUrl;
  final String entryToken;

  bool get ready => entryToken.trim().isNotEmpty && baseUrl.isNotEmpty;

  /// The gateway URL that plants the tunnel cookie before the PIN gate.
  Uri get entryUri =>
      Uri.parse('$baseUrl/admin/enter')
          .replace(queryParameters: {'token': entryToken});

  AdminConfig copyWith({String? baseUrl, String? entryToken}) => AdminConfig(
    baseUrl: baseUrl ?? this.baseUrl,
    entryToken: entryToken ?? this.entryToken,
  );
}

class StoredAdminSession {
  const StoredAdminSession({required this.cookie, required this.csrf});

  final String cookie;
  final String csrf;

  bool get usable => cookie.isNotEmpty && csrf.isNotEmpty;
}

class AdminStore {
  AdminStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<AdminConfig> load() async {
    String? base;
    String? token;
    try {
      base = await _storage.read(key: _kBaseKey);
      token = await _storage.read(key: _kEntryKey);
    } catch (_) {
      // A locked keychain reads as "not configured"; the setup screen lets the
      // owner retry instead of crashing the app.
    }
    final normalized = normalizeBaseUrl(base ?? '') ?? kDefaultAdminBaseUrl;
    return AdminConfig(baseUrl: normalized, entryToken: (token ?? '').trim());
  }

  Future<void> save(AdminConfig config) async {
    await _storage.write(key: _kBaseKey, value: config.baseUrl);
    await _storage.write(key: _kEntryKey, value: config.entryToken);
  }

  Future<StoredAdminSession?> loadSession() async {
    try {
      final cookie = await _storage.read(key: _kCookieKey);
      final csrf = await _storage.read(key: _kCsrfKey);
      final session = StoredAdminSession(
        cookie: (cookie ?? '').trim(),
        csrf: (csrf ?? '').trim(),
      );
      return session.usable ? session : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(StoredAdminSession session) async {
    await _storage.write(key: _kCookieKey, value: session.cookie);
    await _storage.write(key: _kCsrfKey, value: session.csrf);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _kCookieKey);
    await _storage.delete(key: _kCsrfKey);
  }

  Future<void> clear() async {
    await _storage.delete(key: _kBaseKey);
    await _storage.delete(key: _kEntryKey);
    await clearSession();
  }
}

/// Accepts an HTTPS origin such as `https://host` or `https://host:8443`.
/// Paths, query strings and plain HTTP are rejected.
String? normalizeBaseUrl(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return null;
  if (!value.contains('://')) value = 'https://$value';
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  if (uri.hasQuery || uri.hasFragment) return null;
  final path = uri.path;
  if (path.isNotEmpty && path != '/') return null;
  final port = uri.hasPort ? ':${uri.port}' : '';
  return 'https://${uri.host}$port';
}
