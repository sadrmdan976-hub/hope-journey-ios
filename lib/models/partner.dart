/// Models for the partner portal (associations, hospitals, donors).
library;

int partnerInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? fallback;
}

String partnerText(Object? value) => value == null ? '' : '$value';

bool partnerBool(Object? value) =>
    value == true || value == 1 || value == '1' || value == 'true';

Map<String, dynamic> partnerMap(Object? value) =>
    value is Map<String, dynamic> ? value : const <String, dynamic>{};

List<Map<String, dynamic>> partnerMapList(Object? value) {
  if (value is List) {
    return value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }
  return const [];
}

class PartnerUser {
  const PartnerUser({
    required this.id,
    required this.role,
    required this.name,
    this.roleName = '',
    this.username = '',
    this.org = '',
    this.city = '',
    this.phone = '',
    this.email = '',
    this.status = '',
  });

  factory PartnerUser.fromJson(Map<String, dynamic> json) => PartnerUser(
    id: partnerInt(json['id']),
    role: partnerText(json['role']),
    roleName: partnerText(json['roleName']),
    name: partnerText(json['name']),
    username: partnerText(json['username']),
    org: partnerText(json['org']),
    city: partnerText(json['city']),
    phone: partnerText(json['phone']),
    email: partnerText(json['email']),
    status: partnerText(json['status']),
  );

  final int id;
  final String role;
  final String roleName;
  final String name;
  final String username;
  final String org;
  final String city;
  final String phone;
  final String email;
  final String status;

  bool get isDonor => role == 'donor';
  bool get isProvider => role == 'association' || role == 'hospital';
  bool get isHospital => role == 'hospital';

  String get kindLabel => switch (role) {
        'association' => 'جمعية',
        'hospital' => 'مستشفى',
        'donor' => 'متبرع',
        _ => roleName.isEmpty ? role : roleName,
      };
}

class PartnerProfile {
  const PartnerProfile({
    this.kind = '',
    this.name = '',
    this.license = '',
    this.subtype = '',
    this.city = '',
    this.address = '',
    this.contact = '',
    this.phone = '',
    this.email = '',
    this.extra = '',
    this.notes = '',
    this.percent = 0,
    this.contactPref = 'هاتف',
    this.donorType = 'فرد',
    this.organization = '',
    this.interest = 'عام',
  });

  factory PartnerProfile.fromJson(Map<String, dynamic> json) => PartnerProfile(
    kind: partnerText(json['kind']),
    name: partnerText(json['name']),
    license: partnerText(json['license']),
    subtype: partnerText(json['subtype']),
    city: partnerText(json['city']),
    address: partnerText(json['address']),
    contact: partnerText(json['contact']),
    phone: partnerText(json['phone']),
    email: partnerText(json['email']),
    extra: partnerText(json['extra']),
    notes: partnerText(json['notes']),
    percent: partnerInt(json['percent']),
    contactPref: partnerText(json['contactPref']).isEmpty ? 'هاتف' : partnerText(json['contactPref']),
    donorType: partnerText(json['donorType']).isEmpty ? 'فرد' : partnerText(json['donorType']),
    organization: partnerText(json['organization']),
    interest: partnerText(json['interest']).isEmpty ? 'عام' : partnerText(json['interest']),
  );

  final String kind;
  final String name;
  final String license;
  final String subtype;
  final String city;
  final String address;
  final String contact;
  final String phone;
  final String email;
  final String extra;
  final String notes;
  final int percent;
  final String contactPref;
  final String donorType;
  final String organization;
  final String interest;

  bool get isDonor => kind == 'donor';
}

class PartnerService {
  const PartnerService({
    required this.id,
    required this.title,
    this.category = '',
    this.description = '',
    this.available = true,
    this.updatedAt = '',
  });

  factory PartnerService.fromJson(Map<String, dynamic> json) => PartnerService(
    id: partnerInt(json['id']),
    title: partnerText(json['title']),
    category: partnerText(json['category']),
    description: partnerText(json['description']),
    available: partnerBool(json['available']),
    updatedAt: partnerText(json['updatedAt']),
  );

  final int id;
  final String title;
  final String category;
  final String description;
  final bool available;
  final String updatedAt;
}

