import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/payment_model.dart';
import '../providers/payments_provider.dart';

class PaymentDetailsScreen extends StatelessWidget {
  const PaymentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final payments = Provider.of<PaymentsProvider>(context);
    final p = payments.selectedPayment ?? payments.filteredPayments.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.paymentDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Transaction: ${p.transactionReference}',
            subtitle: 'Charged to ${p.ownerName} • Amount: ${CurrencyFormatters.formatINR(p.amount)}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Payments & Revenue', route: AdminRouteNames.payments),
              BreadcrumbItem(label: p.id),
            ],
            actions: [
              if (p.status == PaymentStatus.successful)
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await AdminConfirmationDialog.show(
                      context,
                      title: 'Simulate Refund',
                      message: 'Issue full refund of ${CurrencyFormatters.formatINR(p.amount)}?',
                      confirmLabel: 'Issue Refund',
                      confirmColor: AdminColors.purple,
                      askReason: true,
                    );
                    if (res != null && res['confirmed'] == true) {
                      final r = await payments.processSimulatedRefund(
                        p.id,
                        refundAmount: p.amount,
                        reason: res['reason'] ?? 'Customer requested',
                      );
                      if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.purple),
                  icon: const Icon(Icons.replay, size: 16),
                  label: const Text('Simulate Refund'),
                ),
            ],
          ),
          AdminDetailPanel(
            title: 'Payment Gateway Settlement Metadata',
            items: [
              DetailFieldItem(label: 'Transaction ID', value: p.id),
              DetailFieldItem(label: 'Gateway Reference', value: p.transactionReference),
              DetailFieldItem(label: 'Owner Name', value: p.ownerName),
              DetailFieldItem(label: 'Owner ID', value: p.ownerId),
              DetailFieldItem(label: 'Plan / Service', value: p.planName),
              DetailFieldItem(label: 'Amount Paid', value: CurrencyFormatters.formatINR(p.amount)),
              DetailFieldItem(label: 'Payment Method', value: p.paymentMethod),
              DetailFieldItem(label: 'Timestamp', value: DateFormatters.formatDateTime(p.timestamp)),
              DetailFieldItem(label: 'Payment Status', value: p.statusDisplayName, customValue: AdminStatusBadge(status: p.statusDisplayName)),
              DetailFieldItem(label: 'Linked Invoice', value: p.invoiceId ?? 'Not Generated'),
              if (p.refundedAmount != null) ...[
                DetailFieldItem(label: 'Refund Amount', value: CurrencyFormatters.formatINR(p.refundedAmount!)),
                DetailFieldItem(label: 'Refund Reason', value: p.refundReason ?? '—'),
                DetailFieldItem(label: 'Refund Timestamp', value: DateFormatters.formatDateTime(p.refundedAt)),
              ],
              if (p.failureReason != null)
                DetailFieldItem(label: 'Failure Reason', value: p.failureReason!),
            ],
          ),
        ],
      ),
    );
  }
}

class RevenueOverviewScreen extends StatelessWidget {
  const RevenueOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      currentRoute: AdminRouteNames.revenueOverview,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Platform Revenue Analytics & Cohorts',
            subtitle: 'Detailed breakdown of SaaS subscription collections, tier distribution, and ARR projections',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Payments & Revenue', route: AdminRouteNames.payments),
              BreadcrumbItem(label: 'Revenue Overview'),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Net Collections (YTD)', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text(CurrencyFormatters.formatINR(74340), style: AdminTextStyles.h1.copyWith(color: AdminColors.success)),
                      const Text('100% processed via Razorpay & UPI', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Projected Annual Run Rate (ARR)', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text(CurrencyFormatters.formatINR(892080), style: AdminTextStyles.h1.copyWith(color: AdminColors.primary)),
                      const Text('Based on active annual & monthly cohorts', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Average Revenue Per Owner (ARPU)', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text(CurrencyFormatters.formatINR(9292), style: AdminTextStyles.h1.copyWith(color: AdminColors.secondary)),
                      const Text('Across 8 registered library networks', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AdminSectionCard(
            title: 'Plan Tier Revenue Breakdown',
            subtitle: 'Revenue generated per subscription product tier',
            child: Column(
              children: [
                _tierRow('Enterprise Network (Annual)', 58988.20, 0.79, AdminColors.primary),
                const SizedBox(height: 12),
                _tierRow('Growth Pro (Monthly)', 14601.80, 0.20, AdminColors.secondary),
                const SizedBox(height: 12),
                _tierRow('Add-on SMS & Storage Packs', 750.0, 0.01, AdminColors.teal),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierRow(String title, double amount, double pct, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 200,
          child: Text(title, style: AdminTextStyles.bodyMedium),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              backgroundColor: AdminColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 100,
          child: Text(
            CurrencyFormatters.formatINR(amount),
            textAlign: TextAlign.end,
            style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
