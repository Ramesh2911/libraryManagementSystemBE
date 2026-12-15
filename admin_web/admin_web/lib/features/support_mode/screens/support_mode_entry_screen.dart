import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../owners/providers/owners_provider.dart';
import '../providers/support_mode_provider.dart';

class SupportModeEntryScreen extends StatelessWidget {
  const SupportModeEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ownersProvider = Provider.of<OwnersProvider>(context);
    final supportMode = Provider.of<SupportModeProvider>(context);
    final owners = ownersProvider.filteredOwners;

    return AdminScaffold(
      currentRoute: AdminRouteNames.supportMode,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Support Mode (View as Owner)',
            subtitle: 'Securely inspect tenant dashboard, seat assignments and coordinator operations in read-only mode',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Support Mode'),
            ],
          ),

          // Security Alert Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              children: [
                const Icon(Icons.privacy_tip_outlined, color: Color(0xFFB45309), size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Read-Only Tenant Inspection Mode',
                        style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB45309), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Entering Support Mode loads a simulated read-only proxy of the owner\'s portal. '
                        'No tenant credentials or passwords are ever exposed. All actions are logged in the platform security audit stream.',
                        style: AdminTextStyles.bodySmall.copyWith(color: const Color(0xFF78350F)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Owner Selection Cards
          AdminSectionCard(
            title: 'Select a Library Owner to View As',
            subtitle: 'Click any registered owner below to initialize a support inspection session',
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: owners.length,
              separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
              itemBuilder: (context, index) {
                final o = owners[index];
                final isCurrent = supportMode.isSupportModeActive && supportMode.activeOwner?.id == o.id;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isCurrent ? AdminColors.primary : AdminColors.surfaceVariant,
                    child: Text(o.name[0], style: TextStyle(color: isCurrent ? Colors.white : AdminColors.textPrimary, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(o.businessName, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text('${o.name} • ${o.city} • ${o.readingRoomsCount} Reading Rooms • Plan: ${o.subscriptionPlanName}', style: AdminTextStyles.caption),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AdminStatusBadge(status: o.statusDisplayName),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          supportMode.enterSupportMode(o);
                          DemoNotificationService.showSuccess(
                            context,
                            'Entered Support Mode for "${o.name}". Persistent banner active.',
                          );
                          Navigator.pushNamed(context, AdminRouteNames.supportModeDashboard);
                        },
                        icon: const Icon(Icons.remove_red_eye, size: 14),
                        label: Text(isCurrent ? 'Resume View' : 'View As Owner'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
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
