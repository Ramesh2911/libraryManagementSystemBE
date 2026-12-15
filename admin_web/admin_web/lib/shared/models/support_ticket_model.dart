enum TicketPriority {
  low,
  medium,
  high,
  critical,
}

enum TicketStatus {
  newTicket,
  inProgress,
  waitingForOwner,
  resolved,
  closed,
}

class SupportMessageModel {
  final String id;
  final String senderType; // "Owner", "SupportAdmin", "System"
  final String senderName;
  final String message;
  final DateTime timestamp;
  final List<String> attachments;

  const SupportMessageModel({
    required this.id,
    required this.senderType,
    required this.senderName,
    required this.message,
    required this.timestamp,
    this.attachments = const [],
  });
}

class InternalNoteModel {
  final String id;
  final String authorAdminName;
  final String note;
  final DateTime timestamp;

  const InternalNoteModel({
    required this.id,
    required this.authorAdminName,
    required this.note,
    required this.timestamp,
  });
}

class SupportTicketModel {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerMobile;
  final String ownerWhatsapp;
  final String? readingRoomId;
  final String? readingRoomName;
  final String category; // "Payment", "Seat", "Student", "Login", "Report", "Other"
  final String subject;
  final String description;
  final TicketPriority priority;
  final TicketStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? assignedAdminName;
  final String escalationTier; // "Tier 1 - General", "Tier 2 - Senior Support", "Tier 3 - Engineering"
  final List<SupportMessageModel> messages;
  final List<InternalNoteModel> internalNotes;
  final List<String> attachments;

  const SupportTicketModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerMobile,
    required this.ownerWhatsapp,
    this.readingRoomId,
    this.readingRoomName,
    required this.category,
    required this.subject,
    required this.description,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.assignedAdminName,
    this.escalationTier = 'Tier 1 - General',
    this.messages = const [],
    this.internalNotes = const [],
    this.attachments = const [],
  });

  String get priorityDisplayName {
    switch (priority) {
      case TicketPriority.low:
        return 'Low';
      case TicketPriority.medium:
        return 'Medium';
      case TicketPriority.high:
        return 'High';
      case TicketPriority.critical:
        return 'Critical';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case TicketStatus.newTicket:
        return 'New';
      case TicketStatus.inProgress:
        return 'In Progress';
      case TicketStatus.waitingForOwner:
        return 'Waiting for Owner';
      case TicketStatus.resolved:
        return 'Resolved';
      case TicketStatus.closed:
        return 'Closed';
    }
  }

  SupportTicketModel copyWith({
    String? id,
    String? ownerId,
    String? ownerName,
    String? ownerMobile,
    String? ownerWhatsapp,
    String? readingRoomId,
    String? readingRoomName,
    String? category,
    String? subject,
    String? description,
    TicketPriority? priority,
    TicketStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? assignedAdminName,
    String? escalationTier,
    List<SupportMessageModel>? messages,
    List<InternalNoteModel>? internalNotes,
    List<String>? attachments,
  }) {
    return SupportTicketModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerMobile: ownerMobile ?? this.ownerMobile,
      ownerWhatsapp: ownerWhatsapp ?? this.ownerWhatsapp,
      readingRoomId: readingRoomId ?? this.readingRoomId,
      readingRoomName: readingRoomName ?? this.readingRoomName,
      category: category ?? this.category,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedAdminName: assignedAdminName ?? this.assignedAdminName,
      escalationTier: escalationTier ?? this.escalationTier,
      messages: messages ?? this.messages,
      internalNotes: internalNotes ?? this.internalNotes,
      attachments: attachments ?? this.attachments,
    );
  }
}
