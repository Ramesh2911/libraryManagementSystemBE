enum BackupStatus {
  completed,
  inProgress,
  failed,
}

class BackupRecordModel {
  final String id;
  final DateTime timestamp;
  final String type; // "Automated Daily", "Weekly Full", "Manual Snapshot", "Pre-Migration Snapshot"
  final BackupStatus status;
  final int fileSizeBytes;
  final int durationSeconds;
  final String checksumSha256;
  final String storageLocation;
  final String triggeredBy;

  const BackupRecordModel({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.status,
    required this.fileSizeBytes,
    required this.durationSeconds,
    required this.checksumSha256,
    required this.storageLocation,
    required this.triggeredBy,
  });

  String get statusDisplayName {
    switch (status) {
      case BackupStatus.completed:
        return 'Completed';
      case BackupStatus.inProgress:
        return 'In Progress';
      case BackupStatus.failed:
        return 'Failed';
    }
  }
}

class SystemAlertModel {
  final String id;
  final DateTime timestamp;
  final String title;
  final String description;
  final String severity; // "Info", "Warning", "Critical"
  final String component; // "Database", "Razorpay Gateway", "S3 Storage", "Cron Scheduler"
  final bool isResolved;

  const SystemAlertModel({
    required this.id,
    required this.timestamp,
    required this.title,
    required this.description,
    required this.severity,
    required this.component,
    this.isResolved = false,
  });

  SystemAlertModel copyWith({
    String? id,
    DateTime? timestamp,
    String? title,
    String? description,
    String? severity,
    String? component,
    bool? isResolved,
  }) {
    return SystemAlertModel(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      title: title ?? this.title,
      description: description ?? this.description,
      severity: severity ?? this.severity,
      component: component ?? this.component,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}

class SystemHealthItem {
  final String name;
  final String status; // "Healthy", "Degraded", "Offline"
  final int latencyMs;
  final String details;

  const SystemHealthItem({
    required this.name,
    required this.status,
    required this.latencyMs,
    required this.details,
  });
}
