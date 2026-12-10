class RequestItem {
  final String id;
  final String kind;
  final String status;
  final String createdAt;
  final String service;
  final String center;
  final String date;
  final String slot;
  final String type;
  final String description;
  final String priority;

  const RequestItem({
    required this.id,
    required this.kind,
    required this.status,
    required this.createdAt,
    this.service = '',
    this.center = '',
    this.date = '',
    this.slot = '',
    this.type = '',
    this.description = '',
    this.priority = '',
  });

  factory RequestItem.fromJson(Map<String, dynamic> json) {
    return RequestItem(
      id: (json['id'] ?? '').toString(),
      kind: (json['kind'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      service: (json['service'] ?? '').toString(),
      center: (json['center'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      slot: (json['slot'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      description: (json['desc'] ?? '').toString(),
      priority: (json['priority'] ?? '').toString(),
    );
  }

  String get kindLabel => kind == 'appointment' ? 'موعد طبي' : 'طلب دعم';

  String get statusLabel {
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

  String get title {
    if (kind == 'appointment') {
      return service.isEmpty ? kindLabel : service;
    }
    return type.isEmpty ? kindLabel : type;
  }

  String get subtitle {
    if (kind == 'appointment') {
      final parts = <String>[
        if (center.isNotEmpty) center,
        if (date.isNotEmpty) date,
        if (slot.isNotEmpty) slot,
      ];
      return parts.join(' · ');
    }
    if (description.isNotEmpty) return description;
    return priority.isEmpty ? kindLabel : priority;
  }

  String get shortDate => createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt;
}
