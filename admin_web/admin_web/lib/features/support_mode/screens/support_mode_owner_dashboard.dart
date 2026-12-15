import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/constants/admin_constants.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_stat_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/reading_room_model.dart';
import '../../reading_rooms/providers/reading_rooms_provider.dart';
import '../providers/support_mode_provider.dart';

class SupportModeOwnerDashboard extends StatefulWidget {
  const SupportModeOwnerDashboard({super.key});

  @override
  State<SupportModeOwnerDashboard> createState() => _SupportModeOwnerDashboardState();
}

class _SupportModeOwnerDashboardState extends State<SupportModeOwnerDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supportMode = Provider.of<SupportModeProvider>(context);
    final owner = supportMode.activeOwner;
    final roomsProvider = Provider.of<ReadingRoomsProvider>(context);

    if (owner == null) {
      return const AdminScaffold(
        currentRoute: AdminRouteNames.supportModeDashboard,
        body: Center(
          child: Text('No active Support Mode session. Please select an owner first.'),
        ),
      );
    }

    final rooms = supportMode.activeOwnerRooms;
    final activeRoom = supportMode.activeReadingRoom ?? (rooms.isNotEmpty ? rooms.first : null);
    final students = activeRoom != null ? roomsProvider.getRoomStudents(activeRoom.id) : [];

    return AdminScaffold(
      currentRoute: AdminRouteNames.supportModeDashboard,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Prominent Support Mode Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDBA74), width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.shield, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  AdminConstants.supportModeBanner,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: Color(0xFF9A3412),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: supportMode.elevatedWriteAccess ? AdminColors.errorLight : AdminColors.successLight,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: supportMode.elevatedWriteAccess ? AdminColors.error : AdminColors.success,
                                    ),
                                  ),
                                  child: Text(
                                    supportMode.elevatedWriteAccess ? 'ELEVATED WRITE ACCESS (ACTIVE)' : 'STRICT READ-ONLY',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: supportMode.elevatedWriteAccess ? AdminColors.errorDark : AdminColors.successDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Viewing: ${owner.businessName} (${owner.name}) • Session started: ${DateFormatters.formatTime(supportMode.sessionStartTime)}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF7C2D12)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _toggleElevatedAccess(context, supportMode),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC2410C),
                        side: const BorderSide(color: Color(0xFFEA580C)),
                      ),
                      icon: Icon(supportMode.elevatedWriteAccess ? Icons.lock : Icons.edit_note, size: 14),
                      label: Text(supportMode.elevatedWriteAccess ? 'Revoke Write' : 'Request Write Access', style: const TextStyle(fontSize: 12)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        supportMode.exitSupportMode();
                        DemoNotificationService.showInfo(context, 'Exited Support Mode session.');
                        Navigator.pushReplacementNamed(context, AdminRouteNames.owners);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC2410C)),
                      icon: const Icon(Icons.exit_to_app, size: 14),
                      label: const Text('Exit Support Mode', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Reading Room Branch Selector
          if (rooms.isNotEmpty)
            Row(
              children: [
                const Text('Active Branch:', style: AdminTextStyles.caption),
                const SizedBox(width: 10),
                DropdownButton<ReadingRoomModel>(
                  value: activeRoom,
                  items: rooms.map((r) {
                    return DropdownMenuItem(
                      value: r,
                      child: Text('${r.name} (${r.code})'),
                    );
                  }).toList(),
                  onChanged: (r) {
                    if (r != null) supportMode.selectRoom(r);
                  },
                ),
              ],
            ),

          const SizedBox(height: 16),

          // Owner Dashboard Stats Row (Simulated Owner View)
          Row(
            children: [
              Expanded(
                child: AdminStatCard(
                  title: 'TODAY\'S CHECK-INS',
                  value: '118',
                  subtitle: 'Morning & evening shifts',
                  icon: Icons.qr_code_scanner,
                  color: AdminColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminStatCard(
                  title: 'ACTIVE SEATS',
                  value: '${activeRoom?.occupiedSeats ?? 0}',
                  subtitle: 'of ${activeRoom?.totalSeats ?? 0} seats occupied',
                  icon: Icons.event_seat,
                  color: AdminColors.secondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminStatCard(
                  title: 'THIS MONTH FEES',
                  value: CurrencyFormatters.formatINR(activeRoom?.monthlyRevenue ?? 0),
                  subtitle: 'Student collections',
                  icon: Icons.account_balance_wallet,
                  color: AdminColors.success,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminStatCard(
                  title: 'PENDING DUES',
                  value: '₹8,400',
                  subtitle: '6 students pending renewal',
                  icon: Icons.pending_actions,
                  color: AdminColors.warning,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Owner Tabs
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AdminColors.border)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AdminColors.primary,
              unselectedLabelColor: AdminColors.textSecondary,
              labelStyle: AdminTextStyles.bodyMedium,
              indicatorColor: AdminColors.primary,
              tabs: const [
                Tab(text: 'Reading Rooms'),
                Tab(text: 'Students Roster'),
                Tab(text: 'Seat Allocation Grid'),
                Tab(text: 'Fee Collections'),
                Tab(text: 'Branch Settings'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tab View
          SizedBox(
            height: 400,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Reading Rooms
                ListView.separated(
                  itemCount: rooms.length,
                  separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
                  itemBuilder: (context, index) {
                    final r = rooms[index];
                    return ListTile(
                      leading: const Icon(Icons.meeting_room, color: AdminColors.primary),
                      title: Text(r.name, style: AdminTextStyles.bodyMedium),
                      subtitle: Text('${r.code} • ${r.roomType} • ${r.address}', style: AdminTextStyles.caption),
                      trailing: Text('${r.occupiedSeats}/${r.totalSeats} seats', style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                    );
                  },
                ),

                // Tab 2: Students
                AdminDataTableContainer(
                  columns: const [
                    DataColumn(label: Text('STUDENT NAME')),
                    DataColumn(label: Text('MOBILE')),
                    DataColumn(label: Text('SEAT NUMBER')),
                    DataColumn(label: Text('SHIFT')),
                    DataColumn(label: Text('MONTHLY FEE')),
                    DataColumn(label: Text('STATUS')),
                  ],
                  emptyState: const AdminEmptyState(title: 'No Students', description: 'No student records in sample view.'),
                  rows: students.map<DataRow>((s) {
                    return DataRow(
                      cells: [
                        DataCell(Text(s.name, style: AdminTextStyles.bodyMedium)),
                        DataCell(Text(s.phone, style: AdminTextStyles.caption)),
                        DataCell(Text(s.seatNumber, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold))),
                        DataCell(Text(s.shiftName, style: AdminTextStyles.caption)),
                        DataCell(Text(CurrencyFormatters.formatINR(s.monthlyFee), style: AdminTextStyles.bodySmall)),
                        DataCell(AdminStatusBadge(status: s.feeStatus)),
                      ],
                    );
                  }).toList(),
                ),

                // Tab 3: Seat Allocation
                GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 10,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.3,
                  ),
                  itemCount: 30,
                  itemBuilder: (context, index) {
                    final isOccupied = index % 3 != 0;
                    return Container(
                      decoration: BoxDecoration(
                        color: isOccupied ? AdminColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: isOccupied ? AdminColors.primaryDark : AdminColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'S-${index + 1}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isOccupied ? Colors.white : AdminColors.textPrimary,
                        ),
                      ),
                    );
                  },
                ),

                // Tab 4: Fee Collections
                const Center(
                  child: Text('Simulated student fee ledger synchronized with coordinator cash register.', style: AdminTextStyles.bodySmall),
                ),

                // Tab 5: Branch Settings
                const Center(
                  child: Text('Branch shifts: Morning (7am-2pm), Evening (2pm-10pm), Full Day (24x7). Biometric sync: Online.', style: AdminTextStyles.bodySmall),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toggleElevatedAccess(BuildContext context, SupportModeProvider provider) async {
    if (!provider.elevatedWriteAccess) {
      final res = await AdminConfirmationDialog.show(
        context,
        title: 'CAUTION: Request Elevated Write Access',
        message: 'Elevating to write access allows altering tenant records directly. All modifications are logged with your Super Admin digital signature. Type confirmation phrase to activate.',
        confirmLabel: 'Enable Write Access',
        isDestructive: true,
        requireTypedText: 'ELEVATE ACCESS',
        askReason: true,
        reasonHint: 'e.g., Authorized by owner over verified phone call...',
      );
      if (res != null && res['confirmed'] == true) {
        provider.toggleElevatedWriteAccess(true);
        if (context.mounted) DemoNotificationService.showSuccess(context, 'Elevated write access granted for this session.');
      }
    } else {
      provider.toggleElevatedWriteAccess(false);
      DemoNotificationService.showInfo(context, 'Reverted to strict read-only mode.');
    }
  }
}
