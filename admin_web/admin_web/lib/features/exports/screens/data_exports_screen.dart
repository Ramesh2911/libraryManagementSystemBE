import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/admin_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/data_exports_provider.dart';

class DataExportsScreen extends StatelessWidget {
  const DataExportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final exports = Provider.of<DataExportsProvider>(context);
    final jobs = exports.filteredExportJobs;

    return AdminScaffold(
      currentRoute: AdminRouteNames.dataExports,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Owner Data Exports & Compliance Jobs',
            subtitle: 'Generate GDPR/DPDP-compliant data packages: student rosters, fee ledgers, seat grids and revenue audits',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Data Exports'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AdminRouteNames.createExport);
                },
                icon: const Icon(Icons.add_to_photos_outlined, size: 16),
                label: const Text('Initiate New Data Export'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by export type, owner or job ID...',
              onChanged: (q) => exports.setSearchQuery(q),
            ),
            filters: const [],
          ),

          const SizedBox(height: 16),

          // Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('JOB ID & FORMAT')),
              DataColumn(label: Text('EXPORT DATA TYPE')),
              DataColumn(label: Text('TARGET OWNER')),
              DataColumn(label: Text('BRANCH SCOPE')),
              DataColumn(label: Text('DATE RANGE')),
              DataColumn(label: Text('RECORDS / SIZE')),
              DataColumn(label: Text('REQUESTED BY')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Data Exports Found',
              description: 'Initiate a new export job to compile tenant data files.',
            ),
            rows: jobs.map((j) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        exports.selectJob(j);
                        Navigator.pushNamed(context, AdminRouteNames.exportJobDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(j.id, style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.primary, fontWeight: FontWeight.w700)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AdminColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(j.format, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DataCell(Text(j.exportType, style: AdminTextStyles.bodyMedium)),
                  DataCell(Text(j.ownerName, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(j.readingRoomName ?? 'All Rooms', style: AdminTextStyles.caption)),
                  DataCell(Text(j.dateRangeScope, style: AdminTextStyles.caption)),
                  DataCell(
                    Text(
                      j.recordCount > 0 ? '${j.recordCount} rows • ${AdminFormatters.formatBytes(j.fileSizeBytes)}' : 'Processing...',
                      style: AdminTextStyles.caption,
                    ),
                  ),
                  DataCell(Text(j.requestedByAdmin, style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: j.statusDisplayName)),
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.download, size: 18, color: AdminColors.primary),
                      tooltip: 'Download File (Demo)',
                      onPressed: () {
                        DemoNotificationService.showSuccess(
                          context,
                          'Downloading simulated file "${j.downloadFileName}" (${AdminFormatters.formatBytes(j.fileSizeBytes)})...',
                        );
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: jobs.length,
              currentPage: exports.currentPage,
              itemsPerPage: exports.itemsPerPage,
              onPageChanged: (p) => exports.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
