class DeletedRecordModel {
  final String id;
  final String recordType; // "Student", "Admission", "Payment", "Expense", "Seat", "Coordinator"
  final String recordTitle;
  final String ownerId;
  final String ownerName;
  final String? readingRoomId;
  final String? readingRoomName;
  final DateTime deletedAt;
  final String deletedBy; // "Owner (Portal)", "Coordinator (Mobile)", "Admin Action"
  final String reason;
  final bool isEligibleForRecovery;
  final int retentionDaysRemaining;
  final Map<String, dynamic> snapshotData;
  final bool isRestored;
  final bool isPermanentlyDeleted;

  const DeletedRecordModel({
    required this.id,
    required this.recordType,
    required this.recordTitle,
    required this.ownerId,
    required this.ownerName,
    this.readingRoomId,
    this.readingRoomName,
    required this.deletedAt,
    required this.deletedBy,
    required this.reason,
    this.isEligibleForRecovery = true,
    required this.retentionDaysRemaining,
    required this.snapshotData,
    this.isRestored = false,
    this.isPermanentlyDeleted = false,
  });

  DeletedRecordModel copyWith({
    String? id,
    String? recordType,
    String? recordTitle,
    String? ownerId,
    String? ownerName,
    String? readingRoomId,
    String? readingRoomName,
    DateTime? deletedAt,
    String? deletedBy,
    String? reason,
    bool? isEligibleForRecovery,
    int? retentionDaysRemaining,
    Map<String, dynamic>? snapshotData,
    bool? isRestored,
    bool? isPermanentlyDeleted,
  }) {
    return DeletedRecordModel(
      id: id ?? this.id,
      recordType: recordType ?? this.recordType,
      recordTitle: recordTitle ?? this.recordTitle,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      readingRoomId: readingRoomId ?? this.readingRoomId,
      readingRoomName: readingRoomName ?? this.readingRoomName,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedBy: deletedBy ?? this.deletedBy,
      reason: reason ?? this.reason,
      isEligibleForRecovery: isEligibleForRecovery ?? this.isEligibleForRecovery,
      retentionDaysRemaining: retentionDaysRemaining ?? this.retentionDaysRemaining,
      snapshotData: snapshotData ?? this.snapshotData,
      isRestored: isRestored ?? this.isRestored,
      isPermanentlyDeleted: isPermanentlyDeleted ?? this.isPermanentlyDeleted,
    );
  }
}
