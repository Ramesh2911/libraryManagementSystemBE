import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../shared/demo/demo_seed_data.dart';

class AuditLogsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedSeverity = 'All Severities';
  AuditLogModel? _selectedLog;
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  String get searchQuery => _searchQuery;
  String get selectedSeverity => _selectedSeverity;
  AuditLogModel? get selectedLog => _selectedLog;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;

  List<AuditLogModel> get filteredLogs {
    return _seedData.auditLogs.where((l) {
      final matchesSearch = _searchQuery.isEmpty ||
          l.actionDescription.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          l.adminName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (l.ownerName ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
          l.targetRecord.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesSeverity = _selectedSeverity == 'All Severities' ||
          l.severity.name.toLowerCase() == _selectedSeverity.toLowerCase();

      return matchesSearch && matchesSeverity;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setSeverityFilter(String s) {
    _selectedSeverity = s;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedSeverity = 'All Severities';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectLog(AuditLogModel l) {
    _selectedLog = l;
    notifyListeners();
  }
}
