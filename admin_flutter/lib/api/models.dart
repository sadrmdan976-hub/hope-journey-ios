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
    this.unreadNotifications = 0,
    this.serverTime = '',
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) => AdminOverview(
    stats: AdminStats.fromJson(asMap(json['stats'])),
    requests: asMapList(json['requests']).map(AdminRequest.fromJson).toList(),
    patients: asMapList(json['patients']).map(AdminPatient.fromJson).toList(),
    unreadNotifications: asInt(json['unreadNotifications']),
    serverTime: asText(json['serverTime']),
  );

  final AdminStats stats;
  final List<AdminRequest> requests;
  final List<AdminPatient> patients;
  final int unreadNotifications;
  final String serverTime;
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
