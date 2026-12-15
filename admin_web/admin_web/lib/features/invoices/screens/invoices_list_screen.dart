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
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_export_button.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/invoices_provider.dart';

class InvoicesListScreen extends StatelessWidget {
  const InvoicesListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final invProvider = Provider.of<InvoicesProvider>(context);
    final invoices = invProvider.filteredInvoices;

    return AdminScaffold(
      currentRoute: AdminRouteNames.invoices,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Invoices & GST Receipts',
            subtitle: 'Formal SaaS tax invoices, HSN itemized receipts, and billing statements',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Billing', route: AdminRouteNames.payments),
              BreadcrumbItem(label: 'Invoices'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushReplacementNamed(context, AdminRouteNames.payments),
                icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                label: const Text('Payments'),
              ),
              AdminExportButton(
                label: 'Export Invoices (CSV)',
                onExport: () {
                  DemoNotificationService.showInfo(context, 'Exporting ${invoices.length} invoices to CSV (demo).');
                },
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by invoice #, owner name or trade...',
              onChanged: (q) => invProvider.setSearchQuery(q),
            ),
            hasActiveFilters: invProvider.searchQuery.isNotEmpty || invProvider.selectedStatus != 'All Statuses',
            onResetFilters: () => invProvider.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Status',
                value: invProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                  DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'Refunded', child: Text('Refunded')),
                ],
                onChanged: (v) {
                  if (v != null) invProvider.setStatusFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('INVOICE NUMBER')),
              DataColumn(label: Text('OWNER / BUSINESS')),
              DataColumn(label: Text('PLAN TIER')),
              DataColumn(label: Text('ISSUE DATE')),
              DataColumn(label: Text('SUBTOTAL')),
              DataColumn(label: Text('GST (18%)')),
              DataColumn(label: Text('TOTAL AMOUNT')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Invoices Found',
              description: 'Try adjusting your search criteria.',
            ),
            rows: invoices.map((inv) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        invProvider.selectInvoice(inv);
                        Navigator.pushNamed(context, AdminRouteNames.invoicePreview);
                      },
                      child: Text(
                        inv.invoiceNumber,
                        style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(inv.businessName, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                        Text(inv.ownerName, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(Text(inv.subscriptionPlanName, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(DateFormatters.formatDate(inv.issueDate), style: AdminTextStyles.caption)),
                  DataCell(Text(CurrencyFormatters.formatINR(inv.subtotal), style: AdminTextStyles.bodySmall)),
                  DataCell(Text(CurrencyFormatters.formatINR(inv.taxAmount), style: AdminTextStyles.caption)),
                  DataCell(Text(CurrencyFormatters.formatINR(inv.totalAmount), style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700))),
                  DataCell(AdminStatusBadge(status: inv.paymentStatus)),
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.print_outlined, size: 18),
                      tooltip: 'Preview & Print Invoice',
                      onPressed: () {
                        invProvider.selectInvoice(inv);
                        Navigator.pushNamed(context, AdminRouteNames.invoicePreview);
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: invoices.length,
              currentPage: invProvider.currentPage,
              itemsPerPage: invProvider.itemsPerPage,
              onPageChanged: (p) => invProvider.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
