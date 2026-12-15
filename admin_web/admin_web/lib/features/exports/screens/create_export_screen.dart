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
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/owner_model.dart';
import '../../owners/providers/owners_provider.dart';
import '../providers/data_exports_provider.dart';

class CreateExportScreen extends StatefulWidget {
  const CreateExportScreen({super.key});

  @override
  State<CreateExportScreen> createState() => _CreateExportScreenState();
}

class _CreateExportScreenState extends State<CreateExportScreen> {
  OwnerModel? _selectedOwner;
  String _selectedExportType = DemoDataConstants.exportCategories.first;
  String _selectedFormat = 'Excel';
  String _selectedDateRange = 'Last 30 Days';

  @override
  Widget build(BuildContext context) {
    final ownersProvider = Provider.of<OwnersProvider>(context);
    final owners = ownersProvider.filteredOwners;
    _selectedOwner ??= owners.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.createExport,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Initiate Tenant Data Export',
            subtitle: 'Securely extract isolated library records for auditing, backup, or owner compliance requests',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Data Exports', route: AdminRouteNames.dataExports),
              BreadcrumbItem(label: 'New Export'),
            ],
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton.icon(
                onPressed: _handleTriggerExport,
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Queue Export Job'),
              ),
            ],
          ),

          // Configuration Cards
          AdminSectionCard(
            title: 'Step 1: Select Target Owner & Tenant Isolation',
            subtitle: 'Only data matching the selected tenant will be extracted',
            child: DropdownButtonFormField<OwnerModel>(
              value: _selectedOwner,
              items: owners.map((o) {
                return DropdownMenuItem(
                  value: o,
                  child: Text('${o.businessName} (${o.name} • ${o.city})'),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedOwner = v);
              },
              decoration: const InputDecoration(labelText: 'Target Owner Business'),
            ),
          ),

          const SizedBox(height: 20),

          AdminSectionCard(
            title: 'Step 2: Choose Data Entity & Date Scope',
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _selectedExportType,
                    items: DemoDataConstants.exportCategories.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedExportType = v);
                    },
                    decoration: const InputDecoration(labelText: 'Data Entity Type'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedDateRange,
                    items: const [
                      DropdownMenuItem(value: 'Last 30 Days', child: Text('Last 30 Days')),
                      DropdownMenuItem(value: 'Current Academic Term', child: Text('Current Term (90 Days)')),
                      DropdownMenuItem(value: 'FY 2025-26', child: Text('Full Financial Year')),
                      DropdownMenuItem(value: 'All Time (Complete Ledger)', child: Text('All Time (Complete)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedDateRange = v);
                    },
                    decoration: const InputDecoration(labelText: 'Timeframe Scope'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          AdminSectionCard(
            title: 'Step 3: Select File Format',
            child: Wrap(
              spacing: 16,
              children: ['Excel', 'CSV', 'PDF'].map((format) {
                final isSelected = _selectedFormat == format;
                return ChoiceChip(
                  label: Text('$format Format'),
                  selected: isSelected,
                  selectedColor: AdminColors.primary,
                  labelStyle: TextStyle(color: isSelected ? Colors.white : AdminColors.textPrimary, fontWeight: FontWeight.bold),
                  onSelected: (val) {
                    if (val) setState(() => _selectedFormat = format);
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 24),

          // Security & Scope Review
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AdminColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminColors.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.security, size: 20, color: AdminColors.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Export Scope & Compliance Check',
                      style: AdminTextStyles.h3.copyWith(color: AdminColors.primaryDark),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Extracted Data: "$_selectedExportType" for ${_selectedOwner?.businessName} ($_selectedDateRange). '
                  'The output file will be generated in $_selectedFormat format and logged with immutable SHA-256 integrity checksums.',
                  style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleTriggerExport() async {
    final res = await AdminConfirmationDialog.show(
      context,
      title: 'Queue Compliance Export Job',
      message: 'Prepare export file for ${_selectedOwner?.name} (${_selectedExportType}) in $_selectedFormat format? (Demo simulation)',
      confirmLabel: 'Confirm & Run Job',
    );

    if (res != null && res['confirmed'] == true) {
      final exports = Provider.of<DataExportsProvider>(context, listen: false);
      final r = await exports.triggerNewExportJob(
        ownerId: _selectedOwner!.id,
        ownerName: _selectedOwner!.name,
        exportType: _selectedExportType,
        format: _selectedFormat,
        dateRangeScope: _selectedDateRange,
      );

      if (mounted) {
        DemoNotificationService.showSuccess(context, r.message);
        Navigator.pop(context);
      }
    }
  }
}

class ExportJobDetailsScreen extends StatelessWidget {
  const ExportJobDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final exports = Provider.of<DataExportsProvider>(context);
    final j = exports.selectedJob ?? exports.filteredExportJobs.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.exportJobDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Job ${j.id}: ${j.exportType}',
            subtitle: 'Target: ${j.ownerName} • Format: ${j.format}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Data Exports', route: AdminRouteNames.dataExports),
              BreadcrumbItem(label: j.id),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () {
                  DemoNotificationService.showSuccess(
                    context,
                    'Downloading simulated file: ${j.downloadFileName}',
                  );
                },
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Download Export File'),
              ),
            ],
          ),
          AdminDetailPanel(
            title: 'Export Job Execution Audit',
            items: [
              DetailFieldItem(label: 'Job ID', value: j.id),
              DetailFieldItem(label: 'Export Entity Type', value: j.exportType),
              DetailFieldItem(label: 'Target Owner', value: j.ownerName),
              DetailFieldItem(label: 'Tenant ID', value: j.ownerId),
              DetailFieldItem(label: 'Branch Scope', value: j.readingRoomName ?? 'All Branches'),
              DetailFieldItem(label: 'Date Scope', value: j.dateRangeScope),
              DetailFieldItem(label: 'Output Format', value: j.format),
              DetailFieldItem(label: 'Records Compiled', value: '${j.recordCount} rows'),
              DetailFieldItem(label: 'Estimated File Size', value: '${(j.fileSizeBytes / 1024).toStringAsFixed(1)} KB'),
              DetailFieldItem(label: 'Requested By', value: j.requestedByAdmin),
              DetailFieldItem(label: 'Request Timestamp', value: DateFormatters.formatDateTime(j.requestedAt)),
              DetailFieldItem(label: 'Job Status', value: j.statusDisplayName, customValue: AdminStatusBadge(status: j.statusDisplayName)),
            ],
          ),
        ],
      ),
    );
  }
}
