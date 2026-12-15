import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/deleted_record_model.dart';

class RecoveryProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedType = 'All Types';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  DeletedRecordModel? _selectedRecord;

  String get searchQuery => _searchQuery;
  String get selectedType => _selectedType;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  DeletedRecordModel? get selectedRecord => _selectedRecord;

  List<DeletedRecordModel> get filteredDeletedRecords {
    return _seedData.deletedRecords.where((r) {
      if (r.isPermanentlyDeleted) return false;

      final matchesSearch = _searchQuery.isEmpty ||
          r.recordTitle.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.id.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesType = _selectedType == 'All Types' || r.recordType.toLowerCase() == _selectedType.toLowerCase();

      return matchesSearch && matchesType;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setTypeFilter(String t) {
    _selectedType = t;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedType = 'All Types';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectRecord(DeletedRecordModel r) {
    _selectedRecord = r;
    notifyListeners();
  }

  Future<OperationResult<void>> restoreRecord(String recordId) async {
    final index = _seedData.deletedRecords.indexWhere((r) => r.id == recordId);
    if (index == -1) return OperationResult.fail(message: 'Record not found');

    final r = _seedData.deletedRecords[index];
    final updated = r.copyWith(isRestored: true);
    _seedData.deletedRecords[index] = updated;
    if (_selectedRecord?.id == recordId) _selectedRecord = updated;

    _seedData.recordAudit(
      actionType: AuditActionType.recordRestored,
      actionDescription: 'Restored deleted ${r.recordType} record: "${r.recordTitle}" for ${r.ownerName}',
      targetRecord: r.id,
      ownerId: r.ownerId,
      ownerName: r.ownerName,
      severity: AuditSeverity.warning,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Record "${r.recordTitle}" restored to active database (Simulated).');
  }

  Future<OperationResult<void>> permanentlyDeleteRecord(String recordId, String confirmationReason) async {
    final index = _seedData.deletedRecords.indexWhere((r) => r.id == recordId);
    if (index == -1) return OperationResult.fail(message: 'Record not found');

    final r = _seedData.deletedRecords[index];
    final updated = r.copyWith(isPermanentlyDeleted: true);
    _seedData.deletedRecords[index] = updated;

    _seedData.recordAudit(
      actionType: AuditActionType.recordPermanentlyDeleted,
      actionDescription: 'PERMANENTLY purged ${r.recordType} "${r.recordTitle}" (${r.ownerName}). Reason: $confirmationReason',
      targetRecord: r.id,
      ownerId: r.ownerId,
      ownerName: r.ownerName,
      severity: AuditSeverity.critical,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Record "${r.recordTitle}" permanently purged from database.');
  }
}
