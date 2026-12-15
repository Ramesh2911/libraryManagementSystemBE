import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/payment_model.dart';

class PaymentsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedStatus = 'All Statuses';
  String _selectedMethod = 'All Methods';
  DateTimeRange? _selectedDateRange;
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  PaymentTransactionModel? _selectedPayment;

  String get searchQuery => _searchQuery;
  String get selectedStatus => _selectedStatus;
  String get selectedMethod => _selectedMethod;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  PaymentTransactionModel? get selectedPayment => _selectedPayment;

  List<PaymentTransactionModel> get filteredPayments {
    return _seedData.payments.where((p) {
      final matchesSearch = _searchQuery.isEmpty ||
          p.transactionReference.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.id.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus = _selectedStatus == 'All Statuses' ||
          p.statusDisplayName.toLowerCase() == _selectedStatus.toLowerCase();

      final matchesMethod = _selectedMethod == 'All Methods' ||
          p.paymentMethod.toLowerCase().contains(_selectedMethod.toLowerCase());

      return matchesSearch && matchesStatus && matchesMethod;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(String s) {
    _selectedStatus = s;
    _currentPage = 1;
    notifyListeners();
  }

  void setMethodFilter(String m) {
    _selectedMethod = m;
    _currentPage = 1;
    notifyListeners();
  }

  void setDateRange(DateTimeRange? range) {
    _selectedDateRange = range;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedStatus = 'All Statuses';
    _selectedMethod = 'All Methods';
    _selectedDateRange = null;
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectPayment(PaymentTransactionModel p) {
    _selectedPayment = p;
    notifyListeners();
  }

  Future<OperationResult<void>> processSimulatedRefund(
    String transactionId, {
    required double refundAmount,
    required String reason,
  }) async {
    final index = _seedData.payments.indexWhere((p) => p.id == transactionId);
    if (index == -1) return OperationResult.fail(message: 'Transaction not found');

    final txn = _seedData.payments[index];
    final updated = txn.copyWith(
      status: PaymentStatus.refunded,
      refundedAmount: refundAmount,
      refundReason: reason,
      refundedAt: DateTime.now(),
    );
    _seedData.payments[index] = updated;
    if (_selectedPayment?.id == transactionId) {
      _selectedPayment = updated;
    }

    _seedData.recordAudit(
      actionType: AuditActionType.paymentRefund,
      actionDescription: 'Processed refund of ₹$refundAmount for txn ${txn.transactionReference} (${txn.ownerName}). Reason: $reason',
      targetRecord: txn.id,
      ownerId: txn.ownerId,
      ownerName: txn.ownerName,
      severity: AuditSeverity.warning,
      beforeValues: {'amount': txn.amount, 'status': txn.status.name},
      afterValues: {'refundedAmount': refundAmount, 'status': 'refunded', 'reason': reason},
    );

    notifyListeners();
    return OperationResult.ok(message: 'Simulated refund of ₹$refundAmount recorded in ledger.');
  }
}
