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
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../shared/models/system_backup_model.dart';
import '../providers/backup_system_provider.dart';

class RestoreWorkflowScreen extends StatefulWidget {
  const RestoreWorkflowScreen({super.key});

  @override
  State<RestoreWorkflowScreen> createState() => _RestoreWorkflowScreenState();
}

class _RestoreWorkflowScreenState extends State<RestoreWorkflowScreen> {
  BackupRecordModel? _selected;
  final _phraseController = TextEditingController();
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _phraseController.addListener(() {
      setState(() {
        _canSubmit = _phraseController.text.trim() == 'RESTORE DATABASE';
      });
    });
  }

  @override
  void dispose() {
    _phraseController.dispose();
    super.dispose();
  }

  void _executeRestore(BackupSystemProvider provider) async {
    if (_canSubmit && _selected != null) {
      final r = await provider.executeSimulatedRestore(_selected!.id, _phraseController.text);
      if (mounted) {
        DemoNotificationService.showSuccess(context, r.message);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<BackupSystemProvider>(context);
    final backups = provider.backups;
    _selected ??= provider.selectedBackup ?? backups.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.restoreWorkflow,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Database Restoration Workflow',
            subtitle: 'Rollback live cluster to a known immutable snapshot point',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Backup & System', route: AdminRouteNames.backupSystem),
              BreadcrumbItem(label: 'Restore Wizard'),
            ],
          ),

          // High Risk Warning Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AdminColors.errorLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminColors.error.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AdminColors.errorDark, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CRITICAL WARNING: RESTORATION WILL OVERWRITE LIVE DATA',
                        style: AdminTextStyles.h3.copyWith(color: AdminColors.errorDark),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Restoring a snapshot replaces the current operational database with historical records. '
                        'Any student admissions, fee payments, or coordinator logs created after this snapshot will be reverted. '
                        'In this demo environment, the process is simulated and logged in the immutable audit trail.',
                        style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.errorDark),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Step 1: Select Snapshot
          AdminSectionCard(
            title: 'Step 1: Select Target Backup Snapshot',
            child: DropdownButtonFormField<BackupRecordModel>(
              value: _selected,
              items: backups.map((b) {
                return DropdownMenuItem(
                  value: b,
                  child: Text('${b.id} • ${b.type} (${DateFormatters.formatDateTime(b.timestamp)})'),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selected = v);
              },
              decoration: const InputDecoration(labelText: 'Available Snapshots'),
            ),
          ),

          const SizedBox(height: 20),

          // Step 2: Snapshot Details
          if (_selected != null)
            AdminDetailPanel(
              title: 'Step 2: Verify Snapshot Integrity Details',
              items: [
                DetailFieldItem(label: 'Snapshot Identifier', value: _selected!.id),
                DetailFieldItem(label: 'Creation Timestamp', value: DateFormatters.formatDateTime(_selected!.timestamp)),
                DetailFieldItem(label: 'Backup Type', value: _selected!.type),
                DetailFieldItem(label: 'Archive Size', value: AdminFormatters.formatBytes(_selected!.fileSizeBytes)),
                DetailFieldItem(label: 'Storage URI', value: _selected!.storageLocation),
                DetailFieldItem(label: 'SHA-256 Checksum', value: _selected!.checksumSha256),
                DetailFieldItem(label: 'Triggered By', value: _selected!.triggeredBy),
              ],
            ),

          const SizedBox(height: 20),

          // Step 3: Typed Confirmation
          AdminSectionCard(
            title: 'Step 3: Typed Authorization Confirmation',
            subtitle: 'To execute restoration, type "RESTORE DATABASE" below',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _phraseController,
                  style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    hintText: 'Type: RESTORE DATABASE',
                    prefixIcon: Icon(Icons.security, size: 18),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _canSubmit && !provider.isRestoring ? () => _executeRestore(provider) : null,
                      style: ElevatedButton.styleFrom(backgroundColor: AdminColors.error),
                      icon: provider.isRestoring
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.settings_backup_restore, size: 16),
                      label: Text(provider.isRestoring ? 'Restoring Snapshot...' : 'Execute Restoration'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
