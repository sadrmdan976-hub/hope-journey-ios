/// Where a tapped notification should take the patient.
enum NotificationTarget { chat, requests, documents, caseFile, notifications, profile, home }

class NotificationIntent {
  const NotificationIntent(this.target, {this.refId = ''});

  final NotificationTarget target;
  final String refId;

  static NotificationIntent fromRefs(String refType, String refId) {
    switch (refType.trim().toLowerCase()) {
      case 'chat':
        return NotificationIntent(NotificationTarget.chat, refId: refId);
      case 'request':
      case 'aid':
        return NotificationIntent(NotificationTarget.requests, refId: refId);
      case 'document':
        return NotificationIntent(NotificationTarget.documents, refId: refId);
      case 'case':
        return NotificationIntent(NotificationTarget.caseFile, refId: refId);
      case 'user':
      case 'patient':
        return NotificationIntent(NotificationTarget.profile, refId: refId);
      default:
        return const NotificationIntent(NotificationTarget.home);
    }
  }

  static NotificationIntent fromNotification(Map<String, dynamic> item) {
    return fromRefs(
      (item['refType'] ?? item['kind'] ?? '').toString(),
      (item['refId'] ?? '').toString(),
    );
  }
}

/// Payloads stored inside local notifications are deliberately tiny:
/// `target|refId` (e.g. `request|HJ-REQ-1004`).
String encodeNotificationPayload(NotificationIntent intent) {
  return '${intent.target.name}|${intent.refId}';
}

NotificationIntent? decodeNotificationPayload(String? payload) {
  if (payload == null || payload.trim().isEmpty) return null;
  final parts = payload.split('|');
  if (parts.length < 2) return null;
  NotificationTarget? target;
  for (final value in NotificationTarget.values) {
    if (value.name == parts[0]) {
      target = value;
      break;
    }
  }
  if (target == null) return null;
  return NotificationIntent(target, refId: parts.sublist(1).join('|'));
}
