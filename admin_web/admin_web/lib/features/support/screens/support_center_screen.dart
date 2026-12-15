import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/constants/demo_data_constants.dart';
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
import '../../../shared/models/support_ticket_model.dart';
import '../../owners/providers/owners_provider.dart';
import '../../support_mode/providers/support_mode_provider.dart';
import '../providers/support_provider.dart';

class SupportCenterScreen extends StatelessWidget {
  const SupportCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final support = Provider.of<SupportProvider>(context);
    final tickets = support.filteredTickets;
    final pageTickets = tickets
        .skip((support.currentPage - 1) * support.itemsPerPage)
        .take(support.itemsPerPage)
        .toList();
    final hasActiveFilters = support.searchQuery.isNotEmpty ||
        support.selectedCategory != 'All Categories' ||
        support.selectedPriority != 'All Priorities' ||
        support.selectedStatus != 'All Statuses';

    return AdminScaffold(
      currentRoute: AdminRouteNames.support,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Support & Help Desk Operations',
            subtitle: 'Central issue tracker for library owners, operational escalations, WhatsApp communication and ticket triage',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Support Center'),
            ],
            actions: [
              AdminExportButton(
                label: 'Export Tickets (CSV)',
                onExport: () {
                  DemoNotificationService.showInfo(context, 'Exporting ${tickets.length} support tickets...');
                },
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search by ticket ID, subject or owner...',
              onChanged: (q) => support.setSearchQuery(q),
            ),
            hasActiveFilters: support.searchQuery.isNotEmpty ||
                support.selectedCategory != 'All Categories' ||
                support.selectedPriority != 'All Priorities' ||
                support.selectedStatus != 'All Statuses',
            onResetFilters: () => support.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Category',
                value: support.selectedCategory,
                items: DemoDataConstants.ticketCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) support.setCategoryFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Priority',
                value: support.selectedPriority,
                items: const [
                  DropdownMenuItem(value: 'All Priorities', child: Text('All Priorities')),
                  DropdownMenuItem(value: 'Low', child: Text('Low')),
                  DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'High', child: Text('High')),
                  DropdownMenuItem(value: 'Critical', child: Text('Critical')),
                ],
                onChanged: (v) {
                  if (v != null) support.setPriorityFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Status',
                value: support.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'New', child: Text('New')),
                  DropdownMenuItem(value: 'In Progress', child: Text('In Progress')),
                  DropdownMenuItem(value: 'Waiting for Owner', child: Text('Waiting for Owner')),
                  DropdownMenuItem(value: 'Resolved', child: Text('Resolved')),
                  DropdownMenuItem(value: 'Closed', child: Text('Closed')),
                ],
                onChanged: (v) {
                  if (v != null) support.setStatusFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('TICKET ID & PRIORITY')),
              DataColumn(label: Text('OWNER / CONTACT')),
              DataColumn(label: Text('AFFECTED ROOM')),
              DataColumn(label: Text('CATEGORY')),
              DataColumn(label: Text('PROBLEM SUMMARY')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('CREATED')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: AdminEmptyState(
              title: 'No Tickets Found',
              description: 'Try modifying your search or priority filters.',
              action: hasActiveFilters
                  ? OutlinedButton.icon(
                      onPressed: support.resetFilters,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Clear Filters'),
                    )
                  : null,
            ),
            rows: pageTickets.map((t) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        support.selectTicketById(t.id);
                        Navigator.pushNamed(context, AdminRouteNames.supportTicketDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            t.id,
                            style: AdminTextStyles.bodyMedium.copyWith(
                              color: AdminColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AdminStatusBadge(status: t.priorityDisplayName),
                        ],
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          t.ownerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(t.ownerMobile, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        t.readingRoomName ?? 'All Rooms (Tenant level)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminTextStyles.caption,
                      ),
                    ),
                  ),
                  DataCell(Text(t.category, style: AdminTextStyles.bodySmall)),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 200, maxWidth: 340),
                      child: Tooltip(
                        message: t.subject,
                        child: Text(
                          t.subject,
                          style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  DataCell(AdminStatusBadge(status: t.statusDisplayName)),
                  DataCell(Text(DateFormatters.timeAgo(t.createdAt), style: AdminTextStyles.caption)),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) => _handleTicketQuickAction(context, support, t, action),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('Open Ticket Console')]),
                        ),
                        const PopupMenuItem(
                          value: 'call',
                          child: Row(children: [Icon(Icons.phone_outlined, size: 16, color: AdminColors.success), SizedBox(width: 8), Text('Call Owner')]),
                        ),
                        const PopupMenuItem(
                          value: 'whatsapp',
                          child: Row(children: [Icon(Icons.chat_bubble_outline, size: 16, color: Color(0xFF25D366)), SizedBox(width: 8), Text('Open WhatsApp')]),
                        ),
                        const PopupMenuItem(
                          value: 'support_mode',
                          child: Row(children: [Icon(Icons.remove_red_eye_outlined, size: 16, color: AdminColors.primary), SizedBox(width: 8), Text('Enter Support Mode')]),
                        ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: tickets.length,
              currentPage: support.currentPage,
              itemsPerPage: support.itemsPerPage,
              onPageChanged: support.setPage,
              onItemsPerPageChanged: support.setItemsPerPage,
            ),
          ),
        ],
      ),
    );
  }

  void _handleTicketQuickAction(
    BuildContext context,
    SupportProvider support,
    SupportTicketModel t,
    String action,
  ) async {
    support.selectTicketById(t.id);

    if (action == 'details') {
      Navigator.pushNamed(context, AdminRouteNames.supportTicketDetails);
    } else if (action == 'call') {
      final uri = Uri.parse('tel:${t.ownerMobile.replaceAll(' ', '')}');
      try {
        await launchUrl(uri);
      } catch (_) {
        if (context.mounted) {
          DemoNotificationService.showInfo(context, 'Simulated call trigger to ${t.ownerMobile}');
        }
      }
    } else if (action == 'whatsapp') {
      final cleanWa = t.ownerWhatsapp.replaceAll(RegExp(r'\D'), '');
      final uri = Uri.parse('https://wa.me/$cleanWa?text=Hi%20${Uri.encodeComponent(t.ownerName)},%20regarding%20LIBWORK%20ticket%20${t.id}');
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        if (context.mounted) {
          DemoNotificationService.showInfo(context, 'Simulated WhatsApp link trigger to $cleanWa');
        }
      }
    } else if (action == 'support_mode') {
      final ownersProvider = Provider.of<OwnersProvider>(context, listen: false);
      final match = ownersProvider.filteredOwners.where((o) => o.id == t.ownerId).toList();
      if (match.isNotEmpty) {
        final supportMode = Provider.of<SupportModeProvider>(context, listen: false);
        supportMode.enterSupportMode(match.first);
        DemoNotificationService.showInfo(context, 'Entered Support Mode for "${t.ownerName}".');
        Navigator.pushNamed(context, AdminRouteNames.supportModeDashboard);
      }
    }
  }
}
