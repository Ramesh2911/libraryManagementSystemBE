enum AdminRole {
  superAdmin,
  platformAdmin,
  supportLead,
  complianceAuditor,
}

enum AdminStatus {
  active,
  inactive,
  suspended,
}

class AdminUserModel {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final AdminRole role;
  final AdminStatus status;
  final String avatarUrl;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final List<String> permissions;

  const AdminUserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.avatarUrl = '',
    required this.createdAt,
    this.lastLoginAt,
    this.permissions = const [],
  });

  String get roleDisplayName {
    switch (role) {
      case AdminRole.superAdmin:
        return 'Super Admin';
      case AdminRole.platformAdmin:
        return 'Platform Admin';
      case AdminRole.supportLead:
        return 'Support Lead';
      case AdminRole.complianceAuditor:
        return 'Compliance Auditor';
    }
  }

  bool get isSuperAdmin => role == AdminRole.superAdmin;

  AdminUserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    AdminRole? role,
    AdminStatus? status,
    String? avatarUrl,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    List<String>? permissions,
  }) {
    return AdminUserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      status: status ?? this.status,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      permissions: permissions ?? this.permissions,
    );
  }
}
