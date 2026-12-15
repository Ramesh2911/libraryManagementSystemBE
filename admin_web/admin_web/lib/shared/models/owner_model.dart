enum OwnerStatus {
  active,
  inactive,
  suspended,
  blocked,
}

class OwnerModel {
  final String id;
  final String name;
  final String businessName;
  final String email;
  final String phone;
  final String city;
  final String address;
  final DateTime registrationDate;
  final OwnerStatus status;
  final String subscriptionPlanId;
  final String subscriptionPlanName;
  final String subscriptionStatus; // Active, Trial, Expiring, Expired, Suspended
  final int readingRoomsCount;
  final int totalSeats;
  final int occupiedSeats;
  final int totalStudents;
  final DateTime? lastActiveAt;
  final String notes;

  const OwnerModel({
    required this.id,
    required this.name,
    required this.businessName,
    required this.email,
    required this.phone,
    required this.city,
    required this.address,
    required this.registrationDate,
    required this.status,
    required this.subscriptionPlanId,
    required this.subscriptionPlanName,
    required this.subscriptionStatus,
    required this.readingRoomsCount,
    required this.totalSeats,
    required this.occupiedSeats,
    required this.totalStudents,
    this.lastActiveAt,
    this.notes = '',
  });

  String get statusDisplayName {
    switch (status) {
      case OwnerStatus.active:
        return 'Active';
      case OwnerStatus.inactive:
        return 'Inactive';
      case OwnerStatus.suspended:
        return 'Suspended';
      case OwnerStatus.blocked:
        return 'Blocked';
    }
  }

  OwnerModel copyWith({
    String? id,
    String? name,
    String? businessName,
    String? email,
    String? phone,
    String? city,
    String? address,
    DateTime? registrationDate,
    OwnerStatus? status,
    String? subscriptionPlanId,
    String? subscriptionPlanName,
    String? subscriptionStatus,
    int? readingRoomsCount,
    int? totalSeats,
    int? occupiedSeats,
    int? totalStudents,
    DateTime? lastActiveAt,
    String? notes,
  }) {
    return OwnerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      businessName: businessName ?? this.businessName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      address: address ?? this.address,
      registrationDate: registrationDate ?? this.registrationDate,
      status: status ?? this.status,
      subscriptionPlanId: subscriptionPlanId ?? this.subscriptionPlanId,
      subscriptionPlanName: subscriptionPlanName ?? this.subscriptionPlanName,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      readingRoomsCount: readingRoomsCount ?? this.readingRoomsCount,
      totalSeats: totalSeats ?? this.totalSeats,
      occupiedSeats: occupiedSeats ?? this.occupiedSeats,
      totalStudents: totalStudents ?? this.totalStudents,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      notes: notes ?? this.notes,
    );
  }
}
