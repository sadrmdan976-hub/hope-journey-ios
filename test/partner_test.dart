import 'package:flutter_test/flutter_test.dart';
import 'package:hope_journey_patient/models/partner.dart';

void main() {
  test('PartnerUser reads role flags and labels', () {
    final donor = PartnerUser.fromJson({
      'id': 7,
      'role': 'donor',
      'name': 'متبرع تجريبي',
      'username': 'donor1',
      'status': 'active',
    });
    expect(donor.isDonor, isTrue);
    expect(donor.isProvider, isFalse);
    expect(donor.kindLabel, 'متبرع');

    final hospital = PartnerUser.fromJson({'role': 'hospital'});
    expect(hospital.isProvider, isTrue);
    expect(hospital.isHospital, isTrue);
    expect(hospital.kindLabel, 'مستشفى');
  });

  test('PartnerReferral parses nested request and patient', () {
    final ref = PartnerReferral.fromJson({
      'id': 3,
      'status': 'new',
      'request': {
        'id': 'R-9',
        'kind': 'appointment',
        'status': 'referred',
        'service': 'أشعة',
        'date': '2026-12-20',
        'slot': 'صباحًا',
      },
      'patient': {'name': 'سالم', 'phone': '0910000000', 'city': 'طرابلس'},
    });
    expect(ref.isAppointment, isTrue);
    expect(ref.patientName, 'سالم');
    expect(ref.service, 'أشعة');
    expect(ref.statusLabel, 'بانتظار ردّكم');
    expect(ref.requestStatusLabel, 'محال إليكم');
  });

  test('PartnerDonation reads receipt state and PartnerProfile percent', () {
    final donation = PartnerDonation.fromJson({
      'id': 11,
      'amount': '1,500.000 د.ل',
      'status': 'confirmed',
      'statusLabel': 'مؤكد',
      'receipt': {'number': 'REC-1', 'void': false},
    });
    expect(donation.receiptNumber, 'REC-1');
    expect(donation.receiptVoid, isFalse);

    final profile = PartnerProfile.fromJson({'kind': 'donor', 'percent': 80});
    expect(profile.isDonor, isTrue);
    expect(profile.percent, 80);
    expect(profile.contactPref, 'هاتف');
  });
}
