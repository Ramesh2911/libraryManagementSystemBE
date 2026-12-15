class DashboardMetricsModel {
  // Owners
  final int totalOwners;
  final int activeOwners;
  final int inactiveOwners;
  final int suspendedOwners;
  final int blockedOwners;
  final int newOwnersThisMonth;

  // Reading Rooms
  final int totalReadingRooms;
  final int activeReadingRooms;
  final int inactiveReadingRooms;

  // Seats & Users
  final int totalUsers;
  final int totalSeats;
  final int occupiedSeats;
  final int vacantSeats;

  // Subscriptions
  final int activeSubscriptions;
  final int trialSubscriptions;
  final int expiringSubscriptions;
  final int expiredSubscriptions;
  final int suspendedSubscriptions;

  // Revenue
  final double monthlyRevenue;
  final double yearlyRevenue;
  final double subscriptionRevenue;
  final double mrr;
  final double arr;
  final double churnRate;

  // Payments
  final int successfulPayments;
  final int failedPayments;
  final int pendingPayments;
  final int refundedPayments;

  // Support
  final int newTickets;
  final int openTickets;
  final int highPriorityTickets;
  final int unresolvedTickets;

  const DashboardMetricsModel({
    required this.totalOwners,
    required this.activeOwners,
    required this.inactiveOwners,
    required this.suspendedOwners,
    required this.blockedOwners,
    required this.newOwnersThisMonth,
    required this.totalReadingRooms,
    required this.activeReadingRooms,
    required this.inactiveReadingRooms,
    required this.totalUsers,
    required this.totalSeats,
    required this.occupiedSeats,
    required this.vacantSeats,
    required this.activeSubscriptions,
    required this.trialSubscriptions,
    required this.expiringSubscriptions,
    required this.expiredSubscriptions,
    required this.suspendedSubscriptions,
    required this.monthlyRevenue,
    required this.yearlyRevenue,
    required this.subscriptionRevenue,
    required this.mrr,
    required this.arr,
    required this.churnRate,
    required this.successfulPayments,
    required this.failedPayments,
    required this.pendingPayments,
    required this.refundedPayments,
    required this.newTickets,
    required this.openTickets,
    required this.highPriorityTickets,
    required this.unresolvedTickets,
  });

  double get seatOccupancyRate => totalSeats == 0 ? 0 : (occupiedSeats / totalSeats) * 100;
}
