class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.isActive,
    required this.isSuperuser,
    this.fullName,
    this.createdAt,
  });

  final String id;
  final String email;
  final String? fullName;
  final bool isActive;
  final bool isSuperuser;
  final DateTime? createdAt;

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : email;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['full_name'] as String?,
    isActive: (json['is_active'] as bool?) ?? true,
    isSuperuser: (json['is_superuser'] as bool?) ?? false,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'full_name': fullName,
    'is_active': isActive,
    'is_superuser': isSuperuser,
    'created_at': createdAt?.toUtc().toIso8601String(),
  };
}
