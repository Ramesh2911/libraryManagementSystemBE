import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/system_backup_model.dart';

class BackupSystemProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  bool _isCreatingBackup = false;
  bool _isRestoring = false;
  BackupRecordModel? _selectedBackup;

  bool get isCreatingBackup => _isCreatingBackup;
  bool get isRestoring => _isRestoring;
  BackupRecordModel? get selectedBackup => _selectedBackup;

  List<BackupRecordModel> get backups => _seedData.backups;
  List<SystemAlertModel> get alerts => _seedData.systemAlerts;

  List<SystemHealthItem> get systemHealthItems => [
        const SystemHealthItem(name: 'PostgreSQL Multi-AZ Cluster', status: 'Healthy', latencyMs: 8, details: 'Primary write replica active (ap-south-1a)'),
        const SystemHealthItem(name: 'Redis Cache Tier', status: 'Healthy', latencyMs: 2, details: 'Hit ratio 97.4% • 1.2 GB in memory'),
        const SystemHealthItem(name: 'Razorpay Webhook Listener', status: 'Healthy', latencyMs: 45, details: 'Queue backlog: 0 events'),
        const SystemHealthItem(name: 'Msg91 SMS Gateway', status: 'Degraded', latencyMs: 4200, details: 'High latency detected; auto-routed to WhatsApp'),
        const SystemHealthItem(name: 'S3 Automated Snapshot Vault', status: 'Healthy', latencyMs: 120, details: 'Immutable versioning enabled'),
      ];

  void selectBackup(BackupRecordModel b) {
    _selectedBackup = b;
    notifyListeners();
  }

  Future<OperationResult<void>> triggerManualBackup(String label) async {
    _isCreatingBackup = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 1200));

    final newBackup = BackupRecordModel(
      id: 'BKP-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: 'Manual Snapshot: $label',
      status: BackupStatus.completed,
      fileSizeBytes: 1450000000,
      durationSeconds: 192,
      checksumSha256: 'a1b2c3d4e5f60718293a4b5c6d7e8f901234567890abcdef1234567890abcdef',
      storageLocation: 'ap-south-1::libwork-db-backups/snapshots/manual_${DateTime.now().millisecondsSinceEpoch}.enc.tar.gz',
      triggeredBy: 'Vikram Malhotra (Super Admin)',
    );

    _seedData.backups.insert(0, newBackup);

    _seedData.recordAudit(
      actionType: AuditActionType.backupInitiated,
      actionDescription: 'Triggered manual database backup snapshot: "$label"',
      targetRecord: newBackup.id,
    );

    _isCreatingBackup = false;
    notifyListeners();
    return OperationResult.ok(message: 'Manual backup snapshot ${newBackup.id} generated and encrypted (Simulated).');
  }

  Future<OperationResult<void>> executeSimulatedRestore(String backupId, String typedPhrase) async {
    _isRestoring = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 1500));

    final bkp = _seedData.backups.firstWhere((b) => b.id == backupId);

    _seedData.recordAudit(
      actionType: AuditActionType.backupRestored,
      actionDescription: 'RESTORED database from snapshot ${bkp.id} (${bkp.type})',
      targetRecord: bkp.id,
      severity: AuditSeverity.critical,
    );

    _isRestoring = false;
    notifyListeners();
    return OperationResult.ok(message: 'Simulated database restoration completed successfully.');
  }
}
