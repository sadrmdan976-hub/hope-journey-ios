/// Data models for the owner console. Every model parses defensively because
/// the admin API is a plain JSON dictionary assembled by the backend.
library;

int asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? fallback;
}

String asText(Object? value) => value == null ? '' : '$value';

bool asBool(Object? value) =>
    value == true || value == 1 || value == '1' || value == 'true';

Map<String, dynamic> asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const <String, dynamic>{};

List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is List) {
    return value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }
  return const [];
}

class AdminStats {
  const AdminStats({
    this.patients = 0,
    this.today = 0,
    this.pending = 0,
    this.urgent = 0,
    this.chatUnread = 0,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) => AdminStats(
    patients: asInt(json['patients']),
    today: asInt(json['today']),
    pending: asInt(json['pending']),
    urgent: asInt(json['urgent']),
    chatUnread: asInt(json['chatUnread']),
  );

  final int patients;
  final int today;
  final int pending;
  final int urgent;
  final int chatUnread;
}

String appointmentStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'قيد المراجعة';
    case 'referred':
      return 'بانتظار الجهة';
    case 'confirmed':
      return 'مؤكد';
    case 'done':
      return 'مكتمل';
    case 'cancelled':
      return 'ملغى';
    default:
      return status.isEmpty ? 'غير معروف' : status;
  }
}

String supportStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'قيد المراجعة';
    case 'referred':
      return 'بانتظار الجهة';
    case 'confirmed':
      return 'تم التواصل';
    case 'done':
      return 'منجز';
    case 'cancelled':
      return 'ملغى';
    default:
      return status.isEmpty ? 'غير معروف' : status;
  }
}

class AdminRequest {
  const AdminRequest({
    required this.id,
    required this.kind,
    required this.status,
    required this.createdAt,
    required this.patient,
    required this.phone,
    this.service = '',
    this.center = '',
    this.date = '',
    this.slot = '',
    this.notes = '',
    this.type = '',
    this.desc = '',
    this.priority = '',
    this.contact = '',
    this.provider = '',
    this.refStatus = '',
  });

  factory AdminRequest.fromJson(Map<String, dynamic> json) => AdminRequest(
    id: asText(json['id']),
    kind: asText(json['kind']),
    status: asText(json['status']),
    createdAt: asText(json['createdAt']),
    patient: asText(json['patient']),
    phone: asText(json['phone']),
    service: asText(json['service']),
    center: asText(json['center']),
    date: asText(json['date']),
    slot: asText(json['slot']),
    notes: asText(json['notes']),
    type: asText(json['type']),
    desc: asText(json['desc']),
    priority: asText(json['priority']),
    contact: asText(json['contact']),
    provider: asText(json['provider']),
    refStatus: asText(json['refStatus']),
  );

  final String id;
  final String kind;
  final String status;
  final String createdAt;
  final String patient;
  final String phone;
  final String service;
  final String center;
  final String date;
  final String slot;
  final String notes;
  final String type;
  final String desc;
  final String priority;
  final String contact;
  final String provider;
  final String refStatus;

  bool get isAppointment => kind == 'appointment';

  String get statusLabel =>
      isAppointment ? appointmentStatusLabel(status) : supportStatusLabel(status);

  String get kindLabel => isAppointment ? 'حجز موعد' : 'طلب دعم';

  bool get isOpen => status == 'pending' || status == 'referred' || status == 'confirmed';

  bool get isUrgent => priority == 'عاجل';
}

class AdminPatient {
  const AdminPatient({
    required this.id,
    required this.name,
    required this.phone,
    this.city = '',
    this.role = '',
    this.hasPassword = false,
    this.total = 0,
    this.lastAt = '',
    this.createdAt = '',
  });

  factory AdminPatient.fromJson(Map<String, dynamic> json) => AdminPatient(
    id: asInt(json['id']),
    name: asText(json['name']),
    phone: asText(json['phone']),
    city: asText(json['city']),
    role: asText(json['role']),
    hasPassword: asBool(json['hasPassword']),
    total: asInt(json['total']),
    lastAt: asText(json['lastAt']),
    createdAt: asText(json['createdAt']),
  );

