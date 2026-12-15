import 'package:flutter/material.dart';
import '../../../core/models/admin_user_model.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';

class AdminAuthProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  AdminUserModel? _currentAdmin;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = true; // default demo authenticated

  AdminAuthProvider() {
    _currentAdmin = _seedData.admins.first;
  }

  AdminUserModel? get currentAdmin => _currentAdmin;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _isAuthenticated;

  Future<OperationResult<AdminUserModel>> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    // Demo authentication check
    final match = _seedData.admins.where((a) => a.email.toLowerCase() == email.trim().toLowerCase()).toList();
    if (match.isNotEmpty && password.length >= 6) {
      _currentAdmin = match.first;
      _isAuthenticated = true;
      _isLoading = false;
      _seedData.recordAudit(
        actionType: AuditActionType.authLogin,
        actionDescription: 'Super Admin login successful (${_currentAdmin!.fullName})',
        targetRecord: _currentAdmin!.id,
      );
      notifyListeners();
      return OperationResult.ok(
        message: 'Welcome back, ${_currentAdmin!.fullName}!',
        data: _currentAdmin,
      );
    }

    _isLoading = false;
    _errorMessage = 'Invalid admin credentials. (Hint: use vikram.m@libwork.in and password "admin123")';
    _seedData.recordAudit(
      actionType: AuditActionType.authFailed,
      actionDescription: 'Failed login attempt for: $email',
      targetRecord: 'AuthGateway',
      severity: AuditSeverity.warning,
    );
    notifyListeners();
    return OperationResult.fail(message: _errorMessage!);
  }

  Future<OperationResult<void>> requestPasswordReset(String email) async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 500));
    _isLoading = false;
    notifyListeners();
    return OperationResult.ok(
      message: 'Demo reset link dispatched to $email. Please check your inbox.',
    );
  }

  Future<OperationResult<void>> resetPassword(String token, String newPassword) async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 600));
    _isLoading = false;
    notifyListeners();
    return OperationResult.ok(
      message: 'Password updated successfully. Please sign in with your new password.',
    );
  }

  void logout() {
    if (_currentAdmin != null) {
      _seedData.recordAudit(
        actionType: AuditActionType.authLogout,
        actionDescription: 'Super Admin logged out (${_currentAdmin!.fullName})',
        targetRecord: _currentAdmin!.id,
      );
    }
    _currentAdmin = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  void simulateSessionExpired() {
    _isAuthenticated = false;
    notifyListeners();
  }

  void updateProfile({required String fullName, required String phone}) {
    if (_currentAdmin != null) {
      _currentAdmin = _currentAdmin!.copyWith(fullName: fullName, phone: phone);
      notifyListeners();
    }
  }
}
