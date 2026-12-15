import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/validation_helpers.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../shared/models/notification_model.dart';
import '../providers/notifications_provider.dart';

class CreateAnnouncementScreen extends StatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  State<CreateAnnouncementScreen> createState() => _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  NotificationType _type = NotificationType.generalAnnouncement;
  String _targetAudience = 'All Owners (All Regions)';
  String _priority = 'Normal';
  bool _channelPush = true;
  bool _channelEmail = true;
  bool _channelWhatsApp = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _handleDispatch() async {
    if (_formKey.currentState?.validate() ?? false) {
      final channels = [
        if (_channelPush) 'In-App Push',
        if (_channelEmail) 'Email',
        if (_channelWhatsApp) 'WhatsApp',
      ];

      if (channels.isEmpty) {
        DemoNotificationService.showError(context, 'Please select at least one delivery channel.');
        return;
      }

      final res = await AdminConfirmationDialog.show(
        context,
        title: 'Dispatch Announcement Broadcast',
        message: 'Send broadcast "${_titleCtrl.text}" to $_targetAudience via ${channels.join(", ")}? (Demo simulation)',
        confirmLabel: 'Dispatch Announcement',
        confirmColor: AdminColors.primary,
      );

      if (res != null && res['confirmed'] == true) {
        final notifications = Provider.of<NotificationsProvider>(context, listen: false);
        final item = AnnouncementModel(
          id: 'ANN-${DateTime.now().millisecondsSinceEpoch}',
          title: _titleCtrl.text.trim(),
          message: _messageCtrl.text.trim(),
          type: _type,
          targetAudience: _targetAudience,
          recipientCount: _targetAudience.contains('All') ? 148 : 54,
          priority: _priority,
          channels: channels,
          createdAt: DateTime.now(),
        );

        final r = await notifications.dispatchAnnouncement(item);
        if (mounted) {
          DemoNotificationService.showSuccess(context, r.message);
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      currentRoute: AdminRouteNames.createAnnouncement,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminPageHeader(
              title: 'Compose Broadcast Announcement',
              subtitle: 'Send synchronized push messages, emails, and WhatsApp updates to library operators',
              breadcrumbs: const [
                BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
                BreadcrumbItem(label: 'Notifications', route: AdminRouteNames.notifications),
                BreadcrumbItem(label: 'Compose'),
              ],
              actions: [
                OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton.icon(
                  onPressed: _handleDispatch,
                  icon: const Icon(Icons.send, size: 16),
                  label: const Text('Review & Dispatch Broadcast'),
                ),
              ],
            ),

            AdminSectionCard(
              title: 'Target Audience & Classification',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _targetAudience,
                          items: const [
                            DropdownMenuItem(value: 'All Owners (All Regions)', child: Text('All Owners (All Regions)')),
                            DropdownMenuItem(value: 'Growth Pro & Enterprise Owners', child: Text('Growth Pro & Enterprise Tiers')),
                            DropdownMenuItem(value: 'Starter Free Trial Users', child: Text('Starter Free Trial Users')),
                            DropdownMenuItem(value: 'Kota & Pune Region Hubs', child: Text('Kota & Pune Region Hubs')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _targetAudience = v);
                          },
                          decoration: const InputDecoration(labelText: 'Target Recipient Group'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<NotificationType>(
                          value: _type,
                          items: NotificationType.values.map((t) {
                            return DropdownMenuItem(value: t, child: Text(_typeLabel(t)));
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _type = v);
                          },
                          decoration: const InputDecoration(labelText: 'Notification Category'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _priority,
                          items: const [
                            DropdownMenuItem(value: 'Normal', child: Text('Normal Priority')),
                            DropdownMenuItem(value: 'High', child: Text('High Priority')),
                            DropdownMenuItem(value: 'Critical', child: Text('Critical (Urgent Alert)')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _priority = v);
                          },
                          decoration: const InputDecoration(labelText: 'Priority Level'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            AdminSectionCard(
              title: 'Message Content',
              child: Column(
                children: [
                  TextFormField(
                    controller: _titleCtrl,
                    validator: (v) => ValidationHelpers.validateRequired(v, 'Title'),
                    style: AdminTextStyles.bodyMedium,
                    decoration: const InputDecoration(labelText: 'Announcement Subject / Title'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _messageCtrl,
                    validator: (v) => ValidationHelpers.validateRequired(v, 'Message Body'),
                    maxLines: 5,
                    style: AdminTextStyles.body,
                    decoration: const InputDecoration(labelText: 'Message Body (Plaintext or Markdown)'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            AdminSectionCard(
              title: 'Delivery Channels',
              subtitle: 'Select delivery channels for this broadcast',
              child: Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('In-App Push Notification', style: AdminTextStyles.bodyMedium),
                      subtitle: const Text('Delivers to Owner and Coordinator mobile apps', style: AdminTextStyles.caption),
                      value: _channelPush,
                      onChanged: (v) => setState(() => _channelPush = v ?? false),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Email Dispatch', style: AdminTextStyles.bodyMedium),
                      subtitle: const Text('Sent to primary registered owner email address', style: AdminTextStyles.caption),
                      value: _channelEmail,
                      onChanged: (v) => setState(() => _channelEmail = v ?? false),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('WhatsApp Direct Alert', style: AdminTextStyles.bodyMedium),
                      subtitle: const Text('Dispatches HSM template to verified mobile', style: AdminTextStyles.caption),
                      value: _channelWhatsApp,
                      onChanged: (v) => setState(() => _channelWhatsApp = v ?? false),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _typeLabel(NotificationType t) {
    switch (t) {
      case NotificationType.subscriptionExpiry:
        return 'Subscription Expiry';
      case NotificationType.paymentFailure:
        return 'Payment Failure';
      case NotificationType.maintenance:
        return 'Maintenance Alert';
      case NotificationType.newFeature:
        return 'New Feature Release';
      case NotificationType.systemAlert:
        return 'System Alert';
      case NotificationType.generalAnnouncement:
        return 'General Announcement';
    }
  }
}

class AnnouncementDetailsScreen extends StatelessWidget {
  const AnnouncementDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = Provider.of<NotificationsProvider>(context);
    final a = notifications.selectedAnnouncement ?? notifications.filteredAnnouncements.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.announcementDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: a.title,
            subtitle: 'Category: ${a.typeDisplayName} • Priority: ${a.priority}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Notifications', route: AdminRouteNames.notifications),
              BreadcrumbItem(label: a.id),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Target Recipients', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${a.recipientCount}', style: AdminTextStyles.h2),
                      Text(a.targetAudience, style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Delivered (Simulated)', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${a.simulatedDeliveredCount}', style: AdminTextStyles.h2.copyWith(color: AdminColors.success)),
                      const Text('Acknowledged in device tray', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AdminSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Delivery Failures', style: AdminTextStyles.caption),
                      const SizedBox(height: 4),
                      Text('${a.simulatedFailedCount}', style: AdminTextStyles.h2.copyWith(color: AdminColors.error)),
                      const Text('Bounced or offline handsets', style: AdminTextStyles.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AdminSectionCard(
            title: 'Message Copy & Channels',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.message, style: AdminTextStyles.body),
                const SizedBox(height: 16),
                const Divider(color: AdminColors.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Configured Channels:', style: AdminTextStyles.caption),
                    const SizedBox(width: 10),
                    Wrap(
                      spacing: 8,
                      children: a.channels.map((c) => Chip(label: Text(c, style: AdminTextStyles.caption))).toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