  final int id;
  final String name;
  final String phone;
  final String city;
  final String role;
  final bool hasPassword;
  final int total;
  final String lastAt;
  final String createdAt;
}

class AdminOverview {
  const AdminOverview({
    required this.stats,
    required this.requests,
    required this.patients,
    this.users = const [],
    this.roles = const [],
    this.institutions = const [],
    this.providers = const [],
    this.donors = const [],
    this.needs = const [],
    this.donations = const [],
    this.partnerRequests = const [],
    this.donationStats = const DonationStats(),
    this.audit = const [],
    this.unreadNotifications = 0,
    this.serverTime = '',
    this.lanUrl = '',
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) => AdminOverview(
    stats: AdminStats.fromJson(asMap(json['stats'])),
    requests: asMapList(json['requests']).map(AdminRequest.fromJson).toList(),
    patients: asMapList(json['patients']).map(AdminPatient.fromJson).toList(),
    users: asMapList(json['users']).map(AdminUser.fromJson).toList(),
    roles: asMapList(json['roles']).map(AdminRole.fromJson).toList(),
    institutions: asMapList(json['institutions']).map(Institution.fromJson).toList(),
    providers: asMapList(json['providers']).map(ProviderRef.fromJson).toList(),
    donors: asMapList(json['donors']).map(DonorProfile.fromJson).toList(),
    needs: asMapList(json['needs']).map(PublicNeed.fromJson).toList(),
    donations: asMapList(json['donations']).map(Donation.fromJson).toList(),
    partnerRequests:
        asMapList(json['partnerRequests']).map(PartnerRequest.fromJson).toList(),
    donationStats: DonationStats.fromJson(asMap(json['donationStats'])),
    audit: asMapList(json['audit']).map(AuditEntry.fromJson).toList(),
    unreadNotifications: asInt(json['unreadNotifications']),
    serverTime: asText(json['serverTime']),
    lanUrl: asText(json['lanUrl']),
  );

  final AdminStats stats;
  final List<AdminRequest> requests;
  final List<AdminPatient> patients;
  final List<AdminUser> users;
  final List<AdminRole> roles;
  final List<Institution> institutions;
  final List<ProviderRef> providers;
  final List<DonorProfile> donors;
  final List<PublicNeed> needs;
  final List<Donation> donations;
  final List<PartnerRequest> partnerRequests;
  final DonationStats donationStats;
  final List<AuditEntry> audit;
  final int unreadNotifications;
  final String serverTime;
  final String lanUrl;

  AdminOverview copyWith({
    AdminStats? stats,
    List<AdminRequest>? requests,
    List<AdminPatient>? patients,
    List<AdminUser>? users,
    List<AdminRole>? roles,
    List<Institution>? institutions,
    List<ProviderRef>? providers,
    List<DonorProfile>? donors,
    List<PublicNeed>? needs,
    List<Donation>? donations,
    List<PartnerRequest>? partnerRequests,
    DonationStats? donationStats,
    List<AuditEntry>? audit,
    int? unreadNotifications,
    String? serverTime,
    String? lanUrl,
  }) => AdminOverview(
    stats: stats ?? this.stats,
    requests: requests ?? this.requests,
    patients: patients ?? this.patients,
    users: users ?? this.users,
    roles: roles ?? this.roles,
    institutions: institutions ?? this.institutions,
    providers: providers ?? this.providers,
    donors: donors ?? this.donors,
    needs: needs ?? this.needs,
    donations: donations ?? this.donations,
    partnerRequests: partnerRequests ?? this.partnerRequests,
    donationStats: donationStats ?? this.donationStats,
    audit: audit ?? this.audit,
    unreadNotifications: unreadNotifications ?? this.unreadNotifications,
    serverTime: serverTime ?? this.serverTime,
    lanUrl: lanUrl ?? this.lanUrl,
  );
}

class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.kind,
    required this.title,
    this.body = '',
    this.refType = '',
    this.refId = '',
    this.read = false,
    this.createdAt = '',
  });

  factory AdminNotification.fromJson(Map<String, dynamic> json) => AdminNotification(
    id: asInt(json['id']),
    kind: asText(json['kind']),
    title: asText(json['title']),
    body: asText(json['body']),
    refType: asText(json['refType']),
    refId: asText(json['refId']),
    read: asBool(json['read']),
    createdAt: asText(json['createdAt']),
  );

  final int id;
  final String kind;
  final String title;
  final String body;
  final String refType;
  final String refId;
  final bool read;
  final String createdAt;
}

