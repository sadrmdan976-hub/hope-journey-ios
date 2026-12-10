class Patient {
  final int id;
  final String name;
  final String phone;
  final String city;
  final String role;
  final String email;
  final String createdAt;

  const Patient({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.role,
    required this.email,
    required this.createdAt,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      role: (json['role'] ?? 'مريض').toString(),
      email: (json['email'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
