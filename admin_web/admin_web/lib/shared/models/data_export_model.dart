enum ExportJobStatus {
  queued,
  processing,
  completed,
  failed,
}

class ExportJobModel {
  final String id;
  final String exportType;
  final String ownerId;
  final String ownerName;
  final String? readingRoomId;
  final String? readingRoomName;
  final String format; // "PDF", "CSV", "Excel"
  final String dateRangeScope; // e.g. "Last 30 Days", "Full FY 2025-26"
  final String requestedByAdmin;
  final DateTime requestedAt;
  final DateTime? completedAt;
  final ExportJobStatus status;
  final int fileSizeBytes;
  final int recordCount;
  final String downloadFileName;

  const ExportJobModel({
    required this.id,
    required this.exportType,
    required this.ownerId,
    required this.ownerName,
    this.readingRoomId,
    this.readingRoomName,
    required this.format,
    required this.dateRangeScope,
    required this.requestedByAdmin,
    required this.requestedAt,
    this.completedAt,
    required this.status,
    required this.fileSizeBytes,
    required this.recordCount,
    required this.downloadFileName,
  });

  String get statusDisplayName {
    switch (status) {
      case ExportJobStatus.queued:
        return 'Queued';
      case ExportJobStatus.processing:
        return 'Processing';
      case ExportJobStatus.completed:
        return 'Completed';
      case ExportJobStatus.failed:
        return 'Failed';
    }
  }

  ExportJobModel copyWith({
    String? id,
    String? exportType,
    String? ownerId,
    String? ownerName,
    String? readingRoomId,
    String? readingRoomName,
    String? format,
    String? dateRangeScope,
    String? requestedByAdmin,
    DateTime? requestedAt,
    DateTime? completedAt,
    ExportJobStatus? status,
    int? fileSizeBytes,
    int? recordCount,
    String? downloadFileName,
  }) {
    return ExportJobModel(
      id: id ?? this.id,
      exportType: exportType ?? this.exportType,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      readingRoomId: readingRoomId ?? this.readingRoomId,
      readingRoomName: readingRoomName ?? this.readingRoomName,
      format: format ?? this.format,
      dateRangeScope: dateRangeScope ?? this.dateRangeScope,
      requestedByAdmin: requestedByAdmin ?? this.requestedByAdmin,
      requestedAt: requestedAt ?? this.requestedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      recordCount: recordCount ?? this.recordCount,
      downloadFileName: downloadFileName ?? this.downloadFileName,
    );
  }
}