class NotificationFeed {
  const NotificationFeed({required this.items, required this.unread});

  factory NotificationFeed.fromJson(Map<String, dynamic> json) => NotificationFeed(
    items: asMapList(json['notifications']).map(AdminNotification.fromJson).toList(),
    unread: asInt(json['unread']),
  );

  final List<AdminNotification> items;
  final int unread;
}

class ChatThread {
  const ChatThread({
    required this.role,
    required this.ownerId,
    required this.name,
    this.phone = '',
    this.city = '',
    this.kind = '',
    this.lastBody = '',
    this.lastAt = '',
    this.lastSender = '',
    this.unread = 0,
    this.total = 0,
    this.userTyping = false,
  });

  factory ChatThread.fromJson(Map<String, dynamic> json) => ChatThread(
    role: asText(json['role']),
    ownerId: asInt(json['ownerId']),
    name: asText(json['name']),
    phone: asText(json['phone']),
    city: asText(json['city']),
    kind: asText(json['kind']),
    lastBody: asText(json['lastBody']),
    lastAt: asText(json['lastAt']),
    lastSender: asText(json['lastSender']),
    unread: asInt(json['unread']),
    total: asInt(json['total']),
    userTyping: asBool(json['userTyping']),
  );

  final String role;
  final int ownerId;
  final String name;
  final String phone;
  final String city;
  final String kind;
  final String lastBody;
  final String lastAt;
  final String lastSender;
  final int unread;
  final int total;
  final bool userTyping;

  String get key => '$role:$ownerId';
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.body,
    this.adminName = '',
    this.createdAt = '',
    this.readByUser = false,
    this.readByAdmin = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: asInt(json['id']),
    sender: asText(json['sender']),
    body: asText(json['body']),
    adminName: asText(json['adminName']),
    createdAt: asText(json['createdAt']),
    readByUser: asBool(json['readByUser']),
    readByAdmin: asBool(json['readByAdmin']),
  );

  final int id;
  final String sender;
  final String body;
  final String adminName;
  final String createdAt;
  final bool readByUser;
  final bool readByAdmin;

  bool get fromAdmin => sender == 'admin';
}

class ChatMessagesPage {
  const ChatMessagesPage({
    required this.messages,
    this.userTyping = false,
    this.readByUserUpto = 0,
  });

  factory ChatMessagesPage.fromJson(Map<String, dynamic> json) => ChatMessagesPage(
    messages: asMapList(json['messages']).map(ChatMessage.fromJson).toList(),
    userTyping: asBool(json['userTyping']),
    readByUserUpto: asInt(json['readByUserUpto']),
  );

  final List<ChatMessage> messages;
  final bool userTyping;
  final int readByUserUpto;
}

String caseStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'قيد المراجعة';
    case 'verified':
      return 'موثّق';
    case 'needs_update':
      return 'يحتاج تحديثًا';
    default:
      return status.isEmpty ? 'غير معروف' : status;
  }
}

String documentStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'بانتظار المراجعة';
    case 'verified':
      return 'موثّق';
    case 'rejected':
      return 'مرفوض';
    default:
      return status.isEmpty ? 'غير معروف' : status;
  }
}

String documentCategoryLabel(String category) {
  const labels = {
    'identity': 'هوية',
    'medical': 'تقرير طبي',
    'prescription': 'وصفة طبية',
    'scan': 'تحاليل وأشعة',
    'referral': 'إحالة طبية',
    'financial': 'مستند مالي',
    'other': 'مستند آخر',
  };
  return labels[category] ?? category;
}

class AdminDocument {
  const AdminDocument({
    required this.id,
    required this.caseId,
    required this.name,
    required this.category,
    required this.status,
    this.mimeType = '',
    this.size = 0,
    this.reviewReason = '',
    this.createdAt = '',
  });

