class ContactMessageItem {
  const ContactMessageItem({
    required this.id,
    required this.name,
    required this.message,
    required this.status,
    this.email,
    this.phone,
    this.imageUrl,
    this.adminReply,
    this.repliedAt,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String message;
  final String? imageUrl;
  final String status;
  final String? adminReply;
  final DateTime? repliedAt;
  final DateTime? createdAt;

  String? resolvedImageUrl(String baseUrl) {
    final raw = imageUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }

  factory ContactMessageItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;
    return ContactMessageItem(
      id: parsedId,
      name: (json['name'] as String?)?.trim() ?? '',
      email: (json['email'] as String?)?.trim(),
      phone: (json['phone'] as String?)?.trim(),
      message: (json['message'] as String?)?.trim() ?? '',
      imageUrl: (json['imageUrl'] as String?)?.trim(),
      status: (json['status'] as String?)?.trim() ?? 'open',
      adminReply: (json['adminReply'] as String?)?.trim(),
      repliedAt: json['repliedAt'] is String
          ? DateTime.tryParse(json['repliedAt'] as String)?.toLocal()
          : null,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)?.toLocal()
          : null,
    );
  }
}
