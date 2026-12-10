import 'package:flutter_test/flutter_test.dart';
import 'package:hope_journey_patient/models/chat_message.dart';
import 'package:hope_journey_patient/models/document_item.dart';
import 'package:hope_journey_patient/models/patient.dart';
import 'package:hope_journey_patient/models/request_item.dart';

void main() {
  test('Patient.fromJson reads session payload', () {
    final p = Patient.fromJson({
      'id': 12,
      'name': 'سالم',
      'phone': '0910000000',
      'city': 'طرابلس',
      'role': 'مريض',
      'email': '',
      'createdAt': '2026-11-01T10:00:00',
    });
    expect(p.id, 12);
    expect(p.name, 'سالم');
    expect(p.city, 'طرابلس');
  });

  test('RequestItem maps API keys and labels', () {
    final r = RequestItem.fromJson({
      'id': 'r-1',
      'kind': 'appointment',
      'status': 'confirmed',
      'createdAt': '2026-12-01T09:30:00',
      'service': 'عيادة القلب',
      'center': 'مركز الأمل',
      'date': '2026-12-05',
      'slot': '10:30',
      'desc': 'متابعة',
    });
    expect(r.id, 'r-1');
    expect(r.title, 'عيادة القلب');
    expect(r.statusLabel, 'مؤكد');
    expect(r.subtitle, contains('مركز الأمل'));
    expect(r.shortDate, '2026-12-01');
  });

  test('DocumentItem sizes and statuses', () {
    final d = DocumentItem.fromJson({
      'id': 4,
      'originalName': 'report.jpg',
      'category': 'medical',
      'size': 1536000,
      'status': 'verified',
      'createdAt': '2026-12-02T11:00:00',
    });
    expect(d.categoryLabel, 'تقرير طبي');
    expect(d.statusLabel, 'موثّق');
    expect(d.sizeLabel, '1.5 م.ب');
  });

  test('ChatMessage flags admin sender', () {
    final m = ChatMessage.fromJson({
      'id': 7,
      'sender': 'admin',
      'body': 'أهلًا بك',
      'adminName': 'الإدارة',
      'createdAt': '2026-12-03T12:00:00',
    });
    expect(m.isAdmin, isTrue);
    expect(m.body, 'أهلًا بك');
  });
}
