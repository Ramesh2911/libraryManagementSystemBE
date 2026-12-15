import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/validation_helpers.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/subscription_model.dart';
import '../providers/subscriptions_provider.dart';

class SubscriptionDetailsScreen extends StatelessWidget {
  const SubscriptionDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subs = Provider.of<SubscriptionsProvider>(context);
    final sub = subs.selectedSubscription ?? subs.filteredSubscriptions.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.subscriptionDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: '${sub.planName} (${sub.id})',
            subtitle: 'Owned by ${sub.ownerName} • Billing: ${sub.billingPeriod}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Subscriptions', route: AdminRouteNames.subscriptions),
              BreadcrumbItem(label: sub.id),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () async {
                  final res = await AdminConfirmationDialog.show(
                    context,
                    title: 'Extend Subscription',
                    message: 'Add 14 complimentary days to this plan for ${sub.ownerName}?',
                    confirmLabel: 'Extend 14 Days',
                  );
                  if (res != null && res['confirmed'] == true) {
                    final r = await subs.extendSubscription(sub.id, 14);
                    if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                  }
                },
                icon: const Icon(Icons.more_time, size: 16),
                label: const Text('Extend Grace Days'),
              ),
            ],
          ),
          AdminDetailPanel(
            title: 'Subscription Tenure & Configuration',
            items: [
              DetailFieldItem(label: 'Subscription ID', value: sub.id),
              DetailFieldItem(label: 'Owner Name', value: sub.ownerName),
              DetailFieldItem(label: 'Owner ID', value: sub.ownerId),
              DetailFieldItem(label: 'Plan Tier', value: sub.planName),
              DetailFieldItem(label: 'Billing Period', value: sub.billingPeriod),
              DetailFieldItem(label: 'Plan Price', value: CurrencyFormatters.formatINR(sub.price)),
              DetailFieldItem(label: 'Start Date', value: DateFormatters.formatDate(sub.startDate)),
              DetailFieldItem(label: 'Expiry Date', value: DateFormatters.formatDate(sub.expiryDate)),
              DetailFieldItem(label: 'Days Remaining', value: '${sub.daysRemaining} days'),
              DetailFieldItem(label: 'License Status', value: sub.statusDisplayName, customValue: AdminStatusBadge(status: sub.statusDisplayName)),
              DetailFieldItem(label: 'Auto Renewal', value: sub.autoRenew ? 'Enabled (E-NACH)' : 'Disabled'),
              DetailFieldItem(label: 'Trial License', value: sub.isTrial ? 'Yes (Trial Account)' : 'No (Commercial License)'),
            ],
          ),
        ],
      ),
    );
  }
}

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subs = Provider.of<SubscriptionsProvider>(context);
    final plans = subs.plans;

    return AdminScaffold(
      currentRoute: AdminRouteNames.subscriptionPlans,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Subscription Plans & Tier Limits',
            subtitle: 'Configure SaaS pricing tiers, reading room quotas, seat limits and feature allocations',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Subscriptions', route: AdminRouteNames.subscriptions),
              BreadcrumbItem(label: 'Plans & Limits'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AdminRouteNames.subscriptionPlanCreateEdit);
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Create New Plan'),
              ),
            ],
          ),
          ...plans.map((p) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: AdminSectionCard(
                title: p.name,
                subtitle: p.description,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (p.isPopular)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: AdminColors.primaryLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('POPULAR', style: AdminTextStyles.caption.copyWith(color: AdminColors.primary, fontWeight: FontWeight.bold)),
                      ),
                    AdminStatusBadge(status: p.isActive ? 'Active Plan' : 'Archived'),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${CurrencyFormatters.formatINR(p.monthlyPrice)} / month',
                          style: AdminTextStyles.h2.copyWith(color: AdminColors.primary),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'or ${CurrencyFormatters.formatINR(p.yearlyPrice)} / year',
                          style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: AdminColors.border, height: 1),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        _QuotaPill('Reading Rooms Limit', '${p.readingRoomLimit} Rooms'),
                        _QuotaPill('Max Seats', '${p.seatLimit} Seats'),
                        _QuotaPill('Coordinators Limit', '${p.coordinatorLimit} Staff'),
                        _QuotaPill('Students Capacity', '${p.studentLimit} Students'),
                        if (p.trialDurationDays > 0)
                          _QuotaPill('Free Trial Days', '${p.trialDurationDays} Days'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: p.features.map((f) {
                        return Chip(
                          label: Text(f, style: AdminTextStyles.caption),
                          backgroundColor: AdminColors.surfaceVariant,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _QuotaPill(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AdminTextStyles.caption),
        const SizedBox(height: 2),
        Text(value, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class CreateEditPlanScreen extends StatefulWidget {
  final SubscriptionPlanModel? existingPlan;

  const CreateEditPlanScreen({super.key, this.existingPlan});

  @override
  State<CreateEditPlanScreen> createState() => _CreateEditPlanScreenState();
}

class _CreateEditPlanScreenState extends State<CreateEditPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _monthlyPriceCtrl;
  late TextEditingController _yearlyPriceCtrl;
  late TextEditingController _trialDaysCtrl;
  late TextEditingController _roomLimitCtrl;
  late TextEditingController _seatLimitCtrl;
  late TextEditingController _coordLimitCtrl;
  late TextEditingController _studentLimitCtrl;
  bool _isPopular = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existingPlan;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _monthlyPriceCtrl = TextEditingController(text: p != null ? '${p.monthlyPrice.toInt()}' : '2499');
    _yearlyPriceCtrl = TextEditingController(text: p != null ? '${p.yearlyPrice.toInt()}' : '24990');
    _trialDaysCtrl = TextEditingController(text: p != null ? '${p.trialDurationDays}' : '0');
    _roomLimitCtrl = TextEditingController(text: p != null ? '${p.readingRoomLimit}' : '5');
    _seatLimitCtrl = TextEditingController(text: p != null ? '${p.seatLimit}' : '400');
    _coordLimitCtrl = TextEditingController(text: p != null ? '${p.coordinatorLimit}' : '10');
    _studentLimitCtrl = TextEditingController(text: p != null ? '${p.studentLimit}' : '1000');
    _isPopular = p?.isPopular ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _monthlyPriceCtrl.dispose();
    _yearlyPriceCtrl.dispose();
    _trialDaysCtrl.dispose();
    _roomLimitCtrl.dispose();
    _seatLimitCtrl.dispose();
    _coordLimitCtrl.dispose();
    _studentLimitCtrl.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_formKey.currentState?.validate() ?? false) {
      final isNew = widget.existingPlan == null;
      final newPlan = SubscriptionPlanModel(
        id: widget.existingPlan?.id ?? 'PLAN-${DateTime.now().millisecondsSinceEpoch}',
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        monthlyPrice: double.parse(_monthlyPriceCtrl.text.trim()),
        yearlyPrice: double.parse(_yearlyPriceCtrl.text.trim()),
        trialDurationDays: int.parse(_trialDaysCtrl.text.trim()),
        readingRoomLimit: int.parse(_roomLimitCtrl.text.trim()),
        seatLimit: int.parse(_seatLimitCtrl.text.trim()),
        coordinatorLimit: int.parse(_coordLimitCtrl.text.trim()),
        studentLimit: int.parse(_studentLimitCtrl.text.trim()),
        isPopular: _isPopular,
        features: const ['LIBWORK Core', 'Custom Branding', 'GST Receipts', 'WhatsApp Alerts'],
      );

      final subs = Provider.of<SubscriptionsProvider>(context, listen: false);
      final r = await subs.savePlan(newPlan, isNew: isNew);
      if (mounted) {
        DemoNotificationService.showSuccess(context, r.message);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      currentRoute: AdminRouteNames.subscriptionPlanCreateEdit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminPageHeader(
              title: widget.existingPlan == null ? 'Create Subscription Plan' : 'Edit Subscription Plan',
              subtitle: 'Specify commercial pricing limits and operational caps for this SaaS tier',
              breadcrumbs: const [
                BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
                BreadcrumbItem(label: 'Subscriptions', route: AdminRouteNames.subscriptions),
                BreadcrumbItem(label: 'Plans', route: AdminRouteNames.subscriptionPlans),
                BreadcrumbItem(label: 'Plan Editor'),
              ],
              actions: [
                OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton.icon(
                  onPressed: _handleSave,
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Save Plan Tier'),
                ),
              ],
            ),
            AdminSectionCard(
              title: 'General Plan Information',
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    validator: (v) => ValidationHelpers.validateRequired(v, 'Plan Name'),
                    style: AdminTextStyles.bodySmall,
                    decoration: const InputDecoration(labelText: 'Plan Name (e.g. Campus Pro)'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descCtrl,
                    style: AdminTextStyles.bodySmall,
                    decoration: const InputDecoration(labelText: 'Plan Marketing Description'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AdminSectionCard(
              title: 'Pricing & Trial Duration',
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _monthlyPriceCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Monthly Price'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Monthly Price (₹)'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _yearlyPriceCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Yearly Price'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Yearly Price (₹)'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _trialDaysCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Trial Days'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Trial Duration (Days)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AdminSectionCard(
              title: 'Operational Limits & Tenant Quotas',
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _roomLimitCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Reading Room Limit'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Max Reading Rooms'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _seatLimitCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Seat Limit'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Max Seats Limit'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _coordLimitCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Coordinator Limit'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Max Coordinators'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _studentLimitCtrl,
                      validator: (v) => ValidationHelpers.validateNumber(v, 'Student Limit'),
                      style: AdminTextStyles.bodySmall,
                      decoration: const InputDecoration(labelText: 'Max Students'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionCouponsScreen extends StatelessWidget {
  const SubscriptionCouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subs = Provider.of<SubscriptionsProvider>(context);
    final coupons = subs.coupons;

    return AdminScaffold(
      currentRoute: AdminRouteNames.subscriptionCoupons,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Subscription Coupons & Promo Offers',
            subtitle: 'Discount vouchers and promotional campaigns for library owners',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Subscriptions', route: AdminRouteNames.subscriptions),
              BreadcrumbItem(label: 'Coupons'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () => _showAddCouponDialog(context, subs),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Create Promo Code'),
              ),
            ],
          ),
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('PROMO CODE')),
              DataColumn(label: Text('DESCRIPTION')),
              DataColumn(label: Text('DISCOUNT')),
              DataColumn(label: Text('USES')),
              DataColumn(label: Text('VALID UNTIL')),
              DataColumn(label: Text('STATUS')),
            ],
            rows: coupons.map<DataRow>((c) {
              return DataRow(
                cells: [
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AdminColors.primaryLight,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AdminColors.primary.withOpacity(0.3)),
                      ),
                      child: Text(c.code, style: const TextStyle(fontWeight: FontWeight.w700, color: AdminColors.primary, letterSpacing: 0.8)),
                    ),
                  ),
                  DataCell(Text(c.description, style: AdminTextStyles.bodySmall)),
                  DataCell(Text('${c.discountPercent.toInt()}% OFF', style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.success, fontWeight: FontWeight.bold))),
                  DataCell(Text('${c.usedCount} / ${c.maxUses} redeemed', style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDate(c.validUntil), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: c.isActive ? 'Active' : 'Expired')),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _showAddCouponDialog(BuildContext context, SubscriptionsProvider subs) {
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final discountCtrl = TextEditingController(text: '20');
    final maxUsesCtrl = TextEditingController(text: '50');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Promo Coupon', style: AdminTextStyles.h3),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Coupon Code (e.g. FESTIVE20)')),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: discountCtrl, decoration: const InputDecoration(labelText: 'Discount %'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: maxUsesCtrl, decoration: const InputDecoration(labelText: 'Max Uses'))),
                ],
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (codeCtrl.text.isNotEmpty) {
                final coupon = SubscriptionCouponModel(
                  id: 'CPN-${DateTime.now().millisecondsSinceEpoch}',
                  code: codeCtrl.text.trim().toUpperCase(),
                  description: descCtrl.text.trim(),
                  discountPercent: double.tryParse(discountCtrl.text) ?? 10.0,
                  maxUses: int.tryParse(maxUsesCtrl.text) ?? 50,
                  usedCount: 0,
                  validUntil: DateTime.now().add(const Duration(days: 60)),
                );
                subs.addCoupon(coupon);
                Navigator.pop(ctx);
                DemoNotificationService.showSuccess(context, 'Promo coupon created successfully.');
              }
            },
            child: const Text('Create Coupon'),
          ),
        ],
      ),
    );
  }
}
