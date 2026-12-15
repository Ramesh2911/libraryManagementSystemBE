enum NotificationType {
  subscriptionExpiry,
  paymentFailure,
  maintenance,
  newFeature,
  systemAlert,
  generalAnnouncement,
}

class AnnouncementModel {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final String targetAudience; // "All Owners", "Pune & Mumbai", "Premium Tier", "Trial Users"
  final int recipientCount;
  final String priority; // "Normal", "High", "Critical"
  final List<String> channels; // ["In-App Push", "Email", "WhatsApp"]
  final DateTime createdAt;
  final DateTime? scheduledAt;
  final DateTime? sentAt;
  final bool isSent;
  final int simulatedDeliveredCount;
  final int simulatedFailedCount;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.targetAudience,
    required this.recipientCount,
    this.priority = 'Normal',
    this.channels = const ['In-App Push', 'Email'],
    required this.createdAt,
    this.scheduledAt,
    this.sentAt,
    this.isSent = false,
    this.simulatedDeliveredCount = 0,
    this.simulatedFailedCount = 0,
  });

  String get typeDisplayName {
    switch (type) {
      case NotificationType.subscriptionExpiry:
        return 'Subscription Expiry';
      case NotificationType.paymentFailure:
        return 'Payment Failure';
      case NotificationType.maintenance:
        return 'Maintenance Alert';
      case NotificationType.newFeature:
        return 'New Feature';
      case NotificationType.systemAlert:
        return 'System Alert';
      case NotificationType.generalAnnouncement:
        return 'General Announcement';
    }
  }

  AnnouncementModel copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    String? targetAudience,
    int? recipientCount,
    String? priority,
    List<String>? channels,
    DateTime? createdAt,
    DateTime? scheduledAt,
    DateTime? sentAt,
    bool? isSent,
    int? simulatedDeliveredCount,
    int? simulatedFailedCount,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      targetAudience: targetAudience ?? this.targetAudience,
      recipientCount: recipientCount ?? this.recipientCount,
      priority: priority ?? this.priority,
      channels: channels ?? this.channels,
      createdAt: createdAt ?? this.createdAt,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      sentAt: sentAt ?? this.sentAt,
      isSent: isSent ?? this.isSent,
      simulatedDeliveredCount: simulatedDeliveredCount ?? this.simulatedDeliveredCount,
      simulatedFailedCount: simulatedFailedCount ?? this.simulatedFailedCount,
    );
  }
}
