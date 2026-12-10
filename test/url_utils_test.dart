import 'package:flutter_test/flutter_test.dart';
import 'package:hope_journey_patient/services/url_utils.dart';

void main() {
  test('default backend points at the current tunnel', () {
    expect(kDefaultBaseUrl, 'https://wide-now-piano-bars.trycloudflare.com');
    expect(normalizeBase(kDefaultBaseUrl), kDefaultBaseUrl);
  });

  test('stable short link resolves to the tunnel backend', () {
    expect(normalizeBase('https://sadrmdan976-hub.github.io/hj/'), kDefaultBaseUrl);
    expect(normalizeBase('https://sadrmdan976-hub.github.io/hj'), kDefaultBaseUrl);
    expect(normalizeBase('sadrmdan976-hub.github.io/hj/'), kDefaultBaseUrl);
  });

  test('normalizeBase keeps https for public hosts', () {
    expect(normalizeBase('hope.example.com'), 'https://hope.example.com');
    expect(normalizeBase('https://hope.example.com/site/'), 'https://hope.example.com');
  });

  test('normalizeBase uses http for private hosts', () {
    expect(normalizeBase('192.168.1.103:8090'), 'http://192.168.1.103:8090');
    expect(normalizeBase('http://127.0.0.1:8765/'), 'http://127.0.0.1:8765');
    expect(normalizeBase('10.0.2.2:8090'), 'http://10.0.2.2:8090');
  });

  test('normalizeBase rejects garbage', () {
    expect(normalizeBase(''), isNull);
    expect(normalizeBase('ftp://example.com'), isNull);
  });

  test('sameHost compares hosts but ignores paths and ports', () {
    expect(
      sameHost('https://a.example.com', 'https://a.example.com/site/'),
      isTrue,
    );
    expect(sameHost('https://a.example.com', 'https://b.example.com'), isFalse);
    expect(sameHost('http://127.0.0.1:8765', 'http://127.0.0.1:9000'), isTrue);
  });

  test('extractSessionCookie reads hope_patient_session', () {
    expect(
      extractSessionCookie('hope_patient_session=abc123; Path=/; HttpOnly; Secure'),
      'hope_patient_session=abc123',
    );
    expect(extractSessionCookie('other=1'), isNull);
    expect(extractSessionCookie(null), isNull);
  });
}
