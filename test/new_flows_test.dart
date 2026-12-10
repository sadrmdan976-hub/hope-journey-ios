import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hope_journey_patient/screens/notifications_screen.dart';
import 'package:hope_journey_patient/services/api_client.dart';
import 'package:hope_journey_patient/services/app_state.dart';
import 'package:hope_journey_patient/services/notification_intent.dart';
import 'package:hope_journey_patient/services/secure_store.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

Map<String, dynamic> patientJson({String name = 'مريم'}) => {
      'id': 7,
      'name': name,
      'phone': '0910000000',
      'city': 'طرابلس',
      'role': 'مريض',
      'email': 'maryam@example.com',
      'createdAt': '2026-12-10T09:00:00',
    };

/// UTF-8 JSON response (the default http.Response constructor is latin1).
http.Response jsonResponse(
  Object body,
  int status, {
  Map<String, String>? headers,
}) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      ...?headers,
    },
  );
}

void main() {
  test('sign-up sends validated fields and stores the session', () async {
    late Map<String, dynamic> sent;
    final client = MockClient((req) async {
      expect(req.method, 'POST');
      expect(req.url.path, '/api/register');
      sent = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
      return jsonResponse(
        {'patient': patientJson(), 'csrfToken': 'csrf-1'},
        200,
        headers: {'set-cookie': 'hope_patient_session=sess-1; Path=/; HttpOnly'},
      );
    });
    final store = MemorySecureStore();
    final app = AppState(
      api: ApiClient(client: client, baseUrl: 'https://hope.test'),
      store: store,
      autoPoll: false,
      permissionRequester: () async => true,
    );

    await app.register(
      name: 'مريم',
      phone: '0910000000',
      city: 'طرابلس',
      email: 'maryam@example.com',
      role: 'مريض',
      password: 'strong-pass',
      consent: true,
      emailCode: '123456',
    );

    expect(sent['name'], 'مريم');
    expect(sent['emailCode'], '123456');
    expect(sent['consent'], isTrue);
    expect(app.status, AuthStatus.loggedIn);
    expect(app.patient?.id, 7);
    expect(store.values['session_cookie'], 'hope_patient_session=sess-1');
    expect(store.values['csrf_token'], 'csrf-1');
  });

  test('sign-up surfaces backend validation errors', () async {
    final client = MockClient((req) async {
      return jsonResponse({'error': 'رقم الهاتف مستخدم بالفعل'}, 409);
    });
    final app = AppState(
      api: ApiClient(client: client, baseUrl: 'https://hope.test'),
      store: MemorySecureStore(),
      autoPoll: false,
      permissionRequester: () async => true,
    );

    await expectLater(
      app.register(
        name: 'مريم',
        phone: '0910000000',
        city: '',
        email: 'maryam@example.com',
        role: 'مريض',
        password: 'strong-pass',
        consent: true,
      ),
      throwsA(isA<ApiException>().having(
          (e) => e.message, 'message', 'رقم الهاتف مستخدم بالفعل')),
    );
    expect(app.status, isNot(AuthStatus.loggedIn));
    expect(app.patient, isNull);
  });

  test('forgot-password and reset call the public backend endpoints', () async {
    final paths = <String>[];
    final bodies = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      paths.add(req.url.path);
      bodies.add(Map<String, dynamic>.from(jsonDecode(req.body) as Map));
      return jsonResponse({'ok': true, 'message': 'تم'}, 200);
    });
    final api = ApiClient(client: client, baseUrl: 'https://hope.test');

    await api.forgotPassword('maryam@example.com');
    await api.resetPassword(
      email: 'maryam@example.com',
      code: '654321',
      newPassword: 'new-pass-1',
    );

    expect(paths, [
      '/api/patient/password/forgot',
      '/api/patient/password/reset',
    ]);
    expect(bodies[0]['email'], 'maryam@example.com');
    expect(bodies[1]['code'], '654321');
    expect(bodies[1]['newPassword'], 'new-pass-1');
  });

  test('reset rejects an invalid code with the server message', () async {
    final client = MockClient((req) async {
      return jsonResponse({'error': 'الكود غير صحيح أو منتهي'}, 400);
    });
    final api = ApiClient(client: client, baseUrl: 'https://hope.test');

    await expectLater(
      api.resetPassword(
          email: 'maryam@example.com', code: '000000', newPassword: 'new-pass-1'),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'الكود غير صحيح أو منتهي')),
    );
  });

  test('patient case save posts camelCase fields and returns saved case',
      () async {
    late Map<String, dynamic> sent;
    final client = MockClient((req) async {
      expect(req.url.path, '/api/patient/case');
      sent = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
      return jsonResponse(
        {
          'case': {
            ...patientJson(),
            'caseNumber': 'HJ-CASE-7',
            'reviewStatus': 'pending',
            'cancerType': 'breast',
            'familyCount': 4,
            'sharingConsent': true,
          },
          'documents': [],
        },
        200,
      );
    });
    final app = AppState(
      api: ApiClient(client: client, baseUrl: 'https://hope.test'),
      store: MemorySecureStore(),
      autoPoll: false,
      permissionRequester: () async => true,
    );

    final data = await app.saveCase({
      'birthDate': '1985-04-01',
      'gender': 'أنثى',
      'familyCount': 4,
      'cancerType': 'breast',
      'emergencyPhone': '+218910000000',
      'sharingConsent': true,
    });

    expect(sent['birthDate'], '1985-04-01');
    expect(sent['familyCount'], 4);
    expect(sent['emergencyPhone'], '+218910000000');
    expect(data['case']['caseNumber'], 'HJ-CASE-7');
  });

  test('profile edit updates the patient model', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/api/patient/profile');
      return jsonResponse({'patient': patientJson(name: 'مريم أحمد')}, 200);
    });
    final app = AppState(
      api: ApiClient(client: client, baseUrl: 'https://hope.test'),
      store: MemorySecureStore(),
      autoPoll: false,
      permissionRequester: () async => true,
    );

    await app.saveProfile(name: 'مريم أحمد', city: 'بنغازي', role: 'مريض');
    expect(app.patient?.name, 'مريم أحمد');
  });

  test('notification payloads round-trip with their target', () {
    const intent =
        NotificationIntent(NotificationTarget.requests, refId: 'HJ-REQ-9');
    final decoded = decodeNotificationPayload(encodeNotificationPayload(intent));
    expect(decoded?.target, NotificationTarget.requests);
    expect(decoded?.refId, 'HJ-REQ-9');

    expect(
      NotificationIntent.fromNotification({'refType': 'chat', 'refId': '42'})
          .target,
      NotificationTarget.chat,
    );
    expect(
      NotificationIntent.fromNotification(
              {'refType': 'document', 'refId': '5'})
          .target,
      NotificationTarget.documents,
    );
    expect(decodeNotificationPayload('bogus'), isNull);
  });

  testWidgets('tapping a notification opens its linked request',
      (tester) async {
    var readId = 0;
    final client = MockClient((req) async {
      if (req.method == 'GET' && req.url.path == '/api/notifications') {
        return jsonResponse({
          'unread': 1,
          'notifications': [
            {
              'id': 5,
              'title': 'تحديث على طلبك',
              'body': 'تم تأكيد موعدك',
              'refType': 'request',
              'refId': 'HJ-REQ-9',
              'read': false,
              'createdAt': '2026-12-10T09:00:00',
            }
          ],
        }, 200);
      }
      if (req.method == 'POST' && req.url.path == '/api/notifications/read') {
        final body = jsonDecode(req.body) as Map;
        readId = (body['id'] as num?)?.toInt() ?? 0;
        return jsonResponse({'unread': 0}, 200);
      }
      return jsonResponse({'error': 'unexpected'}, 404);
    });
    final app = AppState(
      api: ApiClient(client: client, baseUrl: 'https://hope.test'),
      store: MemorySecureStore(),
      autoPoll: false,
      permissionRequester: () async => true,
    );

    await tester.pumpWidget(MaterialApp(home: NotificationsScreen(app: app)));
    await tester.pumpAndSettle();
    expect(find.text('تحديث على طلبك'), findsOneWidget);

    await tester.tap(find.text('تحديث على طلبك'));
    await tester.pumpAndSettle();

    expect(readId, 5);
    expect(app.notificationIntent.value?.target, NotificationTarget.requests);
    expect(app.notificationIntent.value?.refId, 'HJ-REQ-9');
  });
}
