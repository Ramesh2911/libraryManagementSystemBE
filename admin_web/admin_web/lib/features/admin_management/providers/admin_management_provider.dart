import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/admin_user_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';

class AdminManagementProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  AdminUserModel? _selectedAdmin;

  String get searchQuery => _searchQuery;
  AdminUserModel? get selectedAdmin => _selectedAdmin;

  List<AdminUserModel> get filteredAdmins {
    return _seedData.admins.where((a) {
      final matchesSearch = _searchQuery.isEmpty ||
          a.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.roleDisplayName.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesSearch;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void selectAdmin(AdminUserModel a) {
    _selectedAdmin = a;
    notifyListeners();
  }

  Future<OperationResult<void>> saveAdmin(AdminUserModel admin, {bool isNew = false}) async {
    if (isNew) {
      _seedData.admins.add(admin);
    } else {
      final index = _seedData.admins.indexWhere((a) => a.id == admin.id);
      if (index != -1) {
        _seedData.admins[index] = admin;
      }
    }

    _seedData.recordAudit(
      actionType: AuditActionType.adminRoleUpdate,
      actionDescription: '${isNew ? "Created" : "Updated"} staff admin: ${admin.fullName} (${admin.roleDisplayName})',
      targetRecord: admin.id,
      severity: AuditSeverity.warning,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Staff admin record "${admin.fullName}" saved (Simulated).');
  }

  Future<OperationResult<void>> toggleAdminStatus(String adminId) async {
    final index = _seedData.admins.indexWhere((a) => a.id == adminId);
    if (index == -1) return OperationResult.fail(message: 'Admin not found');

    final admin = _seedData.admins[index];
    if (admin.role == AdminRole.superAdmin && admin.id == 'ADM-001') {
      return OperationResult.fail(message: 'Root Super Admin cannot be deactivated.');
    }

    final newStatus = admin.status == AdminStatus.active ? AdminStatus.suspended : AdminStatus.active;
    _seedData.admins[index] = admin.copyWith(status: newStatus);

    _seedData.recordAudit(
      actionType: AuditActionType.adminRoleUpdate,
      actionDescription: 'Changed status of admin ${admin.fullName} to ${newStatus.name}',
      targetRecord: admin.id,
      severity: AuditSeverity.warning,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Admin account status updated to ${newStatus.name}.');
  }
}
