import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/constants/demo_data_constants.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_export_button.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/owner_model.dart';
import '../../support_mode/providers/support_mode_provider.dart';
import '../providers/owners_provider.dart';

class OwnersListScreen extends StatelessWidget {
  const OwnersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ownersProvider = Provider.of<OwnersProvider>(context);
    final owners = ownersProvider.filteredOwners;
    final pageOwners = owners
        .skip((ownersProvider.currentPage - 1) * ownersProvider.itemsPerPage)
        .take(ownersProvider.itemsPerPage)
        .toList();
    final hasActiveFilters = ownersProvider.searchQuery.isNotEmpty ||
        ownersProvider.selectedCity != 'All Cities' ||
        ownersProvider.selectedStatus != 'All Statuses' ||
        ownersProvider.selectedPlan != 'All Plans';

    return AdminScaffold(
      currentRoute: AdminRouteNames.owners,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Owner Management',
            subtitle: 'Directory of library operators, tenant accounts, subscription plans and administrative status',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Owners'),
            ],
            actions: [
              AdminExportButton(
                label: 'Export Owners (CSV)',
                onExport: () {
                  DemoNotificationService.showInfo(context, 'Exporting ${owners.length} owners to CSV...');
                },
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by owner name, business or mobile...',
              onChanged: (q) => ownersProvider.setSearchQuery(q),
            ),
            hasActiveFilters: ownersProvider.searchQuery.isNotEmpty ||
                ownersProvider.selectedCity != 'All Cities' ||
                ownersProvider.selectedStatus != 'All Statuses' ||
                ownersProvider.selectedPlan != 'All Plans',
            onResetFilters: () => ownersProvider.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'City',
                value: ownersProvider.selectedCity,
                items: DemoDataConstants.indianCities
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) ownersProvider.setCityFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Account Status',
                value: ownersProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
                  DropdownMenuItem(value: 'Blocked', child: Text('Blocked')),
                ],
                onChanged: (v) {
                  if (v != null) ownersProvider.setStatusFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Plan',
                value: ownersProvider.selectedPlan,
                items: const [
                  DropdownMenuItem(value: 'All Plans', child: Text('All Plans')),
                  DropdownMenuItem(value: 'Growth Pro', child: Text('Growth Pro')),
                  DropdownMenuItem(value: 'Enterprise Network', child: Text('Enterprise Network')),
                  DropdownMenuItem(value: 'Starter Trial', child: Text('Starter Trial')),
                ],
                onChanged: (v) {
                  if (v != null) ownersProvider.setPlanFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('OWNER / BUSINESS')),
              DataColumn(label: Text('CONTACT & CITY')),
              DataColumn(label: Text('ROOMS / SEATS')),
              DataColumn(label: Text('SUBSCRIPTION')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('REGISTERED')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: AdminEmptyState(
              title: 'No Owners Found',
              description: 'Try adjusting your search query, city or status filters.',
              action: hasActiveFilters
                  ? OutlinedButton.icon(
                      onPressed: ownersProvider.resetFilters,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Clear Filters'),
                    )
                  : null,
            ),
            rows: pageOwners.map((owner) {
              return DataRow(
                cells: [
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
                      child: InkWell(
                        onTap: () {
                          ownersProvider.selectOwnerById(owner.id);
                          Navigator.pushNamed(context, AdminRouteNames.ownerDetails);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              owner.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              owner.businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminTextStyles.caption.copyWith(color: AdminColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(owner.phone, style: AdminTextStyles.bodySmall),
                        const SizedBox(height: 2),
                        Text(owner.city, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${owner.readingRoomsCount} Rooms', style: AdminTextStyles.bodySmall),
                        const SizedBox(height: 2),
                        Text(
                          '${owner.occupiedSeats}/${owner.totalSeats} seats (${owner.totalStudents} students)',
                          style: AdminTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          owner.subscriptionPlanName,
                          style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        AdminStatusBadge(status: owner.subscriptionStatus),
                      ],
                    ),
                  ),
                  DataCell(AdminStatusBadge(status: owner.statusDisplayName)),
                  DataCell(Text(DateFormatters.formatDate(owner.registrationDate), style: AdminTextStyles.caption)),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      offset: const Offset(0, 36),
                      onSelected: (action) => _handleOwnerAction(context, ownersProvider, owner, action),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'view',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('View Details')]),
                        ),
                        const PopupMenuItem(
                          value: 'support_mode',
                          child: Row(children: [Icon(Icons.remove_red_eye, size: 16, color: AdminColors.primary), SizedBox(width: 8), Text('Open Support Mode')]),
                        ),
                        const PopupMenuItem(
                          value: 'reset_access',
                          child: Row(children: [Icon(Icons.lock_reset, size: 16), SizedBox(width: 8), Text('Reset Access Workflow')]),
                        ),
                        const PopupMenuDivider(),
                        if (owner.status != OwnerStatus.active)
                          const PopupMenuItem(
                            value: 'activate',
                            child: Row(children: [Icon(Icons.check_circle_outline, size: 16, color: AdminColors.success), SizedBox(width: 8), Text('Restore to Active')]),
                          ),
                        if (owner.status == OwnerStatus.active) ...[
                          const PopupMenuItem(
                            value: 'suspend',
                            child: Row(children: [Icon(Icons.pause_circle_outline, size: 16, color: AdminColors.warning), SizedBox(width: 8), Text('Suspend Account')]),
                          ),
                          const PopupMenuItem(
                            value: 'block',
                            child: Row(children: [Icon(Icons.block, size: 16, color: AdminColors.error), SizedBox(width: 8), Text('Block Account')]),
                          ),
                        ],
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: owners.length,
              currentPage: ownersProvider.currentPage,
              itemsPerPage: ownersProvider.itemsPerPage,
              onPageChanged: ownersProvider.setPage,
              onItemsPerPageChanged: ownersProvider.setItemsPerPage,
            ),
          ),
        ],
      ),
    );
  }

  void _handleOwnerAction(
    BuildContext context,
    OwnersProvider provider,
    OwnerModel owner,
    String action,
  ) async {
    provider.selectOwnerById(owner.id);

    if (action == 'view') {
      Navigator.pushNamed(context, AdminRouteNames.ownerDetails);
    } else if (action == 'support_mode') {
      final supportMode = Provider.of<SupportModeProvider>(context, listen: false);
      supportMode.enterSupportMode(owner);
      DemoNotificationService.showInfo(context, 'Entered Support Mode for "${owner.name}". Read-only banner active.');
      Navigator.pushNamed(context, AdminRouteNames.supportModeDashboard);
    } else if (action == 'reset_access') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Reset Owner Access',
        message: 'This will invalidate current coordinator and owner mobile sessions and dispatch password recovery links to ${owner.email}.',
        confirmLabel: 'Send Reset Link',
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.triggerPasswordResetWorkflow(owner.id);
        if (context.mounted) {
          DemoNotificationService.showSuccess(context, result.message);
        }
      }
    } else if (action == 'suspend') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Suspend Owner Account',
        message: 'Suspending this owner will temporarily disable student self-checkins and coordinator portal access for "${owner.businessName}".',
        confirmLabel: 'Suspend Account',
        confirmColor: AdminColors.warningDark,
        askReason: true,
        reasonHint: 'e.g., Overdue subscription invoice or pending verification...',
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.updateOwnerStatus(
          owner.id,
          OwnerStatus.suspended,
          reason: res['reason'],
        );
        if (context.mounted) {
          DemoNotificationService.showSuccess(context, result.message);
        }
      }
    } else if (action == 'block') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Block Owner Account',
        message: 'Blocking an owner immediately locks all access to their reading rooms, students, and coordinators. Require typed confirmation.',
        confirmLabel: 'Block Account',
        isDestructive: true,
        requireTypedText: 'BLOCK',
        askReason: true,
        reasonHint: 'e.g., Terms of service violation, fraudulent dispute...',
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.updateOwnerStatus(
          owner.id,
          OwnerStatus.blocked,
          reason: res['reason'],
        );
        if (context.mounted) {
          DemoNotificationService.showSuccess(context, result.message);
        }
      }
    } else if (action == 'activate') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Restore Account to Active',
        message: 'This will re-enable normal reading room operations and portal access for "${owner.businessName}".',
        confirmLabel: 'Restore to Active',
        confirmColor: AdminColors.success,
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.updateOwnerStatus(owner.id, OwnerStatus.active);
        if (context.mounted) {
          DemoNotificationService.showSuccess(context, result.message);
        }
      }
    }
  }
}
