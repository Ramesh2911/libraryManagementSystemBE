import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/owners_provider.dart';

class OwnerSubscriptionHistoryScreen extends StatelessWidget {
  const OwnerSubscriptionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final owners = Provider.of<OwnersProvider>(context);
    final owner = owners.selectedOwner ?? owners.filteredOwners.first;
    final subs = owners.getOwnerSubscriptions(owner.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.ownerSubscriptionHistory,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Subscription History: ${owner.businessName}',
            subtitle: 'Historical plan tenures, renewals, and billing records for ${owner.name}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Owners', route: AdminRouteNames.owners),
              BreadcrumbItem(label: owner.name, route: AdminRouteNames.ownerDetails),
              const BreadcrumbItem(label: 'Subscription History'),
            ],
          ),
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('SUBSCRIPTION ID')),
              DataColumn(label: Text('PLAN NAME')),
              DataColumn(label: Text('PERIOD')),
              DataColumn(label: Text('PRICE')),
              DataColumn(label: Text('START DATE')),
              DataColumn(label: Text('EXPIRY DATE')),
              DataColumn(label: Text('STATUS')),
            ],
            emptyState: const AdminEmptyState(title: 'No Subscriptions', description: 'No records found.'),
            rows: subs.map<DataRow>((s) {
              return DataRow(
                cells: [
                  DataCell(Text(s.id, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Text(s.planName, style: AdminTextStyles.bodyMedium)),
                  DataCell(Text(s.billingPeriod, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(CurrencyFormatters.formatINR(s.price), style: AdminTextStyles.bodySmall)),
                  DataCell(Text(DateFormatters.formatDate(s.startDate), style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDate(s.expiryDate), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: s.statusDisplayName)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class OwnerPaymentHistoryScreen extends StatelessWidget {
  const OwnerPaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final owners = Provider.of<OwnersProvider>(context);
    final owner = owners.selectedOwner ?? owners.filteredOwners.first;
    final payments = owners.getOwnerPayments(owner.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.ownerPaymentHistory,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Payment History: ${owner.businessName}',
            subtitle: 'All platform payment transactions, refunds and invoices for ${owner.name}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Owners', route: AdminRouteNames.owners),
              BreadcrumbItem(label: owner.name, route: AdminRouteNames.ownerDetails),
              const BreadcrumbItem(label: 'Payment History'),
            ],
          ),
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('TRANSACTION REF')),
              DataColumn(label: Text('AMOUNT')),
              DataColumn(label: Text('METHOD')),
              DataColumn(label: Text('TIMESTAMP')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('INVOICE REF')),
            ],
            emptyState: const AdminEmptyState(title: 'No Transactions', description: 'No payment records found.'),
            rows: payments.map<DataRow>((p) {
              return DataRow(
                cells: [
                  DataCell(Text(p.transactionReference, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Text(CurrencyFormatters.formatINR(p.amount), style: AdminTextStyles.bodyMedium)),
                  DataCell(Text(p.paymentMethod, style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDateTime(p.timestamp), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: p.statusDisplayName)),
                  DataCell(Text(p.invoiceId ?? '—', style: AdminTextStyles.caption)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class OwnerActivityScreen extends StatelessWidget {
  const OwnerActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final owners = Provider.of<OwnersProvider>(context);
    final owner = owners.selectedOwner ?? owners.filteredOwners.first;
    final logs = owners.getOwnerAuditTrail(owner.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.ownerActivity,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Administrative Activity: ${owner.businessName}',
            subtitle: 'Audit trail of administrative actions performed on this tenant account',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Owners', route: AdminRouteNames.owners),
              BreadcrumbItem(label: owner.name, route: AdminRouteNames.ownerDetails),
              const BreadcrumbItem(label: 'Activity History'),
            ],
          ),
          if (logs.isEmpty)
            const AdminEmptyState(title: 'No Activity Found', description: 'No admin actions recorded for this owner.')
          else
            Card(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: logs.length,
                separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
                itemBuilder: (context, index) {
                  final l = logs[index];
                  return ListTile(
                    leading: const Icon(Icons.shield_outlined, color: AdminColors.primary),
                    title: Text(l.actionDescription, style: AdminTextStyles.bodyMedium),
                    subtitle: Text('By ${l.adminName} • IP: ${l.ipAddress}', style: AdminTextStyles.caption),
                    trailing: Text(DateFormatters.formatDateTime(l.timestamp), style: AdminTextStyles.caption),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
