class DocumentItem {
  final int id;
  final String originalName;
  final String category;
  final int size;
  final String status;
  final String createdAt;
  final String reviewReason;

  const DocumentItem({
    required this.id,
    required this.originalName,
    required this.category,
    required this.size,
    required this.status,
    required this.createdAt,
    this.reviewReason = '',
  });

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    return DocumentItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      originalName: (json['originalName'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      size: (json['size'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      reviewReason: (json['reviewReason'] ?? '').toString(),
    );
  }

  String get sizeLabel {
    if (size <= 0) return '';
    if (size < 1024) return '$size بايت';
    if (size < 1024 * 1024) return '${(size / 1024).ceil()} ك.ب';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} م.ب';
  }

  String get statusLabel {
    switch (status) {
      case 'verified':
        return 'موثّق';
      case 'rejected':
        return 'مرفوض';
      case 'pending':
        return 'بانتظار المراجعة';
      default:
        return status;
    }
  }

  String get categoryLabel {
    switch (category) {
      case 'identity':
        return 'هوية';
      case 'medical':
        return 'تقرير طبي';
      case 'prescription':
        return 'وصفة طبية';
      case 'scan':
        return 'تحاليل وأشعة';
      case 'referral':
        return 'إحالة طبية';
      case 'financial':
        return 'مستند مالي';
      default:
        return 'مستند آخر';
    }
  }
}
