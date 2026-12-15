import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/admin_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/backup_system_provider.dart';

class BackupSystemScreen extends StatelessWidget {
  const BackupSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final backupProvider = Provider.of<BackupSystemProvider>(context);
    final backups = backupProvider.backups;
    final healthItems = backupProvider.systemHealthItems;
    final alerts = backupProvider.alerts;

    return AdminScaffold(
      currentRoute: AdminRouteNames.backupSystem,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Backup & Cloud System Infrastructure',
            subtitle: 'Automated database snapshots, point-in-time recovery vault, and live service health monitoring',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Backup & System'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.restoreWorkflow),
                icon: const Icon(Icons.settings_backup_restore, size: 16),
                label: const Text('Restore Workflow Wizard'),
              ),
              ElevatedButton.icon(
                onPressed: backupProvider.isCreatingBackup
                    ? null
                    : () => _showManualBackupDialog(context, backupProvider),
                icon: backupProvider.isCreatingBackup
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.cloud_upload_outlined, size: 16),
                label: const Text('Create Manual Snapshot'),
              ),
            ],
          ),

          // Overview Status Cards
          Row(
            children: [
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Backup Health Status', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.check_circle, color: AdminColors.success, size: 20),
                          const SizedBox(width: 6),
                          Text('All Daily Jobs Passing', style: AdminTextStyles.h3.copyWith(color: AdminColors.successDark)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text('Next automated run: Tonight @ 02:00 AM IST', style: AdminTextStyles.caption),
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
                      const Text('Snapshot Retention', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      const Text('30 Days Rolling', style: AdminTextStyles.h2),
                      const Text('Cross-region replication to ap-southeast-1', style: AdminTextStyles.caption),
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
                      const Text('Active System Alerts', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${alerts.where((a) => !a.isResolved).length} Active Alert', style: AdminTextStyles.h2.copyWith(color: AdminColors.warning)),
                      const Text('SMS gateway fallback active', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Live System Health
          AdminSectionCard(
            title: 'Live Infrastructure Health Telemetry',
            subtitle: 'Core databases, cache tiers, payment listeners, and external communication webhooks',
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: healthItems.length,
              separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
              itemBuilder: (context, index) {
                final h = healthItems[index];
                return ListTile(
                  leading: Icon(
                    h.status == 'Healthy' ? Icons.check_circle : Icons.warning_amber_rounded,
                    color: h.status == 'Healthy' ? AdminColors.success : AdminColors.warning,
                  ),
                  title: Text(h.name, style: AdminTextStyles.bodyMedium),
                  subtitle: Text('${h.details} • Latency: ${h.latencyMs}ms', style: AdminTextStyles.caption),
                  trailing: AdminStatusBadge(status: h.status),
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // Backup History Table
          AdminSectionCard(
            title: 'Automated & Manual Backup History',
            subtitle: 'Encrypted storage snapshots with SHA-256 verification hashes',
            padding: EdgeInsets.zero,
            child: AdminDataTableContainer(
              columns: const [
                DataColumn(label: Text('SNAPSHOT ID')),
                DataColumn(label: Text('BACKUP TYPE')),
                DataColumn(label: Text('TIMESTAMP')),
                DataColumn(label: Text('SIZE')),
                DataColumn(label: Text('DURATION')),
                DataColumn(label: Text('TRIGGERED BY')),
                DataColumn(label: Text('STATUS')),
                DataColumn(label: Text('ACTIONS')),
              ],
              emptyState: const AdminEmptyState(title: 'No Backups', description: 'No backup records found.'),
              rows: backups.map<DataRow>((b) {
                return DataRow(
                  cells: [
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(b.id, style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.primary, fontWeight: FontWeight.bold)),
                          Text(AdminFormatters.maskSensitive(b.checksumSha256, visibleEnd: 8), style: AdminTextStyles.caption.copyWith(fontSize: 10)),
                        ],
                      ),
                    ),
                    DataCell(Text(b.type, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(DateFormatters.formatDateTime(b.timestamp), style: AdminTextStyles.caption)),
                  DataCell(Text(AdminFormatters.formatBytes(b.fileSizeBytes), style: AdminTextStyles.bodySmall)),
                  DataCell(Text('${b.durationSeconds}s', style: AdminTextStyles.caption)),
                  DataCell(Text(b.triggeredBy, style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: b.statusDisplayName)),
                  DataCell(
                    TextButton.icon(
                      onPressed: () {
                        backupProvider.selectBackup(b);
                        Navigator.pushNamed(context, AdminRouteNames.restoreWorkflow);
                      },
                      icon: const Icon(Icons.restore, size: 14),
                      label: const Text('Restore Point', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                ],
              );
            }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showManualBackupDialog(BuildContext context, BackupSystemProvider provider) {
    final labelCtrl = TextEditingController(text: 'Pre-Deployment Snapshot');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Manual Database Backup', style: AdminTextStyles.h3),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will snapshot all reading rooms, student admissions, payments, and coordinator records. Simulated backup latency is 1.2s.',
                style: AdminTextStyles.bodySmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: labelCtrl,
                style: AdminTextStyles.bodySmall,
                decoration: const InputDecoration(labelText: 'Snapshot Label / Reason'),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final r = await provider.triggerManualBackup(labelCtrl.text.trim());
              if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
            },
            child: const Text('Initiate Backup'),
          ),
        ],
      ),
    );
  }
}
