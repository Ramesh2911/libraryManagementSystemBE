import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/reading_room_model.dart';
import '../../owners/providers/owners_provider.dart';
import '../providers/reading_rooms_provider.dart';

class ReadingRoomDetailsScreen extends StatelessWidget {
  const ReadingRoomDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomsProvider = Provider.of<ReadingRoomsProvider>(context);
    final room = roomsProvider.selectedRoom ?? roomsProvider.filteredRooms.first;
    final coordinators = roomsProvider.getRoomCoordinators(room.id);
    final students = roomsProvider.getRoomStudents(room.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.readingRoomDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: room.name,
            subtitle: '${room.code} • ${room.city} • Owner: ${room.ownerName}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Reading Rooms', route: AdminRouteNames.readingRooms),
              BreadcrumbItem(label: room.name),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  final ownersProvider = Provider.of<OwnersProvider>(context, listen: false);
                  ownersProvider.selectOwnerById(room.ownerId);
                  Navigator.pushNamed(context, AdminRouteNames.ownerDetails);
                },
                icon: const Icon(Icons.corporate_fare, size: 16),
                label: const Text('View Owner Account'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AdminRouteNames.readingRoomOccupancy);
                },
                icon: const Icon(Icons.event_seat, size: 16),
                label: const Text('Seat Occupancy Grid'),
              ),
              if (room.status == ReadingRoomStatus.active)
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await AdminConfirmationDialog.show(
                      context,
                      title: 'Deactivate Reading Room',
                      message: 'Temporarily close ${room.name}?',
                      confirmLabel: 'Deactivate',
                      confirmColor: AdminColors.warningDark,
                    );
                    if (res != null && res['confirmed'] == true) {
                      final r = await roomsProvider.updateRoomStatus(room.id, ReadingRoomStatus.inactive);
                      if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.warningDark),
                  icon: const Icon(Icons.pause, size: 16),
                  label: const Text('Deactivate'),
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    final r = await roomsProvider.updateRoomStatus(room.id, ReadingRoomStatus.active);
                    if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.success),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Activate Room'),
                ),
            ],
          ),

          // Overview KPI cards
          Row(
            children: [
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Seats', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${room.totalSeats}', style: AdminTextStyles.h2),
                      Text('${room.vacantSeats} vacant', style: AdminTextStyles.caption.copyWith(color: AdminColors.successDark)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Occupancy Rate', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${room.occupancyRate.toStringAsFixed(1)}%', style: AdminTextStyles.h2.copyWith(color: AdminColors.primary)),
                      Text('${room.occupiedSeats} filled seats', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Admitted Students', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${room.studentCount}', style: AdminTextStyles.h2),
                      Text('Across all shifts', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Est. Monthly Revenue', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text(CurrencyFormatters.formatINR(room.monthlyRevenue), style: AdminTextStyles.h2.copyWith(color: AdminColors.success)),
                      Text('Direct Student Fees', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Detail Grid: Specs & Floor Configuration
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AdminDetailPanel(
                  title: 'Branch Specifications',
                  items: [
                    DetailFieldItem(label: 'Branch Code', value: room.code),
                    DetailFieldItem(label: 'Room Type', value: room.roomType),
                    DetailFieldItem(label: 'Owner / Tenant', value: room.ownerName),
                    DetailFieldItem(label: 'Owner ID', value: room.ownerId),
                    DetailFieldItem(label: 'City', value: room.city),
                    DetailFieldItem(label: 'Address', value: room.address),
                    DetailFieldItem(label: 'Building Floors', value: '${room.floorsCount} Floors'),
                    DetailFieldItem(label: 'Halls / Sub-Rooms', value: '${room.roomsCount} Halls'),
                    DetailFieldItem(label: 'Created On', value: DateFormatters.formatDate(room.createdAt)),
                    DetailFieldItem(label: 'Branch Status', value: room.statusDisplayName, customValue: AdminStatusBadge(status: room.statusDisplayName)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 2,
                child: AdminSectionCard(
                  title: 'Assigned Coordinators (${coordinators.length})',
                  subtitle: 'Staff with desk check-in permissions',
                  trailing: TextButton(
                    onPressed: () => Navigator.pushNamed(context, AdminRouteNames.readingRoomCoordinators),
                    child: const Text('Manage'),
                  ),
                  child: coordinators.isEmpty
                      ? const Text('No coordinators assigned to this branch.', style: AdminTextStyles.caption)
                      : Column(
                          children: coordinators.map((c) {
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                radius: 14,
                                child: Icon(Icons.person, size: 14),
                              ),
                              title: Text(c.name, style: AdminTextStyles.bodyMedium),
                              subtitle: Text(c.phone, style: AdminTextStyles.caption),
                              trailing: AdminStatusBadge(status: c.isActive ? 'Active' : 'Inactive'),
                            );
                          }).toList(),
                        ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Students Admitted in this room
          AdminSectionCard(
            title: 'Current Admitted Students Sample',
            subtitle: 'Real-time student allocations for ${room.name}',
            padding: EdgeInsets.zero,
            child: students.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Text('No student records allocated in sample demo view.', style: AdminTextStyles.caption),
                  )
                : AdminDataTableContainer(
                    columns: const [
                      DataColumn(label: Text('STUDENT NAME')),
                      DataColumn(label: Text('SEAT NUMBER')),
                      DataColumn(label: Text('SHIFT')),
                      DataColumn(label: Text('ADMISSION DATE')),
                      DataColumn(label: Text('MONTHLY FEE')),
                      DataColumn(label: Text('FEE STATUS')),
                    ],
                    rows: students.map<DataRow>((s) {
                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(s.name, style: AdminTextStyles.bodyMedium),
                                Text(s.phone, style: AdminTextStyles.caption),
                              ],
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AdminColors.primaryLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(s.seatNumber, style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AdminColors.primary)),
                            ),
                          ),
                          DataCell(Text(s.shiftName, style: AdminTextStyles.bodySmall)),
                          DataCell(Text(DateFormatters.formatDate(s.admissionDate), style: AdminTextStyles.caption)),
                          DataCell(Text(CurrencyFormatters.formatINR(s.monthlyFee), style: AdminTextStyles.bodySmall)),
                          DataCell(AdminStatusBadge(status: s.feeStatus)),
                        ],
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
