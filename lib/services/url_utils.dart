/// Backend baked into the app. Owners can change it from the hidden gesture
/// without rebuilding; the value is stored in the platform secure storage.
const String kDefaultBaseUrl = 'https://wide-now-piano-bars.trycloudflare.com';

/// Normalizes an owner-entered platform address.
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
