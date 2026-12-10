import 'package:http/http.dart' as http;

const String kStableUrl = 'https://sadrmdan976-hub.github.io/hj/';

/// Normalizes a user-entered platform address.
/// Local/private addresses default to http://, public hosts to https://.
String? normalizeBase(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  final scheme = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.\-]*)://').firstMatch(s);
  if (scheme != null) {
    final name = scheme.group(1)!.toLowerCase();
    if (name != 'http' && name != 'https') return null;
  } else {
    final first = s.split('/').first;
    final host = first.split(':').first.toLowerCase();
    final isLocal = host == 'localhost' ||
        host == '10.0.2.2' ||
        host.startsWith('127.') ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host);
    s = '${isLocal ? 'http' : 'https'}://$s';
  }
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  if (path.endsWith('/site')) {
    path = path.substring(0, path.length - 5);
  }
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.scheme}://${uri.host}$port$path';
}

bool looksStable(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.host.isEmpty) return false;
  return uri.host.toLowerCase().endsWith('.github.io') && uri.path.contains('/hj');
}

bool sameHost(String a, String b) {
  try {
    return Uri.parse(a).host.toLowerCase() == Uri.parse(b).host.toLowerCase();
  } catch (_) {
    return false;
  }
}

String? extractSessionCookie(String? setCookie) {
  if (setCookie == null || setCookie.isEmpty) return null;
  final match = RegExp(r'hope_patient_session=([^;,\s]+)').firstMatch(setCookie);
  if (match == null) return null;
  return 'hope_patient_session=${match.group(1)}';
}

/// Resolves the public GitHub Pages short link to the current tunnel origin.
/// The stable page redirects with location.replace("https://host/site/").
Future<String?> resolveStableUrl({http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final res = await c
        .get(Uri.parse(kStableUrl), headers: {'User-Agent': 'HopeJourney-Flutter/1.5'})
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return null;
    final body = res.body;
    final js = RegExp(r'''location\.replace\(\s*["']([^"']+)["']''', caseSensitive: false)
        .firstMatch(body);
    final meta = RegExp(
      r'''http-equiv=["']refresh["'][^>]*content=["'][^"']*url=([^"'>\s]+)''',
      caseSensitive: false,
    ).firstMatch(body);
    final raw = js?.group(1) ?? meta?.group(1);
    if (raw == null) return null;
    return normalizeBase(raw);
  } catch (_) {
    return null;
  } finally {
    if (client == null) c.close();
  }
}
