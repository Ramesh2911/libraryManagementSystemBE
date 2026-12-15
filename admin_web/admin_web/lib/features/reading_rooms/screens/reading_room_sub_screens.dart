import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/reading_rooms_provider.dart';

class ReadingRoomOccupancyScreen extends StatefulWidget {
  const ReadingRoomOccupancyScreen({super.key});

  @override
  State<ReadingRoomOccupancyScreen> createState() => _ReadingRoomOccupancyScreenState();
}

class _ReadingRoomOccupancyScreenState extends State<ReadingRoomOccupancyScreen> {
  String _selectedShift = 'Morning (7am - 2pm)';
  String? _selectedSeat;

  @override
  Widget build(BuildContext context) {
    final roomsProvider = Provider.of<ReadingRoomsProvider>(context);
    final room = roomsProvider.selectedRoom ?? roomsProvider.filteredRooms.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.readingRoomOccupancy,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Seat Occupancy Grid: ${room.name}',
            subtitle: 'Visual seat floor map for ${room.code} (${room.roomType}) • ${room.city}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Reading Rooms', route: AdminRouteNames.readingRooms),
              BreadcrumbItem(label: room.name, route: AdminRouteNames.readingRoomDetails),
              const BreadcrumbItem(label: 'Occupancy Grid'),
            ],
            actions: [
              DropdownButton<String>(
                value: _selectedShift,
                items: const [
                  DropdownMenuItem(value: 'Morning (7am - 2pm)', child: Text('Shift: Morning (7am - 2pm)')),
                  DropdownMenuItem(value: 'Evening (2pm - 10pm)', child: Text('Shift: Evening (2pm - 10pm)')),
                  DropdownMenuItem(value: 'Full Day (24x7)', child: Text('Shift: Full Day (24x7)')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedShift = v);
                },
              ),
            ],
          ),

          // Legend
          Row(
            children: [
              _LegendDot(color: AdminColors.primary, label: 'Occupied (${room.occupiedSeats})'),
              const SizedBox(width: 16),
              _LegendDot(color: Colors.white, borderColor: AdminColors.border, label: 'Vacant (${room.vacantSeats})'),
              const SizedBox(width: 16),
              _LegendDot(color: AdminColors.warning, label: 'Reserved / Pending (3)'),
              const SizedBox(width: 16),
              _LegendDot(color: AdminColors.error, label: 'Maintenance (1)'),
            ],
          ),

          const SizedBox(height: 20),

          // Visual Seat Grid (40 Seats representation)
          AdminSectionCard(
            title: 'Floor 1 — Main Hall (${room.roomType})',
            subtitle: 'Click any cubicle to view student booking metadata',
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 10,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.2,
              ),
              itemCount: 40,
              itemBuilder: (context, index) {
                final seatNumber = 'A-${(index + 1).toString().padLeft(2, '0')}';
                final isOccupied = index % 3 != 0;
                final isSelected = _selectedSeat == seatNumber;

                Color bgColor = isOccupied ? AdminColors.primary : Colors.white;
                Color textColor = isOccupied ? Colors.white : AdminColors.textPrimary;

                if (isSelected) {
                  bgColor = AdminColors.secondary;
                  textColor = Colors.white;
                }

                return InkWell(
                  onTap: () {
                    setState(() => _selectedSeat = seatNumber);
                    DemoNotificationService.showInfo(
                      context,
                      'Seat $seatNumber: ${isOccupied ? "Occupied by student (Aditya / STU-1001)" : "Vacant and bookable"}',
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: isOccupied ? AdminColors.primaryDark : AdminColors.border),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chair_outlined, size: 14, color: textColor),
                        const SizedBox(height: 2),
                        Text(
                          seatNumber,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final Color? borderColor;
  final String label;

  const _LegendDot({required this.color, this.borderColor, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor ?? color),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class ReadingRoomCoordinatorsScreen extends StatelessWidget {
  const ReadingRoomCoordinatorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomsProvider = Provider.of<ReadingRoomsProvider>(context);
    final room = roomsProvider.selectedRoom ?? roomsProvider.filteredRooms.first;
    final coordinators = roomsProvider.getRoomCoordinators(room.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.readingRoomCoordinators,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Assigned Coordinators: ${room.name}',
            subtitle: 'On-premise desk coordinators assigned to ${room.code}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Reading Rooms', route: AdminRouteNames.readingRooms),
              BreadcrumbItem(label: room.name, route: AdminRouteNames.readingRoomDetails),
              const BreadcrumbItem(label: 'Coordinators'),
            ],
          ),
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('COORDINATOR ID')),
              DataColumn(label: Text('FULL NAME')),
              DataColumn(label: Text('MOBILE')),
              DataColumn(label: Text('EMAIL')),
              DataColumn(label: Text('ASSIGNED ON')),
              DataColumn(label: Text('STATUS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Coordinators',
              description: 'No staff coordinators registered for this room branch.',
            ),
            rows: coordinators.map<DataRow>((c) {
              return DataRow(
                cells: [
                  DataCell(Text(c.id, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Text(c.name, style: AdminTextStyles.bodyMedium)),
                  DataCell(Text(c.phone, style: AdminTextStyles.caption)),
                  DataCell(Text(c.email, style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.formatDate(c.assignedDate), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: c.isActive ? 'Active' : 'Inactive')),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
