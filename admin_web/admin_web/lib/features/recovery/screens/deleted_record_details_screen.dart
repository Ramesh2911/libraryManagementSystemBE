import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/recovery_provider.dart';

class DeletedRecordDetailsScreen extends StatelessWidget {
  const DeletedRecordDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recovery = Provider.of<RecoveryProvider>(context);
    final r = recovery.selectedRecord ?? recovery.filteredDeletedRecords.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.deletedRecordDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: r.recordTitle,
            subtitle: 'Category: ${r.recordType} • Vault ID: ${r.id}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Recovery Center', route: AdminRouteNames.deletedData),
              BreadcrumbItem(label: r.id),
            ],
            actions: [
              if (!r.isRestored)
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await AdminConfirmationDialog.show(
                      context,
                      title: 'Restore Deleted Record',
                      message: 'Restore "${r.recordTitle}" back into production data?',
                      confirmLabel: 'Restore Record',
                      confirmColor: AdminColors.success,
                    );
                    if (res != null && res['confirmed'] == true) {
                      final result = await recovery.restoreRecord(r.id);
                      if (context.mounted) DemoNotificationService.showSuccess(context, result.message);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.success),
                  icon: const Icon(Icons.restore, size: 16),
                  label: const Text('Restore to Active Database'),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  final res = await AdminConfirmationDialog.show(
                    context,
                    title: 'Permanent Data Purge',
                    message: 'Purge this record permanently? Requires typed confirmation.',
                    confirmLabel: 'Purge Forever',
                    isDestructive: true,
                    requireTypedText: 'DELETE PERMANENTLY',
                    askReason: true,
                  );
                  if (res != null && res['confirmed'] == true) {
                    final result = await recovery.permanentlyDeleteRecord(r.id, res['reason'] ?? 'Purge');
                    if (context.mounted) {
                      DemoNotificationService.showSuccess(context, result.message);
                      Navigator.pop(context);
                    }
                  }
                },
                style: OutlinedButton.styleFrom(foregroundColor: AdminColors.error),
                icon: const Icon(Icons.delete_forever, size: 16, color: AdminColors.error),
                label: const Text('Permanent Purge'),
              ),
            ],
          ),

          // Metadata Panels
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AdminDetailPanel(
                  title: 'Deletion Context & Retention',
                  items: [
                    DetailFieldItem(label: 'Record ID', value: r.id),
                    DetailFieldItem(label: 'Entity Category', value: r.recordType),
                    DetailFieldItem(label: 'Target Owner', value: r.ownerName),
                    DetailFieldItem(label: 'Tenant ID', value: r.ownerId),
                    DetailFieldItem(label: 'Reading Room Scope', value: r.readingRoomName ?? 'General / Account level'),
                    DetailFieldItem(label: 'Purged By', value: r.deletedBy),
                    DetailFieldItem(label: 'Deletion Timestamp', value: DateFormatters.formatDateTime(r.deletedAt)),
                    DetailFieldItem(label: 'Vault Days Remaining', value: '${r.retentionDaysRemaining} days'),
                    DetailFieldItem(
                      label: 'Recovery Eligibility',
                      value: r.isRestored ? 'Restored' : 'Eligible for One-Click Recovery',
                      customValue: AdminStatusBadge(status: r.isRestored ? 'Restored' : 'Eligible'),
                    ),
                    DetailFieldItem(label: 'Deletion Reason', value: r.reason),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 2,
                child: AdminSectionCard(
                  title: 'Snapshot Payload (JSON)',
                  subtitle: 'Serialized state at time of deletion',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      const JsonEncoder.withIndent('  ').convert(r.snapshotData),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
