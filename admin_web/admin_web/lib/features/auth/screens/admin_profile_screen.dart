import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/admin_auth_provider.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AdminAuthProvider>(context);
    final admin = auth.currentAdmin;

    if (admin == null) {
      return const AdminScaffold(
        currentRoute: AdminRouteNames.profile,
        body: Center(child: Text('No active admin session found.')),
      );
    }

    return AdminScaffold(
      currentRoute: AdminRouteNames.profile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Admin Profile & Security',
            subtitle: 'Manage your platform administrator credentials and security preferences',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Admin Profile'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  DemoNotificationService.showInfo(context, 'Two-factor authentication is enforced via simulated TOTP.');
                },
                icon: const Icon(Icons.security, size: 16),
                label: const Text('2FA Settings'),
              ),
              ElevatedButton.icon(
                onPressed: () => _showEditProfileDialog(context, auth),
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('Edit Profile'),
              ),
            ],
          ),

          // Overview Card
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar & Role Info
              Expanded(
                flex: 1,
                child: AdminSectionCard(
                  title: 'Account Summary',
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AdminColors.primaryLight,
                        child: Text(
                          admin.fullName.split(' ').map((n) => n[0]).take(2).join(),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AdminColors.primary),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(admin.fullName, style: AdminTextStyles.h2),
                      const SizedBox(height: 4),
                      Text(admin.email, style: AdminTextStyles.bodySmall),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          AdminStatusBadge(status: admin.roleDisplayName, customColor: AdminColors.primary),
                          AdminStatusBadge(status: 'Active'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AdminColors.border),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Admin ID', style: AdminTextStyles.caption),
                          Text(admin.id, style: AdminTextStyles.bodyMedium),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Last Sign In', style: AdminTextStyles.caption),
                          Text(DateFormatters.timeAgo(admin.lastLoginAt ?? DateTime.now()), style: AdminTextStyles.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 20),

              // Detailed Attributes
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    AdminDetailPanel(
                      title: 'Contact & Account Details',
                      items: [
                        DetailFieldItem(label: 'Full Name', value: admin.fullName),
                        DetailFieldItem(label: 'Email Address', value: admin.email),
                        DetailFieldItem(label: 'Registered Phone', value: admin.phone),
                        DetailFieldItem(
                          label: 'Account Status',
                          value: 'Active',
                          customValue: const AdminStatusBadge(status: 'Active'),
                        ),
                        DetailFieldItem(label: 'Member Since', value: DateFormatters.formatDate(admin.createdAt)),
                        DetailFieldItem(label: 'Access Level', value: 'Root Super Admin (Unrestricted)'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    AdminSectionCard(
                      title: 'Security Privileges',
                      subtitle: 'Active system capabilities granted to this administrative account',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _PrivilegeChip('Full Platform Access (*)'),
                          _PrivilegeChip('Tenant Isolation Override'),
                          _PrivilegeChip('Financial Refund Authorization'),
                          _PrivilegeChip('Support Mode View as Owner'),
                          _PrivilegeChip('Emergency Maintenance Control'),
                          _PrivilegeChip('Database Backup & Restore'),
                          _PrivilegeChip('Audit Trail Inspection'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, AdminAuthProvider auth) {
    final admin = auth.currentAdmin!;
    final nameCtrl = TextEditingController(text: admin.fullName);
    final phoneCtrl = TextEditingController(text: admin.phone);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Admin Profile', style: AdminTextStyles.h3),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Full Name', style: AdminTextStyles.bodySmall),
              const SizedBox(height: 6),
              TextField(controller: nameCtrl, style: AdminTextStyles.bodySmall),
              const SizedBox(height: 16),
              const Text('Phone Number', style: AdminTextStyles.bodySmall),
              const SizedBox(height: 6),
              TextField(controller: phoneCtrl, style: AdminTextStyles.bodySmall),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              auth.updateProfile(fullName: nameCtrl.text.trim(), phone: phoneCtrl.text.trim());
              Navigator.pop(ctx);
              DemoNotificationService.showSuccess(context, 'Profile information updated successfully.');
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}

class _PrivilegeChip extends StatelessWidget {
  final String label;
  const _PrivilegeChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AdminColors.primaryLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AdminColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check, size: 14, color: AdminColors.primary),
          const SizedBox(width: 6),
          Text(label, style: AdminTextStyles.caption.copyWith(color: AdminColors.primaryDark, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
