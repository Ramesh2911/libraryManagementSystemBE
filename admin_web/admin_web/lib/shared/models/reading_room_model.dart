enum ReadingRoomStatus {
  active,
  inactive,
  maintenance,
}

class CoordinatorModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String readingRoomId;
  final String readingRoomName;
  final String ownerId;
  final DateTime assignedDate;
  final bool isActive;

  const CoordinatorModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.readingRoomId,
    required this.readingRoomName,
    required this.ownerId,
    required this.assignedDate,
    this.isActive = true,
  });
}

class StudentSummaryModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String readingRoomId;
  final String readingRoomName;
  final String ownerId;
  final String seatNumber;
  final String shiftName; // e.g. "Morning 8am-2pm", "Evening", "Full Day"
  final DateTime admissionDate;
  final String feeStatus; // "Paid", "Pending", "Overdue"
  final double monthlyFee;

  const StudentSummaryModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.readingRoomId,
    required this.readingRoomName,
    required this.ownerId,
    required this.seatNumber,
    required this.shiftName,
    required this.admissionDate,
    required this.feeStatus,
    required this.monthlyFee,
  });
}

class ReadingRoomModel {
  final String id;
  final String name;
  final String code; // e.g. "RR-PUN-01"
  final String ownerId;
  final String ownerName;
  final String city;
  final String address;
  final String roomType; // "VIP/AC", "Normal/Non-AC", "AC + Non-AC"
  final int floorsCount;
  final int roomsCount;
  final int totalSeats;
  final int occupiedSeats;
  final int studentCount;
  final List<String> coordinatorNames;
  final ReadingRoomStatus status;
  final DateTime createdAt;
  final double monthlyRevenue;

  const ReadingRoomModel({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerId,
    required this.ownerName,
    required this.city,
    required this.address,
    required this.roomType,
    required this.floorsCount,
    required this.roomsCount,
    required this.totalSeats,
    required this.occupiedSeats,
    required this.studentCount,
    required this.coordinatorNames,
    required this.status,
    required this.createdAt,
    required this.monthlyRevenue,
  });

  int get vacantSeats => totalSeats - occupiedSeats;
  double get occupancyRate => totalSeats == 0 ? 0 : (occupiedSeats / totalSeats) * 100;

  String get statusDisplayName {
    switch (status) {
      case ReadingRoomStatus.active:
        return 'Active';
      case ReadingRoomStatus.inactive:
        return 'Inactive';
      case ReadingRoomStatus.maintenance:
        return 'Maintenance';
    }
  }

  ReadingRoomModel copyWith({
    String? id,
    String? name,
    String? code,
    String? ownerId,
    String? ownerName,
    String? city,
    String? address,
    String? roomType,
    int? floorsCount,
    int? roomsCount,
    int? totalSeats,
    int? occupiedSeats,
    int? studentCount,
    List<String>? coordinatorNames,
    ReadingRoomStatus? status,
    DateTime? createdAt,
    double? monthlyRevenue,
  }) {
    return ReadingRoomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      city: city ?? this.city,
      address: address ?? this.address,
      roomType: roomType ?? this.roomType,
      floorsCount: floorsCount ?? this.floorsCount,
      roomsCount: roomsCount ?? this.roomsCount,
      totalSeats: totalSeats ?? this.totalSeats,
      occupiedSeats: occupiedSeats ?? this.occupiedSeats,
      studentCount: studentCount ?? this.studentCount,
      coordinatorNames: coordinatorNames ?? this.coordinatorNames,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      monthlyRevenue: monthlyRevenue ?? this.monthlyRevenue,
    );
  }
}
