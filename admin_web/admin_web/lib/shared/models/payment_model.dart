enum PaymentStatus {
  successful,
  failed,
  pending,
  refunded,
}

class PaymentTransactionModel {
  final String id;
  final String transactionReference;
  final String ownerId;
  final String ownerName;
  final String subscriptionId;
  final String planName;
  final double amount;
  final String paymentMethod; // "Razorpay", "UPI", "Credit Card", "Net Banking", "Bank Transfer"
  final DateTime timestamp;
  final PaymentStatus status;
  final String? failureReason;
  final double? refundedAmount;
  final String? refundReason;
  final DateTime? refundedAt;
  final String? invoiceId;

  const PaymentTransactionModel({
    required this.id,
    required this.transactionReference,
    required this.ownerId,
    required this.ownerName,
    required this.subscriptionId,
    required this.planName,
    required this.amount,
    required this.paymentMethod,
    required this.timestamp,
    required this.status,
    this.failureReason,
    this.refundedAmount,
    this.refundReason,
    this.refundedAt,
    this.invoiceId,
  });

  String get statusDisplayName {
    switch (status) {
      case PaymentStatus.successful:
        return 'Successful';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.refunded:
        return 'Refunded';
    }
  }

  PaymentTransactionModel copyWith({
    String? id,
    String? transactionReference,
    String? ownerId,
    String? ownerName,
    String? subscriptionId,
    String? planName,
    double? amount,
    String? paymentMethod,
    DateTime? timestamp,
    PaymentStatus? status,
    String? failureReason,
    double? refundedAmount,
    String? refundReason,
    DateTime? refundedAt,
    String? invoiceId,
  }) {
    return PaymentTransactionModel(
      id: id ?? this.id,
      transactionReference: transactionReference ?? this.transactionReference,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      planName: planName ?? this.planName,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      failureReason: failureReason ?? this.failureReason,
      refundedAmount: refundedAmount ?? this.refundedAmount,
      refundReason: refundReason ?? this.refundReason,
      refundedAt: refundedAt ?? this.refundedAt,
      invoiceId: invoiceId ?? this.invoiceId,
    );
  }
}
