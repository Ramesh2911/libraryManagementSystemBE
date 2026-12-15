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
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/deleted_record_model.dart';
import '../providers/recovery_provider.dart';

class DeletedDataScreen extends StatelessWidget {
  const DeletedDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recovery = Provider.of<RecoveryProvider>(context);
    final records = recovery.filteredDeletedRecords;

    return AdminScaffold(
      currentRoute: AdminRouteNames.deletedData,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Deleted Data & Recovery Center',
            subtitle: 'Tenant soft-delete retention vault: inspect accidentally purged students, payments, and seat configs',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Recovery Center'),
            ],
          ),

          // Filter bar
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search deleted records, owner, or record ID...',
              onChanged: (q) => recovery.setSearchQuery(q),
            ),
            hasActiveFilters: recovery.searchQuery.isNotEmpty || recovery.selectedType != 'All Types',
            onResetFilters: () => recovery.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Record Category',
                value: recovery.selectedType,
                items: DemoDataConstants.deletedRecordTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) recovery.setTypeFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('RECORD ID & ENTITY')),
              DataColumn(label: Text('CATEGORY')),
              DataColumn(label: Text('TARGET OWNER')),
              DataColumn(label: Text('BRANCH')),
              DataColumn(label: Text('DELETED BY')),
              DataColumn(label: Text('DELETION TIMESTAMP')),
              DataColumn(label: Text('RETENTION LEFT')),
              DataColumn(label: Text('RECOVERY STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Deleted Records',
              description: 'The soft-delete retention vault contains no eligible records matching filters.',
            ),
            rows: records.map((r) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        recovery.selectRecord(r);
                        Navigator.pushNamed(context, AdminRouteNames.deletedRecordDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(r.recordTitle, style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary, fontWeight: FontWeight.w600)),
                          Text(r.id, style: AdminTextStyles.caption.copyWith(color: AdminColors.textMuted, fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                  DataCell(Text(r.recordType, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(r.ownerName, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(r.readingRoomName ?? '—', style: AdminTextStyles.caption)),
                  DataCell(Text(r.deletedBy, style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDateTime(r.deletedAt), style: AdminTextStyles.caption)),
                  DataCell(
                    Text('${r.retentionDaysRemaining} days', style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AdminColors.warningDark)),
                  ),
                  DataCell(
                    AdminStatusBadge(
                      status: r.isRestored ? 'Restored' : 'In Vault (Soft-Deleted)',
                      customColor: r.isRestored ? AdminColors.success : AdminColors.warning,
                    ),
                  ),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) => _handleAction(context, recovery, r, action),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('Inspect Snapshot Data')]),
                        ),
                        if (!r.isRestored)
                          const PopupMenuItem(
                            value: 'restore',
                            child: Row(children: [Icon(Icons.restore, size: 16, color: AdminColors.success), SizedBox(width: 8), Text('Restore to Active Database')]),
                          ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: 'permanent_delete',
                          child: Row(children: [Icon(Icons.delete_forever, size: 16, color: AdminColors.error), SizedBox(width: 8), Text('Permanently Purge Record')]),
                        ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: records.length,
              currentPage: recovery.currentPage,
              itemsPerPage: recovery.itemsPerPage,
              onPageChanged: (p) => recovery.setPage(p),
            ),
          ),
        ],
      ),
    );
  }

  void _handleAction(
    BuildContext context,
    RecoveryProvider provider,
    DeletedRecordModel r,
    String action,
  ) async {
    provider.selectRecord(r);

    if (action == 'details') {
      Navigator.pushNamed(context, AdminRouteNames.deletedRecordDetails);
    } else if (action == 'restore') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Restore Deleted Record',
        message: 'Restore "${r.recordTitle}" (${r.recordType}) back into active operational database for ${r.ownerName}?',
        confirmLabel: 'Restore Record',
        confirmColor: AdminColors.success,
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.restoreRecord(r.id);
        if (context.mounted) DemoNotificationService.showSuccess(context, result.message);
      }
    } else if (action == 'permanent_delete') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'PERMANENT DATA PURGE (IRREVERSIBLE)',
        message: 'This will irreversibly delete "${r.recordTitle}" from all backup snapshots and databases. Type confirmation phrase to execute.',
        confirmLabel: 'Purge Forever',
        isDestructive: true,
        requireTypedText: 'DELETE PERMANENTLY',
        askReason: true,
        reasonHint: 'e.g. Legal right to be forgotten request...',
      );
      if (res != null && res['confirmed'] == true) {
        final result = await provider.permanentlyDeleteRecord(r.id, res['reason'] ?? 'Super Admin purge');
        if (context.mounted) DemoNotificationService.showSuccess(context, result.message);
      }
    }
  }
}
