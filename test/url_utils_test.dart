import 'package:flutter_test/flutter_test.dart';
import 'package:hope_journey_patient/services/url_utils.dart';

void main() {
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

  test('extractSessionCookie reads hope_patient_session', () {
    expect(
      extractSessionCookie('hope_patient_session=abc123; Path=/; HttpOnly; Secure'),
      'hope_patient_session=abc123',
    );
    expect(extractSessionCookie('other=1'), isNull);
    expect(extractSessionCookie(null), isNull);
  });

  test('looksStable only accepts the GitHub Pages short link', () {
    expect(looksStable('https://sadrmdan976-hub.github.io/hj/'), isTrue);
    expect(looksStable('https://example.com/hj/'), isFalse);
  });
}
