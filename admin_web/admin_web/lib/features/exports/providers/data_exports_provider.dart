import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/data_export_model.dart';

class DataExportsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  ExportJobModel? _selectedJob;

  String get searchQuery => _searchQuery;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  ExportJobModel? get selectedJob => _selectedJob;

  List<ExportJobModel> get filteredExportJobs {
    return _seedData.exportJobs.where((j) {
      final matchesSearch = _searchQuery.isEmpty ||
          j.exportType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          j.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          j.id.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesSearch;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectJob(ExportJobModel j) {
    _selectedJob = j;
    notifyListeners();
  }

  Future<OperationResult<ExportJobModel>> triggerNewExportJob({
    required String ownerId,
    required String ownerName,
    String? readingRoomId,
    String? readingRoomName,
    required String exportType,
    required String format,
    required String dateRangeScope,
  }) async {
    final jobId = 'EXP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final fileName = '${exportType.replaceAll(' ', '_').toLowerCase()}_${ownerId}_${format.toLowerCase()}.${format == "Excel" ? "xlsx" : format.toLowerCase()}';

    final job = ExportJobModel(
      id: jobId,
      exportType: exportType,
      ownerId: ownerId,
      ownerName: ownerName,
      readingRoomId: readingRoomId,
      readingRoomName: readingRoomName,
      format: format,
      dateRangeScope: dateRangeScope,
      requestedByAdmin: 'Vikram Malhotra (Super Admin)',
      requestedAt: DateTime.now(),
      completedAt: DateTime.now().add(const Duration(seconds: 2)),
      status: ExportJobStatus.completed,
      fileSizeBytes: 320000,
      recordCount: 142,
      downloadFileName: fileName,
    );

    _seedData.exportJobs.insert(0, job);

    _seedData.recordAudit(
      actionType: AuditActionType.dataExport,
      actionDescription: 'Exported "$exportType" for $ownerName ($format format, $dateRangeScope)',
      targetRecord: job.id,
      ownerId: ownerId,
      ownerName: ownerName,
    );

    notifyListeners();
    return OperationResult.ok(
      message: 'Export job $jobId completed successfully ($fileName).',
      data: job,
    );
  }
}
