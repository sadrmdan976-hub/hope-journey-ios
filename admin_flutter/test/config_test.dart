import 'package:flutter_test/flutter_test.dart';
import 'package:hope_admin/config.dart';

void main() {
  test('normalizes a bare HTTPS host', () {
    expect(normalizeBaseUrl(' example.com '), 'https://example.com');
    expect(normalizeBaseUrl('https://example.com/'), 'https://example.com');
    expect(
      normalizeBaseUrl('https://example.com:8443'),
      'https://example.com:8443',
    );
  });

  test('rejects plain HTTP, paths and query strings', () {
    expect(normalizeBaseUrl('http://example.com'), isNull);
    expect(normalizeBaseUrl('https://example.com/admin'), isNull);
    expect(normalizeBaseUrl('https://example.com/?x=1'), isNull);
    expect(normalizeBaseUrl(''), isNull);
  });

  test('builds the gateway entry URI with an encoded token', () {
    const config = AdminConfig(
      baseUrl: 'https://example.com',
      entryToken: 'abc 123&x',
    );
    expect(config.ready, isTrue);
    expect(
      config.entryUri.toString(),
      'https://example.com/admin/enter?token=abc+123%26x',
    );
  });

  test('only allows navigation inside the configured HTTPS origin', () {
    const base = 'https://example.com';
    expect(
      isAllowedAdminUrl(Uri.parse('https://example.com/admin/'), base),
      isTrue,
    );
    expect(
      isAllowedAdminUrl(Uri.parse('https://evil.example/admin'), base),
      isFalse,
    );
    expect(
      isAllowedAdminUrl(Uri.parse('http://example.com/admin/'), base),
      isFalse,
    );
    expect(isAllowedAdminUrl(Uri.parse('about:blank'), base), isTrue);
  });

  test('configuration without a token is not ready', () {
    const config = AdminConfig(baseUrl: 'https://example.com', entryToken: '');
    expect(config.ready, isFalse);
  });
}
