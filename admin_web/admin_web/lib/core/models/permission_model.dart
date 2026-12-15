class AdminPermissionModule {
  final String moduleId;
  final String moduleName;
  final String description;
  final bool canView;
  final bool canCreate;
  final bool canEdit;
  final bool canDelete;
  final bool canExport;
  final bool canApprove;

  const AdminPermissionModule({
    required this.moduleId,
    required this.moduleName,
    required this.description,
    this.canView = false,
    this.canCreate = false,
    this.canEdit = false,
    this.canDelete = false,
    this.canExport = false,
    this.canApprove = false,
  });

  AdminPermissionModule copyWith({
    String? moduleId,
    String? moduleName,
    String? description,
    bool? canView,
    bool? canCreate,
    bool? canEdit,
    bool? canDelete,
    bool? canExport,
    bool? canApprove,
  }) {
    return AdminPermissionModule(
      moduleId: moduleId ?? this.moduleId,
      moduleName: moduleName ?? this.moduleName,
      description: description ?? this.description,
      canView: canView ?? this.canView,
      canCreate: canCreate ?? this.canCreate,
      canEdit: canEdit ?? this.canEdit,
      canDelete: canDelete ?? this.canDelete,
      canExport: canExport ?? this.canExport,
      canApprove: canApprove ?? this.canApprove,
    );
  }
}

class RolePermissionSet {
  final String roleId;
  final String roleName;
  final String roleDescription;
  final List<AdminPermissionModule> modules;

  const RolePermissionSet({
    required this.roleId,
    required this.roleName,
    required this.roleDescription,
    required this.modules,
  });

  RolePermissionSet copyWith({
    String? roleId,
    String? roleName,
    String? roleDescription,
    List<AdminPermissionModule>? modules,
  }) {
    return RolePermissionSet(
      roleId: roleId ?? this.roleId,
      roleName: roleName ?? this.roleName,
      roleDescription: roleDescription ?? this.roleDescription,
      modules: modules ?? this.modules,
    );
  }
}
