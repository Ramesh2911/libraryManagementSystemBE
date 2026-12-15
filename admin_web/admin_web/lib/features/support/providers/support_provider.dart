import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/support_ticket_model.dart';

class SupportProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedCategory = 'All Categories';
  String _selectedPriority = 'All Priorities';
  String _selectedStatus = 'All Statuses';
  int _currentPage = 1;
  int _itemsPerPage = 10;
  SupportTicketModel? _selectedTicket;

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedPriority => _selectedPriority;
  String get selectedStatus => _selectedStatus;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  SupportTicketModel? get selectedTicket => _selectedTicket;

  List<SupportTicketModel> get filteredTickets {
    return _seedData.tickets.where((t) {
      final matchesSearch = _searchQuery.isEmpty ||
          t.subject.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.id.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCategory = _selectedCategory == 'All Categories' ||
          t.category.toLowerCase() == _selectedCategory.toLowerCase();

      final matchesPriority = _selectedPriority == 'All Priorities' ||
          t.priorityDisplayName.toLowerCase() == _selectedPriority.toLowerCase();

      final matchesStatus = _selectedStatus == 'All Statuses' ||
          t.statusDisplayName.toLowerCase() == _selectedStatus.toLowerCase();

      return matchesSearch && matchesCategory && matchesPriority && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setCategoryFilter(String c) {
    _selectedCategory = c;
    _currentPage = 1;
    notifyListeners();
  }

  void setPriorityFilter(String p) {
    _selectedPriority = p;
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
    _selectedCategory = 'All Categories';
    _selectedPriority = 'All Priorities';
    _selectedStatus = 'All Statuses';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void setItemsPerPage(int size) {
    _itemsPerPage = size;
    _currentPage = 1;
    notifyListeners();
  }

  void selectTicketById(String id) {
    final match = _seedData.tickets.where((t) => t.id == id).toList();
    if (match.isNotEmpty) {
      _selectedTicket = match.first;
    } else if (_seedData.tickets.isNotEmpty) {
      _selectedTicket = _seedData.tickets.first;
    }
    notifyListeners();
  }

  Future<OperationResult<void>> addMessageToTicket(String ticketId, String message) async {
    final index = _seedData.tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return OperationResult.fail(message: 'Ticket not found');

    final t = _seedData.tickets[index];
    final newMsg = SupportMessageModel(
      id: 'MSG-${DateTime.now().millisecondsSinceEpoch}',
      senderType: 'SupportAdmin',
      senderName: 'Vikram Malhotra (Super Admin)',
      message: message,
      timestamp: DateTime.now(),
    );

    final updated = t.copyWith(
      messages: [...t.messages, newMsg],
      updatedAt: DateTime.now(),
      status: TicketStatus.waitingForOwner,
    );
    _seedData.tickets[index] = updated;
    if (_selectedTicket?.id == ticketId) _selectedTicket = updated;

    notifyListeners();
    return OperationResult.ok(message: 'Message delivered to owner conversation (Simulated).');
  }

  Future<OperationResult<void>> addInternalNote(String ticketId, String noteText) async {
    final index = _seedData.tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return OperationResult.fail(message: 'Ticket not found');

    final t = _seedData.tickets[index];
    final note = InternalNoteModel(
      id: 'NOTE-${DateTime.now().millisecondsSinceEpoch}',
      authorAdminName: 'Vikram Malhotra',
      note: noteText,
      timestamp: DateTime.now(),
    );

    final updated = t.copyWith(
      internalNotes: [...t.internalNotes, note],
      updatedAt: DateTime.now(),
    );
    _seedData.tickets[index] = updated;
    if (_selectedTicket?.id == ticketId) _selectedTicket = updated;

    _seedData.recordAudit(
      actionType: AuditActionType.ownerStatusChange,
      actionDescription: 'Added internal note on ticket ${t.id}: "$noteText"',
      targetRecord: t.id,
      ownerId: t.ownerId,
      ownerName: t.ownerName,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Internal note saved securely.');
  }

  Future<OperationResult<void>> updateTicketStatus(String ticketId, TicketStatus newStatus) async {
    final index = _seedData.tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return OperationResult.fail(message: 'Ticket not found');

    final t = _seedData.tickets[index];
    final updated = t.copyWith(status: newStatus, updatedAt: DateTime.now());
    _seedData.tickets[index] = updated;
    if (_selectedTicket?.id == ticketId) _selectedTicket = updated;

    _seedData.recordAudit(
      actionType: AuditActionType.ownerStatusChange,
      actionDescription: 'Ticket ${t.id} marked as ${updated.statusDisplayName}',
      targetRecord: t.id,
      ownerId: t.ownerId,
      ownerName: t.ownerName,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Ticket marked as ${updated.statusDisplayName}.');
  }

  Future<OperationResult<void>> escalateTicket(String ticketId, String newTier) async {
    final index = _seedData.tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return OperationResult.fail(message: 'Ticket not found');

    final t = _seedData.tickets[index];
    final updated = t.copyWith(
      escalationTier: newTier,
      priority: TicketPriority.critical,
      updatedAt: DateTime.now(),
    );
    _seedData.tickets[index] = updated;
    if (_selectedTicket?.id == ticketId) _selectedTicket = updated;

    _seedData.recordAudit(
      actionType: AuditActionType.ownerStatusChange,
      actionDescription: 'Escalated ticket ${t.id} to $newTier',
      targetRecord: t.id,
      ownerId: t.ownerId,
      ownerName: t.ownerName,
      severity: AuditSeverity.warning,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Ticket escalated to $newTier with Critical priority.');
  }
}
