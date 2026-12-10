import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hope_admin/api/admin_api.dart';
import 'package:hope_admin/config.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _config = AdminConfig(
  baseUrl: 'https://admin.example',
  entryToken: 'entry-token',
);

http.Response _json(Object body, {int status = 200, Map<String, String>? headers}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json', ...?headers},
  );
}

void main() {
  test('login stores the session cookie and CSRF token', () async {
    late http.Request loginRequest;
    late http.Request overviewRequest;
    final client = AdminApiClient(
      config: _config,
      httpClient: MockClient((request) async {
        if (request.url.path == '/admin/enter') {
          return http.Response('', 302);
        }
        if (request.url.path == '/api/admin/login') {
          loginRequest = request;
          return _json(
            {'csrfToken': 'csrf-1', 'mustChange': false},
            headers: {'set-cookie': 'hope_admin_session=sess-1; Path=/; HttpOnly'},
          );
        }
        if (request.url.path == '/api/admin/overview') {
          overviewRequest = request;
          return _json({
            'stats': {'patients': 12, 'today': 3, 'pending': 2, 'urgent': 1, 'chatUnread': 4},
            'requests': [
              {
                'id': 'r1',
                'kind': 'appointment',
                'status': 'pending',
                'createdAt': '2026-12-10T08:00:00',
                'patient': 'سارة',
                'phone': '0910000000',
                'service': 'أشعة',
                'date': '2026-12-12',
              },
            ],
            'patients': [
              {
                'id': 7,
                'name': 'سارة',
                'phone': '0910000000',
                'total': 2,
                'hasPassword': true,
              },
            ],
            'unreadNotifications': 5,
          });
        }
        return _json({'error': 'not found'}, status: 404);
      }),
    );

    await client.enter();
    final result = await client.login('12345678');
    expect(result.mustChange, isFalse);
    expect(loginRequest.headers['X-CSRF-Token'], isNull);
    expect(loginRequest.body, contains('"pin":"12345678"'));

    final overview = await client.overview();
    expect(overviewRequest.headers['Cookie'], contains('hope_admin_session=sess-1'));
    expect(overview.stats.patients, 12);
    expect(overview.patients.single.id, 7);
    expect(overview.requests.single.statusLabel, 'قيد المراجعة');
    expect(overview.unreadNotifications, 5);
    expect(client.csrf, 'csrf-1');
  });

  test('write requests carry the CSRF header and JSON body', () async {
    late http.Request writeRequest;
    final client = AdminApiClient(
      config: _config,
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/admin/login') {
          return _json(
            {'csrfToken': 'csrf-2'},
            headers: {'set-cookie': 'hope_admin_session=sess-2; Path=/'},
          );
        }
        if (request.url.path == '/api/admin/status') {
          writeRequest = request;
          return _json({'ok': true});
        }
        return _json({}, status: 200);
      }),
    );

    await client.login('12345678');
    await client.setRequestStatus('r1', 'confirmed');

    expect(writeRequest.method, 'POST');
    expect(writeRequest.headers['X-CSRF-Token'], 'csrf-2');
    expect(jsonDecode(writeRequest.body), {'id': 'r1', 'status': 'confirmed'});
  });

  test('an expired session surfaces as an auth error', () async {
    final client = AdminApiClient(
      config: _config,
      httpClient: MockClient((request) async {
        return _json({'error': 'انتهت الجلسة'}, status: 401);
      }),
    );

    await expectLater(
      client.overview(),
      throwsA(
        isA<AdminApiException>()
            .having((e) => e.isAuth, 'isAuth', isTrue)
            .having((e) => e.message, 'message', contains('انتهت الجلسة')),
      ),
    );
  });

  test('chat threads and case details are decoded', () async {
    final client = AdminApiClient(
      config: _config,
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/admin/chat/threads') {
          return _json({
            'threads': [
              {
                'role': 'patient',
                'ownerId': 7,
                'name': 'سارة',
                'lastBody': 'شكرًا',
                'unread': 2,
                'userTyping': true,
              },
            ],
          });
        }
        if (request.url.path == '/api/admin/case') {
          return _json({
            'case': {
              'id': 4,
              'patientId': 7,
              'caseNumber': 'HJ-4',
              'reviewStatus': 'pending',
            },
            'patient': {'id': 7, 'name': 'سارة', 'city': 'طرابلس'},
            'documents': [
              {'id': 9, 'caseId': 4, 'originalName': 'تقرير.pdf', 'category': 'medical', 'status': 'verified'},
            ],
          });
        }
        return _json({});
      }),
    );

    final threads = await client.chatThreads();
    expect(threads.single.key, 'patient:7');
    expect(threads.single.unread, 2);
    expect(threads.single.userTyping, isTrue);

    final detail = await client.caseDetail(4);
    expect(detail.summary.patientName, 'سارة');
    expect(detail.summary.documentCount, 1);
    expect(detail.summary.verifiedCount, 1);
    expect(detail.documents.single.name, 'تقرير.pdf');
  });
}
