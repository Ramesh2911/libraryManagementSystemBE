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
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/subscriptions_provider.dart';

class SubscriptionsListScreen extends StatelessWidget {
  const SubscriptionsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subsProvider = Provider.of<SubscriptionsProvider>(context);
    final subs = subsProvider.filteredSubscriptions;

    return AdminScaffold(
      currentRoute: AdminRouteNames.subscriptions,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'SaaS Subscriptions',
            subtitle: 'Tenant license tenures, plan tier allocations, expiry tracking and trial conversions',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Subscriptions'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.subscriptionCoupons),
                icon: const Icon(Icons.discount_outlined, size: 16),
                label: const Text('Manage Coupons'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.subscriptionPlans),
                icon: const Icon(Icons.layers_outlined, size: 16),
                label: const Text('Configure Plans & Limits'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by owner name, plan or subscription ID...',
              onChanged: (q) => subsProvider.setSearchQuery(q),
            ),
            hasActiveFilters: subsProvider.searchQuery.isNotEmpty ||
                subsProvider.selectedStatus != 'All Statuses' ||
                subsProvider.selectedPlan != 'All Plans',
            onResetFilters: () => subsProvider.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Status',
                value: subsProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Trial', child: Text('Trial')),
                  DropdownMenuItem(value: 'Expiring', child: Text('Expiring')),
                  DropdownMenuItem(value: 'Expired', child: Text('Expired')),
                  DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
                ],
                onChanged: (v) {
                  if (v != null) subsProvider.setStatusFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Plan',
                value: subsProvider.selectedPlan,
                items: const [
                  DropdownMenuItem(value: 'All Plans', child: Text('All Plans')),
                  DropdownMenuItem(value: 'Growth Pro', child: Text('Growth Pro')),
                  DropdownMenuItem(value: 'Enterprise Network', child: Text('Enterprise Network')),
                  DropdownMenuItem(value: 'Starter Trial', child: Text('Starter Trial')),
                ],
                onChanged: (v) {
                  if (v != null) subsProvider.setPlanFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('SUBSCRIPTION / ID')),
              DataColumn(label: Text('OWNER / TENANT')),
              DataColumn(label: Text('TIER & CYCLE')),
              DataColumn(label: Text('PRICE')),
              DataColumn(label: Text('START DATE')),
              DataColumn(label: Text('EXPIRY DATE')),
              DataColumn(label: Text('DAYS LEFT')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Subscriptions Found',
              description: 'Try modifying your search query or status filter.',
            ),
            rows: subs.map((sub) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        subsProvider.selectSubscription(sub);
                        Navigator.pushNamed(context, AdminRouteNames.subscriptionDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(sub.id, style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary)),
                          if (sub.isTrial)
                            Text('Free Trial', style: AdminTextStyles.caption.copyWith(color: AdminColors.infoDark, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  DataCell(Text(sub.ownerName, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(sub.planName, style: AdminTextStyles.bodySmall),
                        Text(sub.billingPeriod, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(Text(CurrencyFormatters.formatINR(sub.price), style: AdminTextStyles.bodyMedium)),
                  DataCell(Text(DateFormatters.formatDate(sub.startDate), style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDate(sub.expiryDate), style: AdminTextStyles.caption)),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: sub.daysRemaining <= 5 ? AdminColors.warningLight : AdminColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${sub.daysRemaining} days',
                        style: AdminTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: sub.daysRemaining <= 5 ? AdminColors.warningDark : AdminColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  DataCell(AdminStatusBadge(status: sub.statusDisplayName)),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) async {
                        subsProvider.selectSubscription(sub);
                        if (action == 'details') {
                          Navigator.pushNamed(context, AdminRouteNames.subscriptionDetails);
                        } else if (action == 'extend_7') {
                          final res = await AdminConfirmationDialog.show(
                            context,
                            title: 'Extend Subscription Grace Period',
                            message: 'Add 7 complimentary days to ${sub.ownerName}\'s ${sub.planName} plan?',
                            confirmLabel: 'Extend 7 Days',
                          );
                          if (res != null && res['confirmed'] == true) {
                            final r = await subsProvider.extendSubscription(sub.id, 7);
                            if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                          }
                        } else if (action == 'extend_30') {
                          final res = await AdminConfirmationDialog.show(
                            context,
                            title: 'Extend Subscription by 30 Days',
                            message: 'Grant a 30-day billing extension for ${sub.ownerName}?',
                            confirmLabel: 'Extend 30 Days',
                          );
                          if (res != null && res['confirmed'] == true) {
                            final r = await subsProvider.extendSubscription(sub.id, 30);
                            if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('Subscription Details')]),
                        ),
                        const PopupMenuItem(
                          value: 'extend_7',
                          child: Row(children: [Icon(Icons.more_time, size: 16, color: AdminColors.primary), SizedBox(width: 8), Text('Extend 7 Days (Grace)')]),
                        ),
                        const PopupMenuItem(
                          value: 'extend_30',
                          child: Row(children: [Icon(Icons.add_circle_outline, size: 16, color: AdminColors.success), SizedBox(width: 8), Text('Extend 30 Days')]),
                        ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: subs.length,
              currentPage: subsProvider.currentPage,
              itemsPerPage: subsProvider.itemsPerPage,
              onPageChanged: (p) => subsProvider.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
