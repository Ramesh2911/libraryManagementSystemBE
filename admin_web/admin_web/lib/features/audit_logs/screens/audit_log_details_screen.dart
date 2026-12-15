import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/audit_logs_provider.dart';

class AuditLogDetailsScreen extends StatelessWidget {
  const AuditLogDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final audit = Provider.of<AuditLogsProvider>(context);
    final log = audit.selectedLog ?? audit.filteredLogs.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.auditLogDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Audit Event: ${log.id}',
            subtitle: '${log.actionTypeDisplayName} performed by ${log.adminName}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Security & Audit', route: AdminRouteNames.auditLogs),
              BreadcrumbItem(label: log.id),
            ],
          ),
          AdminDetailPanel(
            title: 'Event Metadata & Origin Context',
            items: [
              DetailFieldItem(label: 'Log ID', value: log.id),
              DetailFieldItem(label: 'Event Type', value: log.actionTypeDisplayName),
              DetailFieldItem(label: 'Admin Responsible', value: '${log.adminName} (${log.adminId})'),
              DetailFieldItem(label: 'Target Record', value: log.targetRecord),
              DetailFieldItem(label: 'Target Tenant / Owner', value: log.ownerName ?? 'Global Platform Scope'),
              DetailFieldItem(label: 'Origin IP & Host', value: log.ipAddress),
              DetailFieldItem(label: 'Event Severity', value: log.severity.name.toUpperCase(), customValue: AdminStatusBadge(status: log.severity.name.toUpperCase())),
              DetailFieldItem(label: 'Outcome Status', value: log.statusOutcome),
              DetailFieldItem(label: 'Precise Timestamp', value: DateFormatters.formatDateTime(log.timestamp)),
            ],
          ),
          const SizedBox(height: 20),
          if (log.beforeValues != null || log.afterValues != null) ...[
            AdminSectionCard(
              title: 'State Mutation Differential (Before vs After)',
              subtitle: 'Structured diff of values modified during this administrative transaction',
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('State Prior to Mutation (Before):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AdminColors.textSecondary)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: SelectableText(
                            log.beforeValues != null
                                ? const JsonEncoder.withIndent('  ').convert(log.beforeValues)
                                : 'null (Newly created entity)',
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Color(0xFFFCA5A5)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Mutated State (After):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AdminColors.textSecondary)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: SelectableText(
                            log.afterValues != null
                                ? const JsonEncoder.withIndent('  ').convert(log.afterValues)
                                : 'null (Entity purged)',
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Color(0xFF86EFAC)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
