import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/constants/demo_data_constants.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_export_button.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/reading_room_model.dart';
import '../providers/reading_rooms_provider.dart';

class ReadingRoomsListScreen extends StatelessWidget {
  const ReadingRoomsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomsProvider = Provider.of<ReadingRoomsProvider>(context);
    final rooms = roomsProvider.filteredRooms;

    return AdminScaffold(
      currentRoute: AdminRouteNames.readingRooms,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Reading Room Management',
            subtitle: 'Overview of all physical library halls, branches, floor configurations and seat occupancies',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Reading Rooms'),
            ],
            actions: [
              AdminExportButton(
                label: 'Export Rooms (CSV)',
                onExport: () {
                  DemoNotificationService.showInfo(context, 'Exporting ${rooms.length} reading rooms to CSV...');
                },
              ),
            ],
          ),

          // Filter bar
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search room name, code or owner...',
              onChanged: (q) => roomsProvider.setSearchQuery(q),
            ),
            hasActiveFilters: roomsProvider.searchQuery.isNotEmpty ||
                roomsProvider.selectedCity != 'All Cities' ||
                roomsProvider.selectedType != 'All Types' ||
                roomsProvider.selectedStatus != 'All Statuses',
            onResetFilters: () => roomsProvider.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'City',
                value: roomsProvider.selectedCity,
                items: DemoDataConstants.indianCities
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) roomsProvider.setCityFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Room Type',
                value: roomsProvider.selectedType,
                items: DemoDataConstants.roomTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) roomsProvider.setTypeFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Status',
                value: roomsProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  DropdownMenuItem(value: 'Maintenance', child: Text('Maintenance')),
                ],
                onChanged: (v) {
                  if (v != null) roomsProvider.setStatusFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('ROOM NAME & CODE')),
              DataColumn(label: Text('OWNER / TENANT')),
              DataColumn(label: Text('CITY & TYPE')),
              DataColumn(label: Text('FLOORS / ROOMS')),
              DataColumn(label: Text('SEAT OCCUPANCY')),
              DataColumn(label: Text('COORDINATORS')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Reading Rooms Found',
              description: 'Adjust filters or search parameters to inspect branches.',
            ),
            rows: rooms.map((room) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        roomsProvider.selectRoomById(room.id);
                        Navigator.pushNamed(context, AdminRouteNames.readingRoomDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(room.name, style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary)),
                          Text(room.code, style: AdminTextStyles.caption.copyWith(color: AdminColors.textSecondary, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(room.ownerName, style: AdminTextStyles.bodySmall),
                        Text(room.ownerId, style: AdminTextStyles.caption.copyWith(color: AdminColors.textMuted)),
                      ],
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(room.city, style: AdminTextStyles.bodySmall),
                        Text(room.roomType, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(Text('${room.floorsCount} Fl • ${room.roomsCount} Rm', style: AdminTextStyles.bodySmall)),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${room.occupiedSeats} / ${room.totalSeats} seats', style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                        Text('${room.occupancyRate.toStringAsFixed(0)}% full • ${room.vacantSeats} vacant', style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(Text(room.coordinatorNames.join(', '), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: room.statusDisplayName)),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) => _handleRoomAction(context, roomsProvider, room, action),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(children: [Icon(Icons.visibility_outlined, size: 16), SizedBox(width: 8), Text('View Room Details')]),
                        ),
                        const PopupMenuItem(
                          value: 'occupancy',
                          child: Row(children: [Icon(Icons.event_seat_outlined, size: 16), SizedBox(width: 8), Text('Seat Occupancy Grid')]),
                        ),
                        const PopupMenuItem(
                          value: 'coordinators',
                          child: Row(children: [Icon(Icons.badge_outlined, size: 16), SizedBox(width: 8), Text('Assigned Coordinators')]),
                        ),
                        const PopupMenuDivider(),
                        if (room.status == ReadingRoomStatus.active)
                          const PopupMenuItem(
                            value: 'deactivate',
                            child: Row(children: [Icon(Icons.pause, size: 16, color: AdminColors.warning), SizedBox(width: 8), Text('Deactivate Room')]),
                          )
                        else
                          const PopupMenuItem(
                            value: 'activate',
                            child: Row(children: [Icon(Icons.check, size: 16, color: AdminColors.success), SizedBox(width: 8), Text('Activate Room')]),
                          ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: rooms.length,
              currentPage: roomsProvider.currentPage,
              itemsPerPage: roomsProvider.itemsPerPage,
              onPageChanged: (p) => roomsProvider.setPage(p),
            ),
          ),
        ],
      ),
    );
  }

  void _handleRoomAction(
    BuildContext context,
    ReadingRoomsProvider provider,
    ReadingRoomModel room,
    String action,
  ) async {
    provider.selectRoomById(room.id);

    if (action == 'details') {
      Navigator.pushNamed(context, AdminRouteNames.readingRoomDetails);
    } else if (action == 'occupancy') {
      Navigator.pushNamed(context, AdminRouteNames.readingRoomOccupancy);
    } else if (action == 'coordinators') {
      Navigator.pushNamed(context, AdminRouteNames.readingRoomCoordinators);
    } else if (action == 'deactivate') {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Deactivate Reading Room',
        message: 'Mark "${room.name}" as inactive? Students won\'t be able to book slots until reactivated.',
        confirmLabel: 'Deactivate',
        confirmColor: AdminColors.warningDark,
      );
      if (res != null && res['confirmed'] == true) {
        final r = await provider.updateRoomStatus(room.id, ReadingRoomStatus.inactive);
        if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
      }
    } else if (action == 'activate') {
      final r = await provider.updateRoomStatus(room.id, ReadingRoomStatus.active);
      if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
    }
  }
}
