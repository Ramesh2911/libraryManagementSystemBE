enum AuditActionType {
  authLogin,
  authLogout,
  authFailed,
  ownerStatusChange,
  ownerPasswordReset,
  subscriptionUpdate,
  paymentRefund,
  dataExport,
  recordRestored,
  recordPermanentlyDeleted,
  supportModeEntered,
  supportModeExited,
  systemConfigChange,
  adminRoleUpdate,
  backupInitiated,
  backupRestored,
}

enum AuditSeverity {
  info,
  warning,
  critical,
}

class AuditLogModel {
  final String id;
  final DateTime timestamp;
  final String adminId;
  final String adminName;
  final AuditActionType actionType;
  final String actionDescription;
  final String targetRecord;
  final String? ownerId;
  final String? ownerName;
  final String ipAddress;
  final AuditSeverity severity;
  final Map<String, dynamic>? beforeValues;
  final Map<String, dynamic>? afterValues;
  final String statusOutcome; // "Success", "Failed", "Simulated"

  const AuditLogModel({
    required this.id,
    required this.timestamp,
    required this.adminId,
    required this.adminName,
    required this.actionType,
    required this.actionDescription,
    required this.targetRecord,
    this.ownerId,
    this.ownerName,
    required this.ipAddress,
    this.severity = AuditSeverity.info,
    this.beforeValues,
    this.afterValues,
    this.statusOutcome = 'Success',
  });

  String get actionTypeDisplayName {
    switch (actionType) {
      case AuditActionType.authLogin:
        return 'Admin Login';
      case AuditActionType.authLogout:
        return 'Admin Logout';
      case AuditActionType.authFailed:
        return 'Failed Login Attempt';
      case AuditActionType.ownerStatusChange:
        return 'Owner Status Changed';
      case AuditActionType.ownerPasswordReset:
        return 'Access Reset Triggered';
      case AuditActionType.subscriptionUpdate:
        return 'Subscription Modified';
      case AuditActionType.paymentRefund:
        return 'Payment Refunded';
      case AuditActionType.dataExport:
        return 'Data Export Generated';
      case AuditActionType.recordRestored:
        return 'Record Restored';
      case AuditActionType.recordPermanentlyDeleted:
        return 'Permanent Deletion';
      case AuditActionType.supportModeEntered:
        return 'Support Mode Entered';
      case AuditActionType.supportModeExited:
        return 'Support Mode Exited';
      case AuditActionType.systemConfigChange:
        return 'System Setting Changed';
      case AuditActionType.adminRoleUpdate:
        return 'Admin Role/Permission Changed';
      case AuditActionType.backupInitiated:
        return 'Backup Created';
      case AuditActionType.backupRestored:
        return 'Backup Restored';
    }
  }
}
