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
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_date_range_picker.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/payment_model.dart';
import '../providers/payments_provider.dart';

class PaymentsListScreen extends StatelessWidget {
  const PaymentsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final paymentsProvider = Provider.of<PaymentsProvider>(context);
    final payments = paymentsProvider.filteredPayments;

    return AdminScaffold(
      currentRoute: AdminRouteNames.payments,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Payments & Revenue Management',
            subtitle: 'Real-time billing transactions, gateway settlement ledger, subscription charges, and refund requests',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Payments & Revenue'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.invoices),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('View All Invoices'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.revenueOverview),
                icon: const Icon(Icons.bar_chart, size: 16),
                label: const Text('Revenue Analytics'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by reference ID, owner name, or txn...',
              onChanged: (q) => paymentsProvider.setSearchQuery(q),
            ),
            hasActiveFilters: paymentsProvider.searchQuery.isNotEmpty ||
                paymentsProvider.selectedStatus != 'All Statuses' ||
                paymentsProvider.selectedMethod != 'All Methods' ||
                paymentsProvider.selectedDateRange != null,
            onResetFilters: () => paymentsProvider.resetFilters(),
            filters: [
              AdminDateRangePicker(
                selectedRange: paymentsProvider.selectedDateRange,
                onRangeSelected: (r) => paymentsProvider.setDateRange(r),
              ),
              AdminFilterDropdown<String>(
                label: 'Status',
                value: paymentsProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Successful', child: Text('Successful')),
                  DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'Failed', child: Text('Failed')),
                  DropdownMenuItem(value: 'Refunded', child: Text('Refunded')),
                ],
                onChanged: (v) {
                  if (v != null) paymentsProvider.setStatusFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Payment Method',
                value: paymentsProvider.selectedMethod,
                items: const [
                  DropdownMenuItem(value: 'All Methods', child: Text('All Methods')),
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  DropdownMenuItem(value: 'Credit Card', child: Text('Credit Card')),
                  DropdownMenuItem(value: 'Net Banking', child: Text('Net Banking')),
                  DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                ],
                onChanged: (v) {
                  if (v != null) paymentsProvider.setMethodFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('REFERENCE ID')),
              DataColumn(label: Text('OWNER / TENANT')),
              DataColumn(label: Text('PLAN / PURPOSE')),
              DataColumn(label: Text('AMOUNT')),
              DataColumn(label: Text('PAYMENT METHOD')),
              DataColumn(label: Text('TIMESTAMP')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Payments Recorded',
              description: 'Try adjusting your date range or status filters.',
            ),
            rows: payments.map((p) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        paymentsProvider.selectPayment(p);
                        Navigator.pushNamed(context, AdminRouteNames.paymentDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(p.transactionReference, style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.primary, fontWeight: FontWeight.w600)),
                          Text(p.id, style: AdminTextStyles.caption.copyWith(color: AdminColors.textMuted, fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                  DataCell(Text(p.ownerName, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500))),
                  DataCell(Text(p.planName, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(CurrencyFormatters.formatINR(p.amount), style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700))),
                  DataCell(Text(p.paymentMethod, style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDateTime(p.timestamp), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: p.statusDisplayName)),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) async {
                        paymentsProvider.selectPayment(p);
                        if (action == 'details') {
                          Navigator.pushNamed(context, AdminRouteNames.paymentDetails);
                        } else if (action == 'refund') {
                          final res = await AdminConfirmationDialog.show(
                            context,
                            title: 'Simulate Gateway Refund',
                            message: 'Initiate a partial/full simulated refund of ${CurrencyFormatters.formatINR(p.amount)} for transaction ${p.transactionReference}?',
                            confirmLabel: 'Issue Refund (Demo)',
                            confirmColor: AdminColors.purple,
                            askReason: true,
                            reasonHint: 'e.g., Double debit, customer cancelled within trial...',
                          );
                          if (res != null && res['confirmed'] == true) {
                            final r = await paymentsProvider.processSimulatedRefund(
                              p.id,
                              refundAmount: p.amount,
                              reason: res['reason'] ?? 'Administrative demo refund',
                            );
                            if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('View Details')]),
                        ),
                        if (p.status == PaymentStatus.successful)
                          const PopupMenuItem(
                            value: 'refund',
                            child: Row(children: [Icon(Icons.replay, size: 16, color: AdminColors.purple), SizedBox(width: 8), Text('Simulate Refund')]),
                          ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: payments.length,
              currentPage: paymentsProvider.currentPage,
              itemsPerPage: paymentsProvider.itemsPerPage,
              onPageChanged: (p) => paymentsProvider.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