  factory AdminDocument.fromJson(Map<String, dynamic> json) => AdminDocument(
    id: asInt(json['id']),
    caseId: asInt(json['caseId']),
    name: asText(json['originalName']).isEmpty
        ? asText(json['name'])
        : asText(json['originalName']),
    category: asText(json['category']),
    status: asText(json['status']),
    mimeType: asText(json['mimeType']),
    size: asInt(json['size']),
    reviewReason: asText(json['reviewReason']),
    createdAt: asText(json['createdAt']),
  );

  final int id;
  final int caseId;
  final String name;
  final String category;
  final String status;
  final String mimeType;
  final int size;
  final String reviewReason;
  final String createdAt;
}

class CaseSummary {
  const CaseSummary({
    required this.id,
    required this.patientId,
    required this.caseNumber,
    required this.patientName,
    this.patientPhone = '',
    this.patientCity = '',
    this.reviewStatus = 'pending',
    this.sharingConsent = false,
    this.documentCount = 0,
    this.verifiedCount = 0,
    this.updatedAt = '',
  });

  factory CaseSummary.fromJson(Map<String, dynamic> json) => CaseSummary(
    id: asInt(json['id']),
    patientId: asInt(json['patientId']),
    caseNumber: asText(json['caseNumber']),
    patientName: asText(json['patientName']),
    patientPhone: asText(json['patientPhone']),
    patientCity: asText(json['patientCity']),
    reviewStatus: asText(json['reviewStatus']).isEmpty
        ? 'pending'
        : asText(json['reviewStatus']),
    sharingConsent: asBool(json['sharingConsent']),
    documentCount: asInt(json['documentCount']),
    verifiedCount: asInt(json['verifiedCount']),
    updatedAt: asText(json['updatedAt']),
  );

  final int id;
  final int patientId;
  final String caseNumber;
  final String patientName;
  final String patientPhone;
  final String patientCity;
  final String reviewStatus;
  final bool sharingConsent;
  final int documentCount;
  final int verifiedCount;
  final String updatedAt;
}

class CaseDetail {
  const CaseDetail({
    required this.summary,
    this.diagnosis = '',
    this.cancerTypeLabel = '',
    this.stage = '',
    this.treatingCenter = '',
    this.physician = '',
    this.reviewReason = '',
    this.documents = const [],
  });

  factory CaseDetail.fromJson(Map<String, dynamic> json) {
    final caseJson = asMap(json['case']);
    final patient = asMap(json['patient']);
    final summary = CaseSummary.fromJson({
      ...caseJson,
      'patientId': caseJson['patientId'] ?? patient['id'],
      'patientName': patient['name'] ?? '',
      'patientPhone': patient['phone'] ?? '',
      'patientCity': patient['city'] ?? '',
      'documentCount':
          caseJson['documentCount'] ??
          asMapList(json['documents']).length,
      'verifiedCount':
          caseJson['verifiedCount'] ??
          asMapList(json['documents'])
              .where((d) => asText(d['status']) == 'verified')
              .length,
    });
    return CaseDetail(
      summary: summary,
      diagnosis: asText(caseJson['diagnosis']),
      cancerTypeLabel: asText(caseJson['cancerTypeLabel']),
      stage: asText(caseJson['stage']),
      treatingCenter: asText(caseJson['treatingCenter']),
      physician: asText(caseJson['physician']),
      reviewReason: asText(caseJson['reviewReason']),
      documents: asMapList(json['documents']).map(AdminDocument.fromJson).toList(),
    );
  }

  final CaseSummary summary;
  final String diagnosis;
  final String cancerTypeLabel;
  final String stage;
  final String treatingCenter;
  final String physician;
  final String reviewReason;
  final List<AdminDocument> documents;
}

