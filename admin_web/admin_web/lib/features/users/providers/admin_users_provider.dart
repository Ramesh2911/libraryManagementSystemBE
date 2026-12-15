import 'package:flutter/material.dart';
import '../../../core/models/admin_user_model.dart';
import '../../../core/models/permission_model.dart';
import '../../../shared/demo/demo_seed_data.dart';

class PlatformUserSummary {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role; // "Super Admin", "Platform Admin", "Owner", "Coordinator", "Student"
  final String status; // "Active", "Inactive", "Suspended"
  final DateTime registrationDate;
  final DateTime? lastActive;
  final String? tenantOwnerName;

  const PlatformUserSummary({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    required this.registrationDate,
    this.lastActive,
    this.tenantOwnerName,
  });
}

class AdminUsersProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedRole = 'All Roles';
  String _selectedStatus = 'All Statuses';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  PlatformUserSummary? _selectedUser;

  String get searchQuery => _searchQuery;
  String get selectedRole => _selectedRole;
  String get selectedStatus => _selectedStatus;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  PlatformUserSummary? get selectedUser => _selectedUser;

  List<RolePermissionSet> get roles => _seedData.rolePermissions;

  List<PlatformUserSummary> get allPlatformUsers {
    final list = <PlatformUserSummary>[];

    // Admins
    for (final a in _seedData.admins) {
      list.add(PlatformUserSummary(
        id: a.id,
        name: a.fullName,
        email: a.email,
        phone: a.phone,
        role: a.roleDisplayName,
        status: a.status == AdminStatus.active ? 'Active' : 'Suspended',
        registrationDate: a.createdAt,
        lastActive: a.lastLoginAt,
        tenantOwnerName: 'Platform Central',
      ));
    }

    // Owners
    for (final o in _seedData.owners) {
      list.add(PlatformUserSummary(
        id: o.id,
        name: o.name,
        email: o.email,
        phone: o.phone,
        role: 'Owner',
        status: o.statusDisplayName,
        registrationDate: o.registrationDate,
        lastActive: o.lastActiveAt,
        tenantOwnerName: o.businessName,
      ));
    }

    // Coordinators
    for (final c in _seedData.coordinators) {
      list.add(PlatformUserSummary(
        id: c.id,
        name: c.name,
        email: c.email,
        phone: c.phone,
        role: 'Coordinator',
        status: c.isActive ? 'Active' : 'Inactive',
        registrationDate: c.assignedDate,
        tenantOwnerName: c.readingRoomName,
      ));
    }

    // Students
    for (final s in _seedData.students) {
      list.add(PlatformUserSummary(
        id: s.id,
        name: s.name,
        email: s.email,
        phone: s.phone,
        role: 'Student',
        status: 'Active',
        registrationDate: s.admissionDate,
        tenantOwnerName: s.readingRoomName,
      ));
    }

    return list;
  }

  List<PlatformUserSummary> get filteredUsers {
    return allPlatformUsers.where((u) {
      final matchesSearch = _searchQuery.isEmpty ||
          u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.phone.contains(_searchQuery) ||
          u.id.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesRole = _selectedRole == 'All Roles' || u.role.toLowerCase() == _selectedRole.toLowerCase();
      final matchesStatus = _selectedStatus == 'All Statuses' || u.status.toLowerCase() == _selectedStatus.toLowerCase();

      return matchesSearch && matchesRole && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setRoleFilter(String r) {
    _selectedRole = r;
    _currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(String s) {
    _selectedStatus = s;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedRole = 'All Roles';
    _selectedStatus = 'All Statuses';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectUser(PlatformUserSummary u) {
    _selectedUser = u;
    notifyListeners();
  }

  void updatePermissionModule(String roleId, String moduleId, {
    bool? canView,
    bool? canCreate,
    bool? canEdit,
    bool? canDelete,
    bool? canExport,
    bool? canApprove,
  }) {
    final roleIndex = _seedData.rolePermissions.indexWhere((r) => r.roleId == roleId);
    if (roleIndex != -1) {
      final role = _seedData.rolePermissions[roleIndex];
      final modIndex = role.modules.indexWhere((m) => m.moduleId == moduleId);
      if (modIndex != -1) {
        final mod = role.modules[modIndex];
        final updatedMod = mod.copyWith(
          canView: canView,
          canCreate: canCreate,
          canEdit: canEdit,
          canDelete: canDelete,
          canExport: canExport,
          canApprove: canApprove,
        );
        role.modules[modIndex] = updatedMod;
        notifyListeners();
      }
    }
  }
}
