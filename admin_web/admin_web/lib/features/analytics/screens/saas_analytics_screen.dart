import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../core/constants/demo_data_constants.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/responsive/admin_responsive.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_export_button.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_stat_card.dart';
import '../../dashboard/widgets/city_distribution_chart.dart';
import '../../dashboard/widgets/revenue_trend_chart.dart';
import '../../dashboard/widgets/subscription_pie_chart.dart';
import '../providers/analytics_provider.dart';

class SaaSAnalyticsScreen extends StatelessWidget {
  const SaaSAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsProvider>(context);
    final m = analytics.metrics;
    final isMobile = AdminResponsive.isMobile(context);

    return AdminScaffold(
      currentRoute: AdminRouteNames.analytics,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Analytics',
            subtitle: 'SaaS growth, revenue performance, and subscription distribution.',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Insights'),
              BreadcrumbItem(label: 'Analytics'),
            ],
            actions: [
              AdminExportButton(
                label: 'Export Report',
                onExport: () {
                  DemoNotificationService.showSuccess(
                    context,
                    'Analytics summary prepared for download (demo).',
                  );
                },
              ),
            ],
          ),

          AdminFilterBar(
            searchField: const SizedBox(
              height: 40,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Analytics Filters',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textSecondary,
                  ),
                ),
              ),
            ),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Reporting Period',
                value: analytics.selectedPeriod,
                items: const [
                  DropdownMenuItem(
                    value: 'Last 30 Days',
                    child: Text('Last 30 Days'),
                  ),
                  DropdownMenuItem(
                    value: 'Current Quarter (Q3)',
                    child: Text('Current Quarter (Q3)'),
                  ),
                  DropdownMenuItem(
                    value: 'FY 2025-26',
                    child: Text('FY 2025-26 (Full Year)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) analytics.setPeriod(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'City Scope',
                value: analytics.selectedCity,
                items: DemoDataConstants.indianCities
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) analytics.setCity(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // SaaS Growth Metrics (4 cards in responsive Wrap)
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final int cols = width >= 1000 ? 4 : (width >= 560 ? 2 : 1);
              const double spacing = 14;
              final double itemWidth = (width - spacing * (cols - 1)) / cols;

              final growthCards = [
                AdminStatCard(
                  title: 'OWNER GROWTH',
                  value: '+${m.newOwnersThisMonth}',
                  subtitle: '${m.totalOwners} total owners (${m.activeOwners} active)',
                  icon: Icons.corporate_fare_outlined,
                  color: AdminColors.primary,
                  trendText: '+18.4%',
                  isPositiveTrend: true,
                ),
                AdminStatCard(
                  title: 'READING ROOM GROWTH',
                  value: '${m.totalReadingRooms}',
                  subtitle: '${m.activeReadingRooms} active branches',
                  icon: Icons.meeting_room_outlined,
                  color: AdminColors.secondary,
                  trendText: '+12.0%',
                  isPositiveTrend: true,
                ),
                AdminStatCard(
                  title: 'STUDENT GROWTH',
                  value: '${m.totalUsers}',
                  subtitle: '${m.seatOccupancyRate.toStringAsFixed(1)}% avg seat occupancy',
                  icon: Icons.people_outline,
                  color: AdminColors.info,
                  trendText: '+9.6%',
                  isPositiveTrend: true,
                ),
                AdminStatCard(
                  title: 'SUBSCRIPTION GROWTH',
                  value: '${m.activeSubscriptions}',
                  subtitle: 'Churn: ${m.churnRate}% · ARR ${CurrencyFormatters.formatINR(m.arr)}',
                  icon: Icons.card_membership_outlined,
                  color: AdminColors.success,
                  trendText: '+14.2%',
                  isPositiveTrend: true,
                ),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: growthCards
                    .map((c) => SizedBox(width: itemWidth, child: c))
                    .toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          // Monthly Revenue & Subscription Distribution
          if (isMobile) ...[
            const AdminSectionCard(
              title: 'Monthly Revenue',
              subtitle: 'Historical growth across billing cycles',
              child: RevenueTrendChart(),
            ),
            const SizedBox(height: 16),
            AdminSectionCard(
              title: 'Subscription Distribution',
              subtitle: 'Active vs trial vs expiring licenses',
              child: SubscriptionPieChart(
                activeCount: m.activeSubscriptions,
                trialCount: m.trialSubscriptions,
                expiringCount: m.expiringSubscriptions,
                suspendedCount: m.suspendedSubscriptions,
              ),
            ),
            const SizedBox(height: 16),
            const AdminSectionCard(
              title: 'City-wise Branch Distribution',
              subtitle: 'Reading rooms clustered by education hub',
              child: CityDistributionChart(),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  flex: 3,
                  child: AdminSectionCard(
                    title: 'Monthly Revenue',
                    subtitle: 'Historical growth across billing cycles',
                    child: RevenueTrendChart(),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: AdminSectionCard(
                    title: 'Subscription Distribution',
                    subtitle: 'Active vs trial vs expiring licenses',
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
            const SizedBox(height: 24),
            const AdminSectionCard(
              title: 'City-wise Branch Distribution',
              subtitle: 'Reading rooms clustered by education hub',
              child: CityDistributionChart(),
            ),
          ],
        ],
      ),
    );
  }
}