String moneyLabel(Object? minorValue) {
  final minor = asInt(minorValue);
  final whole = minor ~/ 1000;
  final frac = (minor % 1000).toString().padLeft(3, '0');
  final text = '$whole.$frac'.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return '$text د.ل';
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.role,
    required this.name,
    required this.username,
    this.roleName = '',
    this.org = '',
    this.city = '',
    this.phone = '',
    this.email = '',
    this.status = '',
    this.createdAt = '',
    this.lastLoginAt = '',
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: asInt(json['id']),
    role: asText(json['role']),
    roleName: asText(json['roleName']),
    name: asText(json['name']),
    username: asText(json['username']),
    org: asText(json['org']),
    city: asText(json['city']),
    phone: asText(json['phone']),
    email: asText(json['email']),
    status: asText(json['status']),
    createdAt: asText(json['createdAt']),
    lastLoginAt: asText(json['lastLoginAt']),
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
  final String createdAt;
  final String lastLoginAt;

  bool get active => status == 'active';
}

class AdminRole {
  const AdminRole({required this.key, required this.name, this.modules = const []});

  factory AdminRole.fromJson(Map<String, dynamic> json) => AdminRole(
    key: asText(json['key']),
    name: asText(json['name']),
    modules: asMapList(json['modules'])
        .map((m) => asText(m['title']))
        .where((t) => t.isNotEmpty)
        .toList(),
  );

  final String key;
  final String name;
  final List<String> modules;
}

class Institution {
  const Institution({
    required this.id,
    required this.role,
    required this.name,
    this.roleName = '',
    this.account = '',
    this.username = '',
    this.city = '',
    this.contact = '',
    this.phone = '',
    this.address = '',
    this.status = '',
    this.services = 0,
    this.activeRefs = 0,
    this.lastLoginAt = '',
  });

  factory Institution.fromJson(Map<String, dynamic> json) => Institution(
    id: asInt(json['id']),
    role: asText(json['role']),
    roleName: asText(json['roleName']),
    name: asText(json['name']),
    account: asText(json['account']),
    username: asText(json['username']),
    city: asText(json['city']),
    contact: asText(json['contact']),
    phone: asText(json['phone']),
    address: asText(json['address']),
    status: asText(json['status']),
    services: asInt(json['services']),
    activeRefs: asInt(json['activeRefs']),
    lastLoginAt: asText(json['lastLoginAt']),
  );

  final int id;
  final String role;
  final String roleName;
  final String name;
  final String account;
  final String username;
  final String city;
  final String contact;
  final String phone;
  final String address;
  final String status;
  final int services;
  final int activeRefs;
  final String lastLoginAt;

  bool get active => status == 'active';
}

class ProviderRef {
  const ProviderRef({required this.id, required this.name, this.role = '', this.city = ''});

  factory ProviderRef.fromJson(Map<String, dynamic> json) => ProviderRef(
    id: asInt(json['id']),
    name: asText(json['name']),
    role: asText(json['role']),
    city: asText(json['city']),
  );

  final int id;
  final String name;
  final String role;
  final String city;
}

class DonorProfile {
  const DonorProfile({
    required this.id,
    required this.name,
    this.account = '',
    this.username = '',
    this.type = 'فرد',
    this.organization = '',
    this.interest = 'عام',
    this.city = '',
    this.phone = '',
    this.email = '',
    this.contactPref = 'هاتف',
    this.status = '',
    this.donationCount = 0,
    this.totalMinor = 0,
    this.total = '',
    this.percent = 0,
  });

  factory DonorProfile.fromJson(Map<String, dynamic> json) => DonorProfile(
    id: asInt(json['id']),
    name: asText(json['name']),
    account: asText(json['account']),
    username: asText(json['username']),
    type: asText(json['type']).isEmpty ? 'فرد' : asText(json['type']),
    organization: asText(json['organization']),
    interest: asText(json['interest']),
    city: asText(json['city']),
    phone: asText(json['phone']),
    email: asText(json['email']),
    contactPref: asText(json['contactPref']),
    status: asText(json['status']),
    donationCount: asInt(json['donationCount']),
    totalMinor: asInt(json['totalMinor']),
    total: asText(json['total']),
    percent: asInt(json['percent']),
  );

  final int id;
  final String name;
  final String account;
  final String username;
  final String type;
  final String organization;
  final String interest;
  final String city;
  final String phone;
  final String email;
  final String contactPref;
  final String status;
  final int donationCount;
  final int totalMinor;
  final String total;
  final int percent;
}

