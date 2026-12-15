import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/notification_model.dart';

class NotificationsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  AnnouncementModel? _selectedAnnouncement;

  String get searchQuery => _searchQuery;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  AnnouncementModel? get selectedAnnouncement => _selectedAnnouncement;

  List<AnnouncementModel> get filteredAnnouncements {
    return _seedData.announcements.where((a) {
      final matchesSearch = _searchQuery.isEmpty ||
          a.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.message.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.targetAudience.toLowerCase().contains(_searchQuery.toLowerCase());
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

  void selectAnnouncement(AnnouncementModel a) {
    _selectedAnnouncement = a;
    notifyListeners();
  }

  Future<OperationResult<void>> dispatchAnnouncement(AnnouncementModel announcement) async {
    final updated = announcement.copyWith(
      isSent: true,
      sentAt: DateTime.now(),
      simulatedDeliveredCount: announcement.recipientCount - 2,
      simulatedFailedCount: 2,
    );
    _seedData.announcements.insert(0, updated);

    _seedData.recordAudit(
      actionType: AuditActionType.systemConfigChange,
      actionDescription: 'Dispatched broadcast announcement: "${announcement.title}" to ${announcement.targetAudience} (${announcement.recipientCount} recipients)',
      targetRecord: updated.id,
      severity: announcement.priority == 'Critical' ? AuditSeverity.warning : AuditSeverity.info,
    );

    notifyListeners();
    return OperationResult.ok(
      message: 'Announcement dispatched to ${announcement.recipientCount} recipients across ${announcement.channels.join(", ")} (Simulated).',
    );
  }
}
