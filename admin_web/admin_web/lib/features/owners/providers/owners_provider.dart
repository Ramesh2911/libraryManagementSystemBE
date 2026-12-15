import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/owner_model.dart';
import '../../../shared/models/reading_room_model.dart';
import '../../../shared/models/subscription_model.dart';
import '../../../shared/models/payment_model.dart';
import '../../../shared/models/support_ticket_model.dart';

class OwnersProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedCity = 'All Cities';
  String _selectedStatus = 'All Statuses';
  String _selectedPlan = 'All Plans';
  int _currentPage = 1;
  int _itemsPerPage = 10;
  OwnerModel? _selectedOwner;

  String get searchQuery => _searchQuery;
  String get selectedCity => _selectedCity;
  String get selectedStatus => _selectedStatus;
  String get selectedPlan => _selectedPlan;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  OwnerModel? get selectedOwner => _selectedOwner;

  List<OwnerModel> get filteredOwners {
    return _seedData.owners.where((owner) {
      final matchesSearch = _searchQuery.isEmpty ||
          owner.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          owner.businessName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          owner.phone.contains(_searchQuery) ||
          owner.id.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCity = _selectedCity == 'All Cities' || owner.city == _selectedCity;

      final matchesStatus = _selectedStatus == 'All Statuses' ||
          owner.statusDisplayName.toLowerCase() == _selectedStatus.toLowerCase();

      final matchesPlan = _selectedPlan == 'All Plans' ||
          owner.subscriptionPlanName.toLowerCase() == _selectedPlan.toLowerCase();

      return matchesSearch && matchesCity && matchesStatus && matchesPlan;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setCityFilter(String city) {
    _selectedCity = city;
    _currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _selectedStatus = status;
    _currentPage = 1;
    notifyListeners();
  }

  void setPlanFilter(String plan) {
    _selectedPlan = plan;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCity = 'All Cities';
    _selectedStatus = 'All Statuses';
    _selectedPlan = 'All Plans';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  void setItemsPerPage(int size) {
    _itemsPerPage = size;
    _currentPage = 1;
    notifyListeners();
  }

  void selectOwnerById(String id) {
    final match = _seedData.owners.where((o) => o.id == id).toList();
    if (match.isNotEmpty) {
      _selectedOwner = match.first;
    } else if (_seedData.owners.isNotEmpty) {
      _selectedOwner = _seedData.owners.first;
    }
    notifyListeners();
  }

  List<ReadingRoomModel> getOwnerReadingRooms(String ownerId) {
    return _seedData.readingRooms.where((r) => r.ownerId == ownerId).toList();
  }

  List<SubscriptionModel> getOwnerSubscriptions(String ownerId) {
    return _seedData.subscriptions.where((s) => s.ownerId == ownerId).toList();
  }

  List<PaymentTransactionModel> getOwnerPayments(String ownerId) {
    return _seedData.payments.where((p) => p.ownerId == ownerId).toList();
  }

  List<SupportTicketModel> getOwnerTickets(String ownerId) {
    return _seedData.tickets.where((t) => t.ownerId == ownerId).toList();
  }

  List<AuditLogModel> getOwnerAuditTrail(String ownerId) {
    return _seedData.auditLogs.where((l) => l.ownerId == ownerId).toList();
  }

  Future<OperationResult<OwnerModel>> updateOwnerStatus(
    String ownerId,
    OwnerStatus newStatus, {
    String? reason,
  }) async {
    final index = _seedData.owners.indexWhere((o) => o.id == ownerId);
    if (index == -1) {
      return OperationResult.fail(message: 'Owner not found');
    }

    final oldOwner = _seedData.owners[index];
    final updated = oldOwner.copyWith(
      status: newStatus,
      notes: reason != null ? '${oldOwner.notes}\n[${DateTime.now().toIso8601String()}] Status changed to ${newStatus.name}: $reason' : oldOwner.notes,
    );
    _seedData.owners[index] = updated;
    if (_selectedOwner?.id == ownerId) {
      _selectedOwner = updated;
    }

    _seedData.recordAudit(
      actionType: AuditActionType.ownerStatusChange,
      actionDescription: 'Changed status of ${updated.name} to ${updated.statusDisplayName} (${reason ?? "Administrative action"})',
      targetRecord: updated.id,
      ownerId: updated.id,
      ownerName: updated.name,
      severity: newStatus == OwnerStatus.blocked || newStatus == OwnerStatus.suspended
          ? AuditSeverity.warning
          : AuditSeverity.info,
      beforeValues: {'status': oldOwner.status.name},
      afterValues: {'status': newStatus.name, 'reason': reason},
    );

    notifyListeners();
    return OperationResult.ok(
      message: 'Owner status updated to ${updated.statusDisplayName} (Simulated).',
      data: updated,
    );
  }

  Future<OperationResult<void>> triggerPasswordResetWorkflow(String ownerId) async {
    final owner = _seedData.owners.firstWhere((o) => o.id == ownerId);
    _seedData.recordAudit(
      actionType: AuditActionType.ownerPasswordReset,
      actionDescription: 'Initiated secure access reset for ${owner.name} (${owner.email})',
      targetRecord: owner.id,
      ownerId: owner.id,
      ownerName: owner.name,
    );
    return OperationResult.ok(
      message: 'Secure password reset link dispatched to ${owner.email} and WhatsApp ${owner.phone}.',
    );
  }
}