class PublicNeed {
  const PublicNeed({
    required this.requestId,
    required this.title,
    this.description = '',
    this.category = '',
    this.priority = '',
    this.targetMinor = 0,
    this.raisedMinor = 0,
    this.percent = 0,
    this.status = '',
    this.published = false,
    this.publishedAt = '',
    this.donorCount = 0,
  });

  factory PublicNeed.fromJson(Map<String, dynamic> json) => PublicNeed(
    requestId: asText(json['requestId']),
    title: asText(json['title']),
    description: asText(json['description']),
    category: asText(json['category']),
    priority: asText(json['priority']),
    targetMinor: asInt(json['targetMinor']),
    raisedMinor: asInt(json['raisedMinor']),
    percent: asInt(json['percent']),
    status: asText(json['status']),
    published: asBool(json['published']),
    publishedAt: asText(json['publishedAt']),
    donorCount: asInt(json['donorCount']),
  );

  final String requestId;
  final String title;
  final String description;
  final String category;
  final String priority;
  final int targetMinor;
  final int raisedMinor;
  final int percent;
  final String status;
  final bool published;
  final String publishedAt;
  final int donorCount;
}

class DonationReceipt {
  const DonationReceipt({this.id = 0, this.number = '', this.issuedAt = '', this.voided = false});

  factory DonationReceipt.fromJson(Map<String, dynamic> json) => DonationReceipt(
    id: asInt(json['id']),
    number: asText(json['number']),
    issuedAt: asText(json['issuedAt']),
    voided: asBool(json['void']),
  );

  final int id;
  final String number;
  final String issuedAt;
  final bool voided;
}

class Donation {
  const Donation({
    required this.id,
    required this.donorName,
    this.reference = '',
    this.donorUserId = 0,
    this.donorPhone = '',
    this.requestId = '',
    this.needTitle = '',
    this.amountMinor = 0,
    this.amount = '',
    this.method = 'cash',
    this.status = '',
    this.statusLabel = '',
    this.donatedAt = '',
    this.notes = '',
    this.supportingDocument = '',
    this.receipt,
  });

  factory Donation.fromJson(Map<String, dynamic> json) => Donation(
    id: asInt(json['id']),
    reference: asText(json['reference']),
    donorUserId: asInt(json['donorUserId']),
    donorName: asText(json['donorName']),
    donorPhone: asText(json['donorPhone']),
    requestId: asText(json['requestId']),
    needTitle: asText(json['needTitle']),
    amountMinor: asInt(json['amountMinor']),
    amount: asText(json['amount']),
    method: asText(json['method']),
    status: asText(json['status']),
    statusLabel: asText(json['statusLabel']),
    donatedAt: asText(json['donatedAt']),
    notes: asText(json['notes']),
    supportingDocument: asText(json['supportingDocument']),
    receipt: json['receipt'] is Map<String, dynamic>
        ? DonationReceipt.fromJson(asMap(json['receipt']))
        : null,
  );

  final int id;
  final String reference;
  final int donorUserId;
  final String donorName;
  final String donorPhone;
  final String requestId;
  final String needTitle;
  final int amountMinor;
  final String amount;
  final String method;
  final String status;
  final String statusLabel;
  final String donatedAt;
  final String notes;
  final String supportingDocument;
  final DonationReceipt? receipt;

  bool get confirmed => status == 'confirmed';
}

class ImpactLine {
  const ImpactLine({this.category = '', this.count = 0, this.amount = ''});

  factory ImpactLine.fromJson(Map<String, dynamic> json) => ImpactLine(
    category: asText(json['category']),
    count: asInt(json['count']),
    amount: asText(json['amount']),
  );

  final String category;
  final int count;
  final String amount;
}

class DonationStats {
  const DonationStats({
    this.donationCount = 0,
    this.totalMinor = 0,
    this.total = '',
    this.needCount = 0,
    this.receiptCount = 0,
    this.firstAt = '',
    this.lastAt = '',
    this.impact = const [],
  });

