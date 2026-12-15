import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/responsive/admin_responsive.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../providers/app_settings_provider.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  late bool _maintenanceMode;
  late TextEditingController _maintenanceNoticeCtrl;
  late bool _allowRegistrations;
  late bool _allowTrial;
  late TextEditingController _trialDaysCtrl;
  late bool _razorpayActive;
  late bool _upiActive;
  late TextEditingController _studentVersionCtrl;
  late bool _forceStudentUpdate;
  late TextEditingController _ownerVersionCtrl;
  late bool _forceOwnerUpdate;
  late TextEditingController _brandCtrl;
  late TextEditingController _supportEmailCtrl;
  late TextEditingController _supportPhoneCtrl;

  @override
  void initState() {
    super.initState();
    final p = Provider.of<AppSettingsProvider>(context, listen: false);
    final s = p.settings;
    _maintenanceMode = s.isMaintenanceMode;
    _maintenanceNoticeCtrl = TextEditingController(text: s.maintenanceNotice);
    _allowRegistrations = s.allowNewRegistrations;
    _allowTrial = s.allowFreeTrial;
    _trialDaysCtrl = TextEditingController(text: '${s.defaultTrialDays}');
    _razorpayActive = s.razorpayGatewayActive;
    _upiActive = s.upiPaymentActive;
    _studentVersionCtrl = TextEditingController(text: s.minStudentAppVersion);
    _forceStudentUpdate = s.forceStudentAppUpdate;
    _ownerVersionCtrl = TextEditingController(text: s.minOwnerAppVersion);
    _forceOwnerUpdate = s.forceOwnerAppUpdate;
    _brandCtrl = TextEditingController(text: s.platformBrandName);
    _supportEmailCtrl = TextEditingController(text: s.supportEmail);
    _supportPhoneCtrl = TextEditingController(text: s.supportPhone);
  }

  @override
  void dispose() {
    _maintenanceNoticeCtrl.dispose();
    _trialDaysCtrl.dispose();
    _studentVersionCtrl.dispose();
    _ownerVersionCtrl.dispose();
    _brandCtrl.dispose();
    _supportEmailCtrl.dispose();
    _supportPhoneCtrl.dispose();
    super.dispose();
  }

  void _saveAllSettings(AppSettingsProvider provider) async {
    final res = await AdminConfirmationDialog.show(
      context,
      title: 'Save Global Platform Settings',
      message: 'Apply changes to registration, maintenance switches, and versioning?',
      confirmLabel: 'Apply Settings',
    );

    if (res != null && res['confirmed'] == true) {
      final updated = provider.settings.copyWith(
        isMaintenanceMode: _maintenanceMode,
        maintenanceNotice: _maintenanceNoticeCtrl.text.trim(),
        allowNewRegistrations: _allowRegistrations,
        allowFreeTrial: _allowTrial,
        defaultTrialDays: int.tryParse(_trialDaysCtrl.text) ?? 14,
        razorpayGatewayActive: _razorpayActive,
        upiPaymentActive: _upiActive,
        minStudentAppVersion: _studentVersionCtrl.text.trim(),
        forceStudentAppUpdate: _forceStudentUpdate,
        minOwnerAppVersion: _ownerVersionCtrl.text.trim(),
        forceOwnerAppUpdate: _forceOwnerUpdate,
        platformBrandName: _brandCtrl.text.trim(),
        supportEmail: _supportEmailCtrl.text.trim(),
        supportPhone: _supportPhoneCtrl.text.trim(),
      );

      final r = await provider.updateSettings(updated);
      if (mounted) DemoNotificationService.showSuccess(context, r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppSettingsProvider>(context);
    final flags = provider.featureFlags;

    return AdminScaffold(
      currentRoute: AdminRouteNames.appSettings,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Global Application Settings & Controls',
            subtitle: 'Emergency maintenance switches, mobile app version gates, payment gateways, and feature toggles',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'App Settings'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () => _saveAllSettings(provider),
                icon: const Icon(Icons.save_outlined, size: 16),
                label: const Text('Save Global Settings'),
              ),
            ],
          ),

          // Maintenance Mode Switch
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _maintenanceMode ? AdminColors.errorLight : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _maintenanceMode ? AdminColors.error : AdminColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.construction,
                            color: _maintenanceMode ? AdminColors.errorDark : AdminColors.textPrimary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Platform Maintenance Mode', style: AdminTextStyles.h3),
                                Text(
                                  _maintenanceMode
                                      ? 'ACTIVE: Tenant portals and mobile apps are currently displaying maintenance notices.'
                                      : 'OFF: All services running normally.',
                                  style: AdminTextStyles.caption.copyWith(
                                    color: _maintenanceMode ? AdminColors.errorDark : AdminColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _maintenanceMode,
                      activeColor: AdminColors.error,
                      onChanged: (val) async {
                        if (val) {
                          final res = await AdminConfirmationDialog.show(
                            context,
                            title: 'ACTIVATE MAINTENANCE MODE',
                            message: 'This will temporarily block student bookings and coordinator logins platform-wide. Type confirmation to continue.',
                            confirmLabel: 'Turn ON Maintenance',
                            isDestructive: true,
                            requireTypedText: 'MAINTENANCE ON',
                            askReason: true,
                          );
                          if (res != null && res['confirmed'] == true) {
                            setState(() => _maintenanceMode = true);
                          }
                        } else {
                          setState(() => _maintenanceMode = false);
                        }
                      },
                    ),
                  ],
                ),
                if (_maintenanceMode) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _maintenanceNoticeCtrl,
                    style: AdminTextStyles.bodySmall,
                    decoration: const InputDecoration(labelText: 'Custom User Notice Message'),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Feature Flags
          AdminSectionCard(
            title: 'Platform Feature Flags',
            subtitle: 'Selectively toggle upcoming or experimental SaaS capabilities',
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: flags.length,
              separatorBuilder: (_, __) => const Divider(color: AdminColors.border, height: 1),
              itemBuilder: (context, index) {
                final f = flags[index];
                return SwitchListTile(
                  title: Text(f.title, style: AdminTextStyles.bodyMedium),
                  subtitle: Text('${f.description} • Category: ${f.category}', style: AdminTextStyles.caption),
                  value: f.isEnabled,
                  onChanged: (val) {
                    provider.toggleFeatureFlag(f.key, val);
                    DemoNotificationService.showSuccess(context, 'Feature "${f.title}" is now ${val ? "Enabled" : "Disabled"}.');
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // Onboarding & Payment Gateways
          if (AdminResponsive.isMobile(context)) ...[
            AdminSectionCard(
              title: 'Tenant Registration & Trials',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow New Library Registrations', style: AdminTextStyles.bodyMedium),
                    subtitle: const Text('Self-serve signups on owner website', style: AdminTextStyles.caption),
                    value: _allowRegistrations,
                    onChanged: (v) => setState(() => _allowRegistrations = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Offer 14-Day Free Trial', style: AdminTextStyles.bodyMedium),
                    subtitle: const Text('New owners start on Starter Trial plan', style: AdminTextStyles.caption),
                    value: _allowTrial,
                    onChanged: (v) => setState(() => _allowTrial = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _trialDaysCtrl,
                    style: AdminTextStyles.bodySmall,
                    decoration: const InputDecoration(labelText: 'Trial Duration (Days)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminSectionCard(
              title: 'Payment Gateway Integration',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Razorpay Commercial Gateway', style: AdminTextStyles.bodyMedium),
                    subtitle: const Text('Processes subscriptions via cards and net banking', style: AdminTextStyles.caption),
                    value: _razorpayActive,
                    onChanged: (v) => setState(() => _razorpayActive = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Direct UPI Collect & QR Mandates', style: AdminTextStyles.bodyMedium),
                    subtitle: const Text('Google Pay, PhonePe, Paytm intent', style: AdminTextStyles.caption),
                    value: _upiActive,
                    onChanged: (v) => setState(() => _upiActive = v),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AdminSectionCard(
                    title: 'Tenant Registration & Trials',
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Allow New Library Registrations', style: AdminTextStyles.bodyMedium),
                          subtitle: const Text('Self-serve signups on owner website', style: AdminTextStyles.caption),
                          value: _allowRegistrations,
                          onChanged: (v) => setState(() => _allowRegistrations = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Offer 14-Day Free Trial', style: AdminTextStyles.bodyMedium),
                          subtitle: const Text('New owners start on Starter Trial plan', style: AdminTextStyles.caption),
                          value: _allowTrial,
                          onChanged: (v) => setState(() => _allowTrial = v),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _trialDaysCtrl,
                          style: AdminTextStyles.bodySmall,
                          decoration: const InputDecoration(labelText: 'Trial Duration (Days)'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: AdminSectionCard(
                    title: 'Payment Gateway Integration',
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Razorpay Commercial Gateway', style: AdminTextStyles.bodyMedium),
                          subtitle: const Text('Processes subscriptions via cards and net banking', style: AdminTextStyles.caption),
                          value: _razorpayActive,
                          onChanged: (v) => setState(() => _razorpayActive = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Direct UPI Collect & QR Mandates', style: AdminTextStyles.bodyMedium),
                          subtitle: const Text('Google Pay, PhonePe, Paytm intent', style: AdminTextStyles.caption),
                          value: _upiActive,
                          onChanged: (v) => setState(() => _upiActive = v),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Mobile App Version Gates
          AdminSectionCard(
            title: 'Mobile App Version Enforcement',
            subtitle: 'Enforce minimum client versions to prevent deprecated API crashes',
            child: AdminResponsive.isMobile(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Student Mobile App (Flutter)', style: AdminTextStyles.bodyMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _studentVersionCtrl,
                        style: AdminTextStyles.bodySmall,
                        decoration: const InputDecoration(labelText: 'Minimum Required Version (e.g. 1.8.0)'),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Force App Update Popup', style: AdminTextStyles.caption),
                        value: _forceStudentUpdate,
                        onChanged: (v) => setState(() => _forceStudentUpdate = v ?? false),
                      ),
                      const SizedBox(height: 16),
                      const Text('Owner & Coordinator Mobile App', style: AdminTextStyles.bodyMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _ownerVersionCtrl,
                        style: AdminTextStyles.bodySmall,
                        decoration: const InputDecoration(labelText: 'Minimum Required Version (e.g. 1.9.2)'),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Force App Update Popup', style: AdminTextStyles.caption),
                        value: _forceOwnerUpdate,
                        onChanged: (v) => setState(() => _forceOwnerUpdate = v ?? false),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Student Mobile App (Flutter)', style: AdminTextStyles.bodyMedium),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _studentVersionCtrl,
                              style: AdminTextStyles.bodySmall,
                              decoration: const InputDecoration(labelText: 'Minimum Required Version (e.g. 1.8.0)'),
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Force App Update Popup', style: AdminTextStyles.caption),
                              value: _forceStudentUpdate,
                              onChanged: (v) => setState(() => _forceStudentUpdate = v ?? false),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Owner & Coordinator Mobile App', style: AdminTextStyles.bodyMedium),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _ownerVersionCtrl,
                              style: AdminTextStyles.bodySmall,
                              decoration: const InputDecoration(labelText: 'Minimum Required Version (e.g. 1.9.2)'),
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Force App Update Popup', style: AdminTextStyles.caption),
                              value: _forceOwnerUpdate,
                              onChanged: (v) => setState(() => _forceOwnerUpdate = v ?? false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),

          const SizedBox(height: 24),

          // System Tools & Utilities (consolidated from top-level sidebar)
          AdminSectionCard(
            title: 'System Tools & Utilities',
            subtitle: 'Secondary administrative tools for exports, backups, recovery, and support inspection',
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_download_outlined, color: AdminColors.primary),
                  title: const Text('Data Exports', style: AdminTextStyles.bodyMedium),
                  subtitle: const Text('Generate and download CSV/Excel platform reports', style: AdminTextStyles.caption),
                  trailing: const Icon(Icons.chevron_right, color: AdminColors.textMuted),
                  onTap: () => Navigator.pushNamed(context, AdminRouteNames.dataExports),
                ),
                const Divider(color: AdminColors.border, height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_from_trash_outlined, color: AdminColors.warningDark),
                  title: const Text('Recovery Center', style: AdminTextStyles.bodyMedium),
                  subtitle: const Text('Inspect and restore recently deleted records', style: AdminTextStyles.caption),
                  trailing: const Icon(Icons.chevron_right, color: AdminColors.textMuted),
                  onTap: () => Navigator.pushNamed(context, AdminRouteNames.deletedData),
                ),
                const Divider(color: AdminColors.border, height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined, color: AdminColors.successDark),
                  title: const Text('Backup & System Health', style: AdminTextStyles.bodyMedium),
                  subtitle: const Text('View snapshot history and platform uptime status', style: AdminTextStyles.caption),
                  trailing: const Icon(Icons.chevron_right, color: AdminColors.textMuted),
                  onTap: () => Navigator.pushNamed(context, AdminRouteNames.backupSystem),
                ),
                const Divider(color: AdminColors.border, height: 1),
                ListTile(
                  leading: const Icon(Icons.remove_red_eye_outlined, color: AdminColors.secondary),
                  title: const Text('Support Mode', style: AdminTextStyles.bodyMedium),
                  subtitle: const Text('Preview an owner workspace in read-only support view', style: AdminTextStyles.caption),
                  trailing: const Icon(Icons.chevron_right, color: AdminColors.textMuted),
                  onTap: () => Navigator.pushNamed(context, AdminRouteNames.supportMode),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
