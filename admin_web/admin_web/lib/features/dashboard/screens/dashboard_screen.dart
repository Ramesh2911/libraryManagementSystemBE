import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/responsive/admin_responsive.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_date_range_picker.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_stat_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/dashboard_metrics_model.dart';
import '../../../shared/models/support_ticket_model.dart';
import '../providers/admin_dashboard_provider.dart';
import '../widgets/revenue_trend_chart.dart';
import '../widgets/subscription_pie_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = Provider.of<AdminDashboardProvider>(context);
    final m = dashboard.metrics;
    final isMobile = AdminResponsive.isMobile(context);

    return AdminScaffold(
      currentRoute: AdminRouteNames.dashboard,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Dashboard',
            subtitle: 'Overview of your SmartLibrary platform.',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Overview'),
              BreadcrumbItem(label: 'Dashboard'),
            ],
            actions: [
              AdminDateRangePicker(
                selectedRange: dashboard.selectedDateRange,
                onRangeSelected: dashboard.setDateRange,
              ),
              OutlinedButton.icon(
                onPressed: () {
                  dashboard.refreshDashboard();
                  DemoNotificationService.showInfo(
                    context,
                    'Dashboard metrics refreshed (demo).',
                  );
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),

          // 6 Core KPI Cards
          _buildKpiGrid(context, m),

          const SizedBox(height: 24),

          // 2 Clean Chart Sections
          if (isMobile) ...[
            const AdminSectionCard(
              title: 'Monthly Subscription Revenue',
              subtitle: '6-month recurring billing trajectory',
              child: RevenueTrendChart(),
            ),
            const SizedBox(height: 16),
            AdminSectionCard(
              title: 'Subscription Status Distribution',
              subtitle: 'Active, trial, expiring, and suspended plans',
              child: SubscriptionPieChart(
                activeCount: m.activeSubscriptions,
                trialCount: m.trialSubscriptions,
                expiringCount: m.expiringSubscriptions,
                suspendedCount: m.suspendedSubscriptions,
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: AdminSectionCard(
                    title: 'Monthly Subscription Revenue',
                    subtitle: '6-month recurring billing trajectory',
                    trailing: Text(
                      'MRR: ${CurrencyFormatters.formatINR(m.mrr)}',
                      style: AdminTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary,
                      ),
                    ),
                    child: const RevenueTrendChart(),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: AdminSectionCard(
                    title: 'Subscription Status Distribution',
                    subtitle: 'Active, trial, expiring, and suspended plans',
                    child: SubscriptionPieChart(
                      activeCount: m.activeSubscriptions,
                      trialCount: m.trialSubscriptions,
                      expiringCount: m.expiringSubscriptions,
                      suspendedCount: m.suspendedSubscriptions,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Recent Activity: Registrations & Subscription Payments
          if (isMobile) ...[
            _buildRecentOwnersSection(context, dashboard),
            const SizedBox(height: 16),
            _buildRecentPaymentsSection(context, dashboard),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildRecentOwnersSection(context, dashboard)),
                const SizedBox(width: 20),
                Expanded(child: _buildRecentPaymentsSection(context, dashboard)),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Pending Tasks: Expiring Subscriptions & Unresolved Tickets
          if (isMobile) ...[
            _buildExpiringSubscriptionsSection(context, dashboard),
            const SizedBox(height: 16),
            _buildPendingTicketsSection(context, dashboard),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildExpiringSubscriptionsSection(context, dashboard),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildPendingTicketsSection(context, dashboard),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, DashboardMetricsModel m) {
    final cards = [
      AdminStatCard(
        title: 'TOTAL OWNERS',
        value: '${m.totalOwners}',
        subtitle: '${m.activeOwners} active · ${m.newOwnersThisMonth} new this mo',
        icon: Icons.corporate_fare_outlined,
        color: AdminColors.primary,
        trendText: '+18%',
        isPositiveTrend: true,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.owners),
      ),
      AdminStatCard(
        title: 'TOTAL READING ROOMS',
        value: '${m.totalReadingRooms}',
        subtitle: '${m.activeReadingRooms} active branches',
        icon: Icons.meeting_room_outlined,
        color: AdminColors.secondary,
        trendText: '+2 new',
        isPositiveTrend: true,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.readingRooms),
      ),
      AdminStatCard(
        title: 'TOTAL STUDENTS',
        value: '${m.totalUsers}',
        subtitle: '${m.occupiedSeats} / ${m.totalSeats} seats occupied',
        icon: Icons.people_outline,
        color: AdminColors.info,
        trendText: '+310',
        isPositiveTrend: true,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.users),
      ),
      AdminStatCard(
        title: 'ACTIVE SUBSCRIPTIONS',
        value: '${m.activeSubscriptions}',
        subtitle: '${m.trialSubscriptions} on trial · ${m.expiringSubscriptions} expiring',
        icon: Icons.card_membership_outlined,
        color: AdminColors.primaryDark,
        trendText: '88% conv',
        isPositiveTrend: true,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.subscriptions),
      ),
      AdminStatCard(
        title: 'MONTHLY SUBSCRIPTION REVENUE',
        value: CurrencyFormatters.formatINR(m.monthlyRevenue),
        subtitle: 'MRR: ${CurrencyFormatters.formatINR(m.mrr)}',
        icon: Icons.account_balance_wallet_outlined,
        color: AdminColors.success,
        trendText: '+12.5%',
        isPositiveTrend: true,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.payments),
      ),
      AdminStatCard(
        title: 'PENDING SUPPORT TICKETS',
        value: '${m.unresolvedTickets}',
        subtitle: '${m.newTickets} new · ${m.highPriorityTickets} high priority',
        icon: Icons.support_agent_outlined,
        color: AdminColors.warning,
        onTap: () => Navigator.pushNamed(context, AdminRouteNames.support),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final int cols = width >= 1000 ? 3 : (width >= 560 ? 2 : 1);
        const double spacing = 16;
        final double itemWidth = (width - spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildRecentOwnersSection(
    BuildContext context,
    AdminDashboardProvider d,
  ) {
    return AdminSectionCard(
      title: 'Recent Owner Registrations',
      subtitle: 'Latest reading room businesses onboarded',
      trailing: TextButton(
        onPressed: () => Navigator.pushNamed(context, AdminRouteNames.owners),
        child: const Text('View All'),
      ),
      padding: EdgeInsets.zero,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: d.recentOwners.length,
        separatorBuilder: (_, _) =>
            const Divider(color: AdminColors.border, height: 1),
        itemBuilder: (context, index) {
          final o = d.recentOwners[index];
          return Material(
            color: Colors.transparent,
            child: ListTile(
              dense: true,
              onTap: () => Navigator.pushNamed(context, AdminRouteNames.owners),
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: AdminColors.primaryLight,
                child: Text(
                  o.name[0],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AdminColors.primary,
                  ),
                ),
              ),
              title: Text(o.businessName, style: AdminTextStyles.bodyMedium),
              subtitle: Text(
                '${o.name} · ${o.city} · ${o.readingRoomsCount} rooms',
                style: AdminTextStyles.caption,
              ),
              trailing: AdminStatusBadge(status: o.statusDisplayName),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentPaymentsSection(
    BuildContext context,
    AdminDashboardProvider d,
  ) {
    return AdminSectionCard(
      title: 'Recent Subscription Payments',
      subtitle: 'Latest subscription billing activity',
      trailing: TextButton(
        onPressed: () => Navigator.pushNamed(context, AdminRouteNames.payments),
        child: const Text('View All'),
      ),
      padding: EdgeInsets.zero,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: d.recentPayments.length,
        separatorBuilder: (_, _) =>
            const Divider(color: AdminColors.border, height: 1),
        itemBuilder: (context, index) {
          final p = d.recentPayments[index];
          return Material(
            color: Colors.transparent,
            child: ListTile(
              dense: true,
              onTap: () => Navigator.pushNamed(context, AdminRouteNames.payments),
              leading: const Icon(
                Icons.payment,
                size: 20,
                color: AdminColors.textSecondary,
              ),
              title: Text(
                CurrencyFormatters.formatINR(p.amount),
                style: AdminTextStyles.bodyMedium,
              ),
              subtitle: Text(
                '${p.ownerName} · ${p.paymentMethod}',
                style: AdminTextStyles.caption,
              ),
              trailing: AdminStatusBadge(status: p.statusDisplayName),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpiringSubscriptionsSection(
    BuildContext context,
    AdminDashboardProvider d,
  ) {
    final expiring = d.expiringSubscriptions.take(4).toList();

    return AdminSectionCard(
      title: 'Upcoming Subscription Expirations',
      subtitle: 'Plans due for renewal soon',
      trailing: TextButton(
        onPressed: () =>
            Navigator.pushNamed(context, AdminRouteNames.subscriptions),
        child: const Text('View All'),
      ),
      padding: EdgeInsets.zero,
      child: expiring.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No upcoming expirations.',
                style: AdminTextStyles.bodySmall,
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: expiring.length,
              separatorBuilder: (_, _) =>
                  const Divider(color: AdminColors.border, height: 1),
              itemBuilder: (context, index) {
                final sub = expiring[index];
                return Material(
                  color: Colors.transparent,
                  child: ListTile(
                    dense: true,
                    onTap: () => Navigator.pushNamed(
                      context,
                      AdminRouteNames.subscriptions,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AdminColors.warningLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.schedule_outlined,
                        size: 16,
                        color: AdminColors.warningDark,
                      ),
                    ),
                    title: Text(
                      sub.ownerName,
                      style: AdminTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AdminColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${sub.planName} · Expires ${DateFormatters.formatDate(sub.expiryDate)}',
                      style: AdminTextStyles.caption,
                    ),
                    trailing: AdminStatusBadge(
                      status: sub.daysRemaining <= 0
                          ? 'Expired'
                          : '${sub.daysRemaining}d left',
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildPendingTicketsSection(
    BuildContext context,
    AdminDashboardProvider d,
  ) {
    return AdminSectionCard(
      title: 'Unresolved Support Tickets',
      subtitle: 'Open tickets requiring administrative attention',
      trailing: TextButton(
        onPressed: () => Navigator.pushNamed(context, AdminRouteNames.support),
        child: const Text('Support Center'),
      ),
      padding: EdgeInsets.zero,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: d.recentTickets.length,
        separatorBuilder: (_, _) =>
            const Divider(color: AdminColors.border, height: 1),
        itemBuilder: (context, index) {
          final t = d.recentTickets[index];
          return Material(
            color: Colors.transparent,
            child: ListTile(
              dense: true,
              onTap: () =>
                  Navigator.pushNamed(context, AdminRouteNames.support),
              leading: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: t.priority == TicketPriority.critical
                      ? AdminColors.errorLight
                      : AdminColors.warningLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.report_problem_outlined,
                  size: 16,
                  color: t.priority == TicketPriority.critical
                      ? AdminColors.errorDark
                      : AdminColors.warningDark,
                ),
              ),
              title: Text(
                t.subject,
                style: AdminTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AdminColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${t.ownerName} · ${t.category} · ${DateFormatters.timeAgo(t.createdAt)}',
                style: AdminTextStyles.caption,
              ),
              trailing: AdminStatusBadge(status: t.statusDisplayName),
            ),
          );
        },
      ),
    );
  }
}
