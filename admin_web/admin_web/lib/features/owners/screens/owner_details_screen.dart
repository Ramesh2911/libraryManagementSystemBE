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
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/owner_model.dart';
import '../../support_mode/providers/support_mode_provider.dart';
import '../providers/owners_provider.dart';

class OwnerDetailsScreen extends StatefulWidget {
  const OwnerDetailsScreen({super.key});

  @override
  State<OwnerDetailsScreen> createState() => _OwnerDetailsScreenState();
}

class _OwnerDetailsScreenState extends State<OwnerDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ownersProvider = Provider.of<OwnersProvider>(context);
    final owner = ownersProvider.selectedOwner ?? ownersProvider.filteredOwners.first;

    final rooms = ownersProvider.getOwnerReadingRooms(owner.id);
    final subs = ownersProvider.getOwnerSubscriptions(owner.id);
    final payments = ownersProvider.getOwnerPayments(owner.id);
    final tickets = ownersProvider.getOwnerTickets(owner.id);
    final auditTrail = ownersProvider.getOwnerAuditTrail(owner.id);

    return AdminScaffold(
      currentRoute: AdminRouteNames.ownerDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: owner.businessName,
            subtitle: 'Owned by ${owner.name} • ${owner.city} • ID: ${owner.id}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Owners', route: AdminRouteNames.owners),
              BreadcrumbItem(label: owner.name),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  final supportMode = Provider.of<SupportModeProvider>(context, listen: false);
                  supportMode.enterSupportMode(owner);
                  DemoNotificationService.showInfo(context, 'Entered Support Mode for "${owner.name}".');
                  Navigator.pushNamed(context, AdminRouteNames.supportModeDashboard);
                },
                icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                label: const Text('View as Owner (Support Mode)'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final res = await AdminConfirmationDialog.show(
                    context,
                    title: 'Reset Owner Access',
                    message: 'Dispatch reset credentials link to ${owner.email} and WhatsApp.',
                    confirmLabel: 'Send Link',
                  );
                  if (res != null && res['confirmed'] == true) {
                    final r = await ownersProvider.triggerPasswordResetWorkflow(owner.id);
                    if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                  }
                },
                icon: const Icon(Icons.lock_reset, size: 16),
                label: const Text('Reset Access'),
              ),
              if (owner.status == OwnerStatus.active)
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await AdminConfirmationDialog.show(
                      context,
                      title: 'Suspend Account',
                      message: 'Temporarily pause reading room operations for ${owner.businessName}.',
                      confirmLabel: 'Suspend',
                      confirmColor: AdminColors.warningDark,
                      askReason: true,
                    );
                    if (res != null && res['confirmed'] == true) {
                      final r = await ownersProvider.updateOwnerStatus(owner.id, OwnerStatus.suspended, reason: res['reason']);
                      if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.warningDark),
                  icon: const Icon(Icons.pause, size: 16),
                  label: const Text('Suspend'),
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    final r = await ownersProvider.updateOwnerStatus(owner.id, OwnerStatus.active);
                    if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminColors.success),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Restore Active'),
                ),
            ],
          ),

          // Top Info Cards Summary
          Row(
            children: [
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.meeting_room, color: AdminColors.primary),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${rooms.length}', style: AdminTextStyles.h2),
                          const Text('Reading Rooms', style: AdminTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.event_seat, color: AdminColors.secondary),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${owner.occupiedSeats}/${owner.totalSeats}', style: AdminTextStyles.h2),
                          const Text('Seats (Occupied/Total)', style: AdminTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.card_membership, color: AdminColors.purple),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(owner.subscriptionPlanName, style: AdminTextStyles.h3),
                          Text('Status: ${owner.subscriptionStatus}', style: AdminTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminSectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user, color: AdminColors.success),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdminStatusBadge(status: owner.statusDisplayName),
                          const SizedBox(height: 2),
                          Text('Reg: ${DateFormatters.formatDate(owner.registrationDate)}', style: AdminTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Tabs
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
              tabs: [
                const Tab(text: 'Profile & Contact'),
                Tab(text: 'Reading Rooms (${rooms.length})'),
                Tab(text: 'Subscription History (${subs.length})'),
                Tab(text: 'Payments (${payments.length})'),
                Tab(text: 'Support Tickets (${tickets.length})'),
                Tab(text: 'Activity Trail (${auditTrail.length})'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tab Content
          SizedBox(
            height: 480,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Profile & Contact
                _buildProfileTab(owner),

                // Tab 2: Reading Rooms
                _buildRoomsTab(context, rooms),

                // Tab 3: Subscriptions
                _buildSubscriptionsTab(context, subs),

                // Tab 4: Payments
                _buildPaymentsTab(context, payments),

                // Tab 5: Support Tickets
                _buildTicketsTab(context, tickets),

                // Tab 6: Activity Trail
                _buildAuditTrailTab(auditTrail),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab(OwnerModel owner) {
    return SingleChildScrollView(
      child: Column(
        children: [
          AdminDetailPanel(
            title: 'Owner Business Information',
            items: [
              DetailFieldItem(label: 'Owner Full Name', value: owner.name),
              DetailFieldItem(label: 'Business / Trade Name', value: owner.businessName),
              DetailFieldItem(label: 'Registered Email', value: owner.email),
              DetailFieldItem(label: 'Mobile Contact', value: owner.phone),
              DetailFieldItem(label: 'City / Education Hub', value: owner.city),
              DetailFieldItem(label: 'Full Address', value: owner.address),
              DetailFieldItem(label: 'Registration Date', value: DateFormatters.formatDateTime(owner.registrationDate)),
              DetailFieldItem(label: 'Account Status', value: owner.statusDisplayName, customValue: AdminStatusBadge(status: owner.statusDisplayName)),
              DetailFieldItem(label: 'Current Subscription', value: '${owner.subscriptionPlanName} (${owner.subscriptionStatus})'),
              DetailFieldItem(label: 'Last Active Session', value: DateFormatters.timeAgo(owner.lastActiveAt ?? DateTime.now())),
            ],
          ),
          if (owner.notes.isNotEmpty) ...[
            const SizedBox(height: 16),
            AdminSectionCard(
              title: 'Administrative Notes',
              child: Text(owner.notes, style: AdminTextStyles.body),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoomsTab(BuildContext context, List readingRooms) {
    if (readingRooms.isEmpty) {
      return const AdminEmptyState(title: 'No Reading Rooms', description: 'This owner has not created any rooms yet.');
    }

    return AdminDataTableContainer(
      columns: const [
        DataColumn(label: Text('ROOM NAME / CODE')),
        DataColumn(label: Text('TYPE')),
        DataColumn(label: Text('CAPACITY')),
        DataColumn(label: Text('COORDINATORS')),
        DataColumn(label: Text('EST. MONTHLY REV')),
        DataColumn(label: Text('STATUS')),
      ],
      rows: readingRooms.map<DataRow>((r) {
        return DataRow(
          cells: [
            DataCell(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(r.name, style: AdminTextStyles.bodyMedium),
                  Text(r.code, style: AdminTextStyles.caption),
                ],
              ),
            ),
            DataCell(Text(r.roomType, style: AdminTextStyles.bodySmall)),
            DataCell(Text('${r.occupiedSeats} / ${r.totalSeats} seats (${r.occupancyRate.toStringAsFixed(0)}%)', style: AdminTextStyles.bodySmall)),
            DataCell(Text(r.coordinatorNames.join(', '), style: AdminTextStyles.caption)),
            DataCell(Text(CurrencyFormatters.formatINR(r.monthlyRevenue), style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
            DataCell(AdminStatusBadge(status: r.statusDisplayName)),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSubscriptionsTab(BuildContext context, List subs) {
    if (subs.isEmpty) {
      return const AdminEmptyState(title: 'No Subscriptions', description: 'No subscription history on record.');
    }

    return AdminDataTableContainer(
      columns: const [
        DataColumn(label: Text('PLAN')),
        DataColumn(label: Text('PERIOD')),
        DataColumn(label: Text('PRICE')),
        DataColumn(label: Text('START DATE')),
        DataColumn(label: Text('EXPIRY DATE')),
        DataColumn(label: Text('STATUS')),
      ],
      rows: subs.map<DataRow>((s) {
        return DataRow(
          cells: [
            DataCell(Text(s.planName, style: AdminTextStyles.bodyMedium)),
            DataCell(Text(s.billingPeriod, style: AdminTextStyles.bodySmall)),
            DataCell(Text(CurrencyFormatters.formatINR(s.price), style: AdminTextStyles.bodySmall)),
            DataCell(Text(DateFormatters.formatDate(s.startDate), style: AdminTextStyles.caption)),
            DataCell(Text(DateFormatters.formatDate(s.expiryDate), style: AdminTextStyles.caption)),
            DataCell(AdminStatusBadge(status: s.statusDisplayName)),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildPaymentsTab(BuildContext context, List payments) {
    if (payments.isEmpty) {
      return const AdminEmptyState(title: 'No Payments', description: 'No payment transactions recorded for this owner.');
    }

    return AdminDataTableContainer(
      columns: const [
        DataColumn(label: Text('TXN ID')),
        DataColumn(label: Text('AMOUNT')),
        DataColumn(label: Text('METHOD')),
        DataColumn(label: Text('TIMESTAMP')),
        DataColumn(label: Text('STATUS')),
        DataColumn(label: Text('INVOICE')),
      ],
      rows: payments.map<DataRow>((p) {
        return DataRow(
          cells: [
            DataCell(Text(p.id, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
            DataCell(Text(CurrencyFormatters.formatINR(p.amount), style: AdminTextStyles.bodyMedium)),
            DataCell(Text(p.paymentMethod, style: AdminTextStyles.caption)),
            DataCell(Text(DateFormatters.formatDateTime(p.timestamp), style: AdminTextStyles.caption)),
            DataCell(AdminStatusBadge(status: p.statusDisplayName)),
            DataCell(
              p.invoiceId != null
                  ? TextButton(
                      onPressed: () => Navigator.pushNamed(context, AdminRouteNames.invoices),
                      child: Text(p.invoiceId!),
                    )
                  : const Text('—', style: AdminTextStyles.caption),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildTicketsTab(BuildContext context, List tickets) {
    if (tickets.isEmpty) {
      return const AdminEmptyState(title: 'No Support Tickets', description: 'This owner has not logged any support tickets.');
    }

    return AdminDataTableContainer(
      columns: const [
        DataColumn(label: Text('TICKET ID')),
        DataColumn(label: Text('SUBJECT')),
        DataColumn(label: Text('CATEGORY')),
        DataColumn(label: Text('PRIORITY')),
        DataColumn(label: Text('CREATED')),
        DataColumn(label: Text('STATUS')),
      ],
      rows: tickets.map<DataRow>((t) {
        return DataRow(
          cells: [
            DataCell(Text(t.id, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
            DataCell(Text(t.subject, style: AdminTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            DataCell(Text(t.category, style: AdminTextStyles.caption)),
            DataCell(AdminStatusBadge(status: t.priorityDisplayName)),
            DataCell(Text(DateFormatters.timeAgo(t.createdAt), style: AdminTextStyles.caption)),
            DataCell(AdminStatusBadge(status: t.statusDisplayName)),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildAuditTrailTab(List logs) {
    if (logs.isEmpty) {
      return const AdminEmptyState(title: 'No Audit Records', description: 'No recorded admin events for this account.');
    }

    return ListView.separated(
      itemCount: logs.length,
      separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
      itemBuilder: (context, index) {
        final l = logs[index];
        return ListTile(
          dense: true,
          leading: const Icon(Icons.shield_outlined, size: 18, color: AdminColors.primary),
          title: Text(l.actionDescription, style: AdminTextStyles.bodySmall),
          subtitle: Text('By ${l.adminName} • IP: ${l.ipAddress}', style: AdminTextStyles.caption),
          trailing: Text(DateFormatters.formatDateTime(l.timestamp), style: AdminTextStyles.caption),
        );
      },
    );
  }
}
