class InvoiceItemModel {
  final String description;
  final int quantity;
  final double unitPrice;
  final double amount;

  const InvoiceItemModel({
    required this.description,
    this.quantity = 1,
    required this.unitPrice,
    required this.amount,
  });
}

class InvoiceModel {
  final String id;
  final String invoiceNumber; // e.g. "SL-INV-2026-0891"
  final String ownerId;
  final String ownerName;
  final String businessName;
  final String ownerAddress;
  final String ownerGstin;
  final String subscriptionPlanName;
  final String billingPeriod;
  final DateTime issueDate;
  final DateTime dueDate;
  final List<InvoiceItemModel> items;
  final double subtotal;
  final double taxPercent; // 18% GST
  final double taxAmount;
  final double totalAmount;
  final String paymentStatus; // "Paid", "Pending", "Refunded"
  final String? paymentMethod;
  final String? transactionId;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.ownerId,
    required this.ownerName,
    required this.businessName,
    required this.ownerAddress,
    this.ownerGstin = '',
    required this.subscriptionPlanName,
    required this.billingPeriod,
    required this.issueDate,
    required this.dueDate,
    required this.items,
    required this.subtotal,
    this.taxPercent = 18.0,
    required this.taxAmount,
    required this.totalAmount,
    required this.paymentStatus,
    this.paymentMethod,
    this.transactionId,
  });

  InvoiceModel copyWith({
    String? id,
    String? invoiceNumber,
    String? ownerId,
    String? ownerName,
    String? businessName,
    String? ownerAddress,
    String? ownerGstin,
    String? subscriptionPlanName,
    String? billingPeriod,
    DateTime? issueDate,
    DateTime? dueDate,
    List<InvoiceItemModel>? items,
    double? subtotal,
    double? taxPercent,
    double? taxAmount,
    double? totalAmount,
    String? paymentStatus,
    String? paymentMethod,
    String? transactionId,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      businessName: businessName ?? this.businessName,
      ownerAddress: ownerAddress ?? this.ownerAddress,
      ownerGstin: ownerGstin ?? this.ownerGstin,
      subscriptionPlanName: subscriptionPlanName ?? this.subscriptionPlanName,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      issueDate: issueDate ?? this.issueDate,
      dueDate: dueDate ?? this.dueDate,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      taxPercent: taxPercent ?? this.taxPercent,
      taxAmount: taxAmount ?? this.taxAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId ?? this.transactionId,
    );
  }
}
