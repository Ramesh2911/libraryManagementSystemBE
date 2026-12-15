import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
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
import '../providers/audit_logs_provider.dart';

class AuditLogsScreen extends StatelessWidget {
  const AuditLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final audit = Provider.of<AuditLogsProvider>(context);
    final logs = audit.filteredLogs;

    return AdminScaffold(
      currentRoute: AdminRouteNames.auditLogs,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Security & Audit Trail',
            subtitle: 'Tamper-evident system audit log of administrator actions, session authentication, and tenant modifications',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Security & Audit Logs'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.deletedData),
                icon: const Icon(Icons.restore_from_trash_outlined, size: 16),
                label: const Text('Recovery Center'),
              ),
              AdminExportButton(
                label: 'Export Audit Log (CSV)',
                onExport: () {
                  DemoNotificationService.showInfo(context, 'Exporting ${logs.length} audit records to compliance CSV...');
                },
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by action, administrator, target ID or IP...',
              onChanged: (q) => audit.setSearchQuery(q),
            ),
            hasActiveFilters: audit.searchQuery.isNotEmpty || audit.selectedSeverity != 'All Severities',
            onResetFilters: () => audit.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Severity',
                value: audit.selectedSeverity,
                items: const [
                  DropdownMenuItem(value: 'All Severities', child: Text('All Severities')),
                  DropdownMenuItem(value: 'info', child: Text('Info')),
                  DropdownMenuItem(value: 'warning', child: Text('Warning')),
                  DropdownMenuItem(value: 'critical', child: Text('Critical')),
                ],
                onChanged: (v) {
                  if (v != null) audit.setSeverityFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('TIMESTAMP')),
              DataColumn(label: Text('ADMINISTRATOR')),
              DataColumn(label: Text('ACTION DESCRIPTION')),
              DataColumn(label: Text('TARGET RECORD')),
              DataColumn(label: Text('TENANT / OWNER')),
              DataColumn(label: Text('IP & GEO')),
              DataColumn(label: Text('SEVERITY')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Audit Logs Found',
              description: 'Try adjusting your search criteria.',
            ),
            rows: logs.map((l) {
              return DataRow(
                cells: [
                  DataCell(Text(DateFormatters.formatDateTime(l.timestamp), style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(
                    Row(
                      children: [
                        const CircleAvatar(radius: 10, child: Icon(Icons.person, size: 12)),
                        const SizedBox(width: 8),
                        Text(l.adminName, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: Text(l.actionDescription, style: AdminTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  DataCell(Text(l.targetRecord, style: AdminTextStyles.caption)),
                  DataCell(Text(l.ownerName ?? '—', style: AdminTextStyles.caption)),
                  DataCell(Text(l.ipAddress, style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: l.severity.name.toUpperCase())),
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      tooltip: 'View Diff / Metadata',
                      onPressed: () {
                        audit.selectLog(l);
                        Navigator.pushNamed(context, AdminRouteNames.auditLogDetails);
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: logs.length,
              currentPage: audit.currentPage,
              itemsPerPage: audit.itemsPerPage,
              onPageChanged: (p) => audit.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
