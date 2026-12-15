import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/subscription_model.dart';

class SubscriptionsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedStatus = 'All Statuses';
  String _selectedPlan = 'All Plans';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  SubscriptionModel? _selectedSubscription;

  String get searchQuery => _searchQuery;
  String get selectedStatus => _selectedStatus;
  String get selectedPlan => _selectedPlan;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  SubscriptionModel? get selectedSubscription => _selectedSubscription;

  List<SubscriptionPlanModel> get plans => _seedData.plans;
  List<SubscriptionCouponModel> get coupons => _seedData.coupons;

  List<SubscriptionModel> get filteredSubscriptions {
    return _seedData.subscriptions.where((sub) {
      final matchesSearch = _searchQuery.isEmpty ||
          sub.ownerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sub.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sub.planName.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus = _selectedStatus == 'All Statuses' ||
          sub.statusDisplayName.toLowerCase() == _selectedStatus.toLowerCase();

      final matchesPlan = _selectedPlan == 'All Plans' ||
          sub.planName.toLowerCase() == _selectedPlan.toLowerCase();

      return matchesSearch && matchesStatus && matchesPlan;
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

  void setPlanFilter(String p) {
    _selectedPlan = p;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedStatus = 'All Statuses';
    _selectedPlan = 'All Plans';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectSubscription(SubscriptionModel s) {
    _selectedSubscription = s;
    notifyListeners();
  }

  Future<OperationResult<void>> extendSubscription(String subId, int days) async {
    final index = _seedData.subscriptions.indexWhere((s) => s.id == subId);
    if (index == -1) return OperationResult.fail(message: 'Subscription not found');

    final sub = _seedData.subscriptions[index];
    final newExpiry = sub.expiryDate.add(Duration(days: days));
    final updated = sub.copyWith(
      expiryDate: newExpiry,
      status: SubscriptionStatus.active,
    );
    _seedData.subscriptions[index] = updated;
    if (_selectedSubscription?.id == subId) {
      _selectedSubscription = updated;
    }

    _seedData.recordAudit(
      actionType: AuditActionType.subscriptionUpdate,
      actionDescription: 'Extended subscription $subId (${sub.ownerName}) by $days days to ${newExpiry.toIso8601String()}',
      targetRecord: subId,
      ownerId: sub.ownerId,
      ownerName: sub.ownerName,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Subscription extended by $days days successfully (Simulated).');
  }

  Future<OperationResult<void>> savePlan(SubscriptionPlanModel plan, {bool isNew = false}) async {
    if (isNew) {
      _seedData.plans.add(plan);
    } else {
      final index = _seedData.plans.indexWhere((p) => p.id == plan.id);
      if (index != -1) {
        _seedData.plans[index] = plan;
      }
    }

    _seedData.recordAudit(
      actionType: AuditActionType.systemConfigChange,
      actionDescription: '${isNew ? "Created" : "Updated"} subscription plan: ${plan.name} (Monthly: ₹${plan.monthlyPrice})',
      targetRecord: plan.id,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Plan "${plan.name}" saved successfully (Simulated).');
  }

  Future<OperationResult<void>> addCoupon(SubscriptionCouponModel coupon) async {
    _seedData.coupons.add(coupon);
    _seedData.recordAudit(
      actionType: AuditActionType.systemConfigChange,
      actionDescription: 'Created promo coupon "${coupon.code}" (${coupon.discountPercent}% off)',
      targetRecord: coupon.id,
    );
    notifyListeners();
    return OperationResult.ok(message: 'Coupon "${coupon.code}" activated.');
  }
}
