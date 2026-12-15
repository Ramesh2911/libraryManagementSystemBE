import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/notifications_provider.dart';

class NotificationsListScreen extends StatelessWidget {
  const NotificationsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = Provider.of<NotificationsProvider>(context);
    final items = notifications.filteredAnnouncements;

    return AdminScaffold(
      currentRoute: AdminRouteNames.notifications,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Notifications & Broadcast Announcements',
            subtitle: 'Dispatch system-wide maintenance notices, urgent platform alerts, and feature updates',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Notifications'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AdminRouteNames.createAnnouncement);
                },
                icon: const Icon(Icons.campaign, size: 16),
                label: const Text('Compose Announcement'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search title, content or recipient audience...',
              onChanged: (q) => notifications.setSearchQuery(q),
            ),
            filters: const [],
          ),

          const SizedBox(height: 16),

          // Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('ANNOUNCEMENT TITLE')),
              DataColumn(label: Text('TYPE')),
              DataColumn(label: Text('TARGET AUDIENCE')),
              DataColumn(label: Text('RECIPIENTS')),
              DataColumn(label: Text('CHANNELS')),
              DataColumn(label: Text('PRIORITY')),
              DataColumn(label: Text('DISPATCH DATE')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Announcements Found',
              description: 'Compose a new announcement to notify library owners.',
            ),
            rows: items.map((a) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        notifications.selectAnnouncement(a);
                        Navigator.pushNamed(context, AdminRouteNames.announcementDetails);
                      },
                      child: Text(
                        a.title,
                        style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(Text(a.typeDisplayName, style: AdminTextStyles.caption)),
                  DataCell(Text(a.targetAudience, style: AdminTextStyles.bodySmall)),
                  DataCell(Text('${a.recipientCount} Owners', style: AdminTextStyles.bodySmall)),
                  DataCell(Text(a.channels.join(', '), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: a.priority)),
                  DataCell(Text(DateFormatters.formatDateTime(a.sentAt ?? a.createdAt), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: a.isSent ? 'Delivered' : 'Draft')),
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      tooltip: 'View Delivery Stats',
                      onPressed: () {
                        notifications.selectAnnouncement(a);
                        Navigator.pushNamed(context, AdminRouteNames.announcementDetails);
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: items.length,
              currentPage: notifications.currentPage,
              itemsPerPage: notifications.itemsPerPage,
              onPageChanged: (p) => notifications.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