  factory DonationStats.fromJson(Map<String, dynamic> json) => DonationStats(
    donationCount: asInt(json['donationCount']),
    totalMinor: asInt(json['totalMinor']),
    total: asText(json['total']),
    needCount: asInt(json['needCount']),
    receiptCount: asInt(json['receiptCount']),
    firstAt: asText(json['firstAt']),
    lastAt: asText(json['lastAt']),
    impact: asMapList(json['impact']).map(ImpactLine.fromJson).toList(),
  );

  final int donationCount;
  final int totalMinor;
  final String total;
  final int needCount;
  final int receiptCount;
  final String firstAt;
  final String lastAt;
  final List<ImpactLine> impact;
}

class PartnerDocument {
  const PartnerDocument({
    required this.id,
    this.kind = '',
    this.label = '',
    this.name = '',
    this.size = 0,
    this.createdAt = '',
  });

  factory PartnerDocument.fromJson(Map<String, dynamic> json) => PartnerDocument(
    id: asInt(json['id']),
    kind: asText(json['kind']),
    label: asText(json['label']),
    name: asText(json['name']),
    size: asInt(json['size']),
    createdAt: asText(json['createdAt']),
  );

  final int id;
  final String kind;
  final String label;
  final String name;
  final int size;
  final String createdAt;
}

class PartnerDocKind {
  const PartnerDocKind({required this.key, required this.label});

  final String key;
  final String label;
}

class PartnerRequest {
  const PartnerRequest({
    required this.id,
    required this.kind,
    required this.name,
    this.org = '',
    this.phone = '',
    this.city = '',
    this.email = '',
    this.note = '',
    this.createdAt = '',
    this.status = 'new',
    this.username = '',
    this.emailVerified = false,
    this.reviewedAt = '',
    this.reviewNote = '',
    this.docs = const [],
    this.requiredDocs = const [],
  });

  factory PartnerRequest.fromJson(Map<String, dynamic> json) => PartnerRequest(
    id: asInt(json['id']),
    kind: asText(json['kind']),
    name: asText(json['name']),
    org: asText(json['org']),
    phone: asText(json['phone']),
    city: asText(json['city']),
    email: asText(json['email']),
    note: asText(json['note']),
    createdAt: asText(json['createdAt']),
    status: asText(json['status']).isEmpty ? 'new' : asText(json['status']),
    username: asText(json['username']),
    emailVerified: asBool(json['emailVerified']),
    reviewedAt: asText(json['reviewedAt']),
    reviewNote: asText(json['reviewNote']),
    docs: asMapList(json['docs']).map(PartnerDocument.fromJson).toList(),
    requiredDocs: asMapList(json['requiredDocs'])
        .map((d) => PartnerDocKind(key: asText(d['key']), label: asText(d['label'])))
        .toList(),
  );

  final int id;
  final String kind;
  final String name;
  final String org;
  final String phone;
  final String city;
  final String email;
  final String note;
  final String createdAt;
  final String status;
  final String username;
  final bool emailVerified;
  final String reviewedAt;
  final String reviewNote;
  final List<PartnerDocument> docs;
  final List<PartnerDocKind> requiredDocs;

  String get kindLabel => const {
        'association': 'جمعية',
        'hospital': 'مستشفى',
        'donor': 'متبرع',
      }[kind] ?? kind;

  bool get pending => status == 'new';

  List<String> get missingDocs {
    final have = docs.map((d) => d.kind).toSet();
    return requiredDocs.where((r) => !have.contains(r.key)).map((r) => r.label).toList();
  }
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    this.time = '',
    this.actor = '',
    this.role = '',
    this.action = '',
    this.entity = '',
    this.entityId = '',
    this.details = '',
    this.ip = '',
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: asInt(json['id']),
    time: asText(json['time']),
    actor: asText(json['actor']),
    role: asText(json['role']),
    action: asText(json['action']),
    entity: asText(json['entity']),
    entityId: asText(json['entityId']),
    details: asText(json['details']),
    ip: asText(json['ip']),
  );

  final int id;
  final String time;
  final String actor;
  final String role;
  final String action;
  final String entity;
  final String entityId;
  final String details;
  final String ip;
}
