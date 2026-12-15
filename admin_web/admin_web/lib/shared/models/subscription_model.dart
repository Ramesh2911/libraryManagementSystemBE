enum SubscriptionStatus {
  active,
  trial,
  expiring,
  expired,
  suspended,
}

class SubscriptionPlanModel {
  final String id;
  final String name;
  final String description;
  final double monthlyPrice;
  final double yearlyPrice;
  final int trialDurationDays;
  final int readingRoomLimit;
  final int seatLimit;
  final int coordinatorLimit;
  final int studentLimit;
  final bool isActive;
  final bool isPopular;
  final List<String> features;

  const SubscriptionPlanModel({
    required this.id,
    required this.name,
    required this.description,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.trialDurationDays,
    required this.readingRoomLimit,
    required this.seatLimit,
    required this.coordinatorLimit,
    required this.studentLimit,
    this.isActive = true,
    this.isPopular = false,
    this.features = const [],
  });

  SubscriptionPlanModel copyWith({
    String? id,
    String? name,
    String? description,
    double? monthlyPrice,
    double? yearlyPrice,
    int? trialDurationDays,
    int? readingRoomLimit,
    int? seatLimit,
    int? coordinatorLimit,
    int? studentLimit,
    bool? isActive,
    bool? isPopular,
    List<String>? features,
  }) {
    return SubscriptionPlanModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      monthlyPrice: monthlyPrice ?? this.monthlyPrice,
      yearlyPrice: yearlyPrice ?? this.yearlyPrice,
      trialDurationDays: trialDurationDays ?? this.trialDurationDays,
      readingRoomLimit: readingRoomLimit ?? this.readingRoomLimit,
      seatLimit: seatLimit ?? this.seatLimit,
      coordinatorLimit: coordinatorLimit ?? this.coordinatorLimit,
      studentLimit: studentLimit ?? this.studentLimit,
      isActive: isActive ?? this.isActive,
      isPopular: isPopular ?? this.isPopular,
      features: features ?? this.features,
    );
  }
}

class SubscriptionModel {
  final String id;
  final String ownerId;
  final String ownerName;
  final String planId;
  final String planName;
  final String billingPeriod; // "Monthly" or "Yearly"
  final double price;
  final DateTime startDate;
  final DateTime expiryDate;
  final SubscriptionStatus status;
  final bool isTrial;
  final bool autoRenew;
  final DateTime? lastPaymentDate;

  const SubscriptionModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.planId,
    required this.planName,
    required this.billingPeriod,
    required this.price,
    required this.startDate,
    required this.expiryDate,
    required this.status,
    this.isTrial = false,
    this.autoRenew = true,
    this.lastPaymentDate,
  });

  int get daysRemaining {
    final diff = expiryDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  String get statusDisplayName {
    switch (status) {
      case SubscriptionStatus.active:
        return 'Active';
      case SubscriptionStatus.trial:
        return 'Trial';
      case SubscriptionStatus.expiring:
        return 'Expiring';
      case SubscriptionStatus.expired:
        return 'Expired';
      case SubscriptionStatus.suspended:
        return 'Suspended';
    }
  }

  SubscriptionModel copyWith({
    String? id,
    String? ownerId,
    String? ownerName,
    String? planId,
    String? planName,
    String? billingPeriod,
    double? price,
    DateTime? startDate,
    DateTime? expiryDate,
    SubscriptionStatus? status,
    bool? isTrial,
    bool? autoRenew,
    DateTime? lastPaymentDate,
  }) {
    return SubscriptionModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      planId: planId ?? this.planId,
      planName: planName ?? this.planName,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      price: price ?? this.price,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      isTrial: isTrial ?? this.isTrial,
      autoRenew: autoRenew ?? this.autoRenew,
      lastPaymentDate: lastPaymentDate ?? this.lastPaymentDate,
    );
  }
}

class SubscriptionCouponModel {
  final String id;
  final String code;
  final String description;
  final double discountPercent;
  final int maxUses;
  final int usedCount;
  final DateTime validUntil;
  final bool isActive;

  const SubscriptionCouponModel({
    required this.id,
    required this.code,
    required this.description,
    required this.discountPercent,
    required this.maxUses,
    required this.usedCount,
    required this.validUntil,
    this.isActive = true,
  });

  SubscriptionCouponModel copyWith({
    String? id,
    String? code,
    String? description,
    double? discountPercent,
    int? maxUses,
    int? usedCount,
    DateTime? validUntil,
    bool? isActive,
  }) {
    return SubscriptionCouponModel(
      id: id ?? this.id,
      code: code ?? this.code,
      description: description ?? this.description,
      discountPercent: discountPercent ?? this.discountPercent,
      maxUses: maxUses ?? this.maxUses,
      usedCount: usedCount ?? this.usedCount,
      validUntil: validUntil ?? this.validUntil,
      isActive: isActive ?? this.isActive,
    );
  }
}
