class ChatMessage {
  final int id;
  final String sender;
  final String body;
  final String adminName;
  final String createdAt;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.body,
    required this.adminName,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      sender: (json['sender'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      adminName: (json['adminName'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  bool get isAdmin => sender == 'admin';
}
