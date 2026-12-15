import 'package:flutter/material.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/dashboard_metrics_model.dart';
import '../../../shared/models/owner_model.dart';
import '../../../shared/models/payment_model.dart';
import '../../../shared/models/support_ticket_model.dart';
import '../../../shared/models/subscription_model.dart';
import '../../../shared/models/system_backup_model.dart';
import '../../../core/models/activity_log_model.dart';

class AdminDashboardProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  DateTimeRange? _selectedDateRange;
  bool _isLoading = false;

  AdminDashboardProvider() {
    final now = DateTime.now();
    _selectedDateRange = DateTimeRange(
      start: now.subtract(const Duration(days: 30)),
      end: now,
    );
  }

  DateTimeRange? get selectedDateRange => _selectedDateRange;
  bool get isLoading => _isLoading;

  DashboardMetricsModel get metrics => _seedData.getDashboardMetrics();
  List<OwnerModel> get recentOwners => _seedData.owners.take(5).toList();
  List<PaymentTransactionModel> get recentPayments => _seedData.payments.take(5).toList();
  List<SupportTicketModel> get recentTickets => _seedData.tickets.take(4).toList();
  List<SubscriptionModel> get expiringSubscriptions =>
      _seedData.subscriptions.where((s) => s.status == SubscriptionStatus.expiring || s.daysRemaining <= 7).toList();
  List<SystemAlertModel> get systemAlerts => _seedData.systemAlerts;
  BackupRecordModel? get latestBackup => _seedData.backups.isNotEmpty ? _seedData.backups.first : null;
  List<AuditLogModel> get recentActivity => _seedData.auditLogs.take(5).toList();

  void setDateRange(DateTimeRange? range) {
    _selectedDateRange = range;
    _isLoading = true;
    notifyListeners();

    // Simulate reactive recalculation
    Future.delayed(const Duration(milliseconds: 300), () {
      _isLoading = false;
      notifyListeners();
    });
  }

  void refreshDashboard() {
    _isLoading = true;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 400), () {
      _isLoading = false;
      notifyListeners();
    });
  }
}