class PartnerReferral {
  const PartnerReferral({
    required this.id,
    required this.status,
    this.note = '',
    this.createdAt = '',
    this.updatedAt = '',
    this.requestId = '',
    this.kind = '',
    this.requestStatus = '',
    this.service = '',
    this.center = '',
    this.date = '',
    this.slot = '',
    this.requestNotes = '',
    this.type = '',
    this.description = '',
    this.priority = '',
    this.contact = '',
    this.patientName = '',
    this.patientPhone = '',
    this.patientCity = '',
  });

  factory PartnerReferral.fromJson(Map<String, dynamic> json) {
    final request = partnerMap(json['request']);
    final patient = partnerMap(json['patient']);
    return PartnerReferral(
      id: partnerInt(json['id']),
      status: partnerText(json['status']),
      note: partnerText(json['note']),
      createdAt: partnerText(json['createdAt']),
      updatedAt: partnerText(json['updatedAt']),
      requestId: partnerText(request['id']),
      kind: partnerText(request['kind']),
      requestStatus: partnerText(request['status']),
      service: partnerText(request['service']),
      center: partnerText(request['center']),
      date: partnerText(request['date']),
      slot: partnerText(request['slot']),
      requestNotes: partnerText(request['notes']),
      type: partnerText(request['type']),
      description: partnerText(request['desc']),
      priority: partnerText(request['priority']),
      contact: partnerText(request['contact']),
      patientName: partnerText(patient['name']),
      patientPhone: partnerText(patient['phone']),
      patientCity: partnerText(patient['city']),
    );
  }

  final int id;
  final String status;
  final String note;
  final String createdAt;
  final String updatedAt;
  final String requestId;
  final String kind;
  final String requestStatus;
  final String service;
  final String center;
  final String date;
  final String slot;
  final String requestNotes;
  final String type;
  final String description;
  final String priority;
  final String contact;
  final String patientName;
  final String patientPhone;
  final String patientCity;

  bool get isAppointment => kind == 'appointment';

  String get statusLabel => switch (status) {
        'new' => 'بانتظار ردّكم',
        'accepted' => 'قيد التنفيذ',
        'done' => 'منجزة',
        'declined' => 'معتذر عنها',
        'cancelled' => 'ملغاة',
        _ => status,
      };

  String get requestStatusLabel => switch (requestStatus) {
        'pending' => 'قيد المراجعة',
        'referred' => 'محال إليكم',
        'confirmed' => 'مؤكد',
        'done' => 'مكتمل',
        'cancelled' => 'ملغى',
        _ => requestStatus,
      };
}

class PartnerNeed {
  const PartnerNeed({
    required this.requestId,
    required this.title,
    this.description = '',
    this.category = '',
    this.priority = '',
    this.target = '',
    this.raised = '',
    this.percent = 0,
    this.donorCount = 0,
    this.published = false,
  });

  factory PartnerNeed.fromJson(Map<String, dynamic> json) => PartnerNeed(
    requestId: partnerText(json['requestId']),
    title: partnerText(json['title']),
    description: partnerText(json['description']),
    category: partnerText(json['category']),
    priority: partnerText(json['priority']),
    target: partnerText(json['target']),
    raised: partnerText(json['raised']),
    percent: partnerInt(json['percent']),
    donorCount: partnerInt(json['donorCount']),
    published: partnerBool(json['published']),
  );

  final String requestId;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String target;
  final String raised;
  final int percent;
  final int donorCount;
  final bool published;
}

class PartnerDonation {
  const PartnerDonation({
    required this.id,
    this.reference = '',
    this.amount = '',
    this.needTitle = '',
    this.status = '',
    this.statusLabel = '',
    this.donatedAt = '',
    this.method = '',
    this.receiptNumber = '',
    this.receiptVoid = false,
  });

  factory PartnerDonation.fromJson(Map<String, dynamic> json) {
    final receipt = partnerMap(json['receipt']);
    return PartnerDonation(
      id: partnerInt(json['id']),
      reference: partnerText(json['reference']),
      amount: partnerText(json['amount']),
      needTitle: partnerText(json['needTitle']),
      status: partnerText(json['status']),
      statusLabel: partnerText(json['statusLabel']),
      donatedAt: partnerText(json['donatedAt']),
      method: partnerText(json['method']),
      receiptNumber: partnerText(receipt['number']),
      receiptVoid: partnerBool(receipt['void']),
    );
  }

  final int id;
  final String reference;
  final String amount;
  final String needTitle;
  final String status;
  final String statusLabel;
  final String donatedAt;
  final String method;
  final String receiptNumber;
  final bool receiptVoid;
}
