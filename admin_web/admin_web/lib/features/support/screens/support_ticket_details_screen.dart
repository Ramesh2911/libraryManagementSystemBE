import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../../../shared/models/support_ticket_model.dart';
import '../../owners/providers/owners_provider.dart';
import '../../support_mode/providers/support_mode_provider.dart';
import '../providers/support_provider.dart';

class SupportTicketDetailsScreen extends StatefulWidget {
  const SupportTicketDetailsScreen({super.key});

  @override
  State<SupportTicketDetailsScreen> createState() => _SupportTicketDetailsScreenState();
}

class _SupportTicketDetailsScreenState extends State<SupportTicketDetailsScreen> {
  final _messageController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final support = Provider.of<SupportProvider>(context);
    final t = support.selectedTicket ?? support.filteredTickets.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.supportTicketDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: '${t.id}: ${t.subject}',
            subtitle: 'Category: ${t.category} • Submitted by ${t.ownerName} • Priority: ${t.priorityDisplayName}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Support Center', route: AdminRouteNames.support),
              BreadcrumbItem(label: t.id),
            ],
            actions: [
              // Enter Support Mode Action
              OutlinedButton.icon(
                onPressed: () {
                  final ownersProvider = Provider.of<OwnersProvider>(context, listen: false);
                  final match = ownersProvider.filteredOwners.where((o) => o.id == t.ownerId).toList();
                  if (match.isNotEmpty) {
                    final supportMode = Provider.of<SupportModeProvider>(context, listen: false);
                    supportMode.enterSupportMode(match.first);
                    DemoNotificationService.showInfo(context, 'Entered Support Mode for "${t.ownerName}".');
                    Navigator.pushNamed(context, AdminRouteNames.supportModeDashboard);
                  }
                },
                icon: const Icon(Icons.remove_red_eye, size: 16),
                label: const Text('Enter Support Mode'),
              ),

              // Escalate Ticket
              OutlinedButton.icon(
                onPressed: () => _showEscalationDialog(context, support, t),
                icon: const Icon(Icons.upgrade, size: 16, color: AdminColors.error),
                label: Text('Escalate (${t.escalationTier.split(' - ').first})'),
              ),

              // Status Change Dropdown
              PopupMenuButton<TicketStatus>(
                tooltip: 'Change Ticket Status',
                onSelected: (status) async {
                  final r = await support.updateTicketStatus(t.id, status);
                  if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: TicketStatus.inProgress, child: Text('Mark In Progress')),
                  const PopupMenuItem(value: TicketStatus.waitingForOwner, child: Text('Mark Waiting for Owner')),
                  const PopupMenuItem(value: TicketStatus.resolved, child: Text('Mark Resolved')),
                  const PopupMenuItem(value: TicketStatus.closed, child: Text('Mark Closed')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AdminColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Text(t.statusDisplayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Main Layout Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Details & Conversation
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    // Problem Statement Card
                    AdminSectionCard(
                      title: 'Issue Summary',
                      subtitle: 'Reported on ${DateFormatters.formatDateTime(t.createdAt)}',
                      trailing: Wrap(
                        spacing: 8,
                        children: [
                          AdminStatusBadge(status: t.category, customColor: AdminColors.primary),
                          AdminStatusBadge(status: t.priorityDisplayName),
                          AdminStatusBadge(status: t.statusDisplayName),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.description, style: AdminTextStyles.body),
                          if (t.attachments.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Text('Attachments:', style: AdminTextStyles.caption),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              children: t.attachments.map((a) {
                                return ActionChip(
                                  avatar: const Icon(Icons.attach_file, size: 14),
                                  label: Text(a, style: AdminTextStyles.caption),
                                  onPressed: () {
                                    DemoNotificationService.showInfo(context, 'Previewing simulated attachment: $a');
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Conversation Timeline
                    AdminSectionCard(
                      title: 'Communication Timeline',
                      subtitle: 'Public dialog visible to owner via the mobile/owner web portal',
                      child: Column(
                        children: [
                          if (t.messages.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text('No messages exchanged yet.', style: AdminTextStyles.caption),
                            )
                          else
                            ...t.messages.map((m) {
                              final isOwner = m.senderType == 'Owner';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isOwner ? AdminColors.surfaceVariant : AdminColors.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isOwner ? AdminColors.border : AdminColors.primary.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          m.senderName,
                                          style: AdminTextStyles.bodyMedium.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: isOwner ? AdminColors.textPrimary : AdminColors.primaryDark,
                                          ),
                                        ),
                                        Text(DateFormatters.formatDateTime(m.timestamp), style: AdminTextStyles.caption),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(m.message, style: AdminTextStyles.body),
                                  ],
                                ),
                              );
                            }),

                          const SizedBox(height: 16),
                          const Divider(color: AdminColors.border),
                          const SizedBox(height: 12),

                          // Message Composer
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  maxLines: 3,
                                  style: AdminTextStyles.bodySmall,
                                  decoration: const InputDecoration(
                                    hintText: 'Type response to owner...',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: () {
                                  if (_messageController.text.trim().isNotEmpty) {
                                    support.addMessageToTicket(t.id, _messageController.text.trim());
                                    _messageController.clear();
                                    DemoNotificationService.showSuccess(context, 'Response sent to owner.');
                                  }
                                },
                                icon: const Icon(Icons.send, size: 16),
                                label: const Text('Send'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 20),

              // Right Column: Contact Details & Internal Staff Notes
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    // Owner Contact Card
                    AdminSectionCard(
                      title: 'Owner & Tenant Scope',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: AdminColors.primaryLight,
                                child: Text(t.ownerName[0], style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.ownerName, style: AdminTextStyles.bodyMedium),
                                    Text(t.ownerId, style: AdminTextStyles.caption),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final uri = Uri.parse('tel:${t.ownerMobile.replaceAll(' ', '')}');
                                    try {
                                      await launchUrl(uri);
                                    } catch (_) {
                                      if (context.mounted) DemoNotificationService.showInfo(context, 'Simulated call to ${t.ownerMobile}');
                                    }
                                  },
                                  icon: const Icon(Icons.phone, size: 14, color: AdminColors.success),
                                  label: const Text('Call Owner', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final clean = t.ownerWhatsapp.replaceAll(RegExp(r'\D'), '');
                                    final uri = Uri.parse('https://wa.me/$clean');
                                    try {
                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                    } catch (_) {
                                      if (context.mounted) DemoNotificationService.showInfo(context, 'WhatsApp link opened for $clean');
                                    }
                                  },
                                  icon: const Icon(Icons.chat, size: 14, color: Color(0xFF25D366)),
                                  label: const Text('WhatsApp', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(color: AdminColors.border, height: 1),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Affected Branch:', style: AdminTextStyles.caption),
                              Text(t.readingRoomName ?? 'General Account', style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Assigned Handler:', style: AdminTextStyles.caption),
                              Text(t.assignedAdminName ?? 'Unassigned', style: AdminTextStyles.bodySmall),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Escalation Tier:', style: AdminTextStyles.caption),
                              Text(t.escalationTier, style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AdminColors.error)),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Internal Staff Notes (Confidential)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB), // Amber 50
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)), // Amber 200
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.lock, size: 16, color: Color(0xFFB45309)),
                              const SizedBox(width: 8),
                              Text(
                                'Internal Staff Notes (Private)',
                                style: AdminTextStyles.caption.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFB45309),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'These notes are strictly confidential to platform administrators and are NEVER shown to the library owner.',
                            style: TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                          ),
                          const SizedBox(height: 12),
                          if (t.internalNotes.isEmpty)
                            const Text('No internal notes recorded yet.', style: TextStyle(fontSize: 12, color: Color(0xFF78350F)))
                          else
                            ...t.internalNotes.map((note) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFFDE68A)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(note.authorAdminName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF78350F))),
                                        Text(DateFormatters.timeAgo(note.timestamp), style: const TextStyle(fontSize: 10, color: Color(0xFF92400E))),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(note.note, style: const TextStyle(fontSize: 12, color: Color(0xFF1F2937))),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _noteController,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: InputDecoration(
                                    hintText: 'Add private audit observation...',
                                    hintStyle: const TextStyle(fontSize: 11),
                                    fillColor: Colors.white,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () {
                                  if (_noteController.text.trim().isNotEmpty) {
                                    support.addInternalNote(t.id, _noteController.text.trim());
                                    _noteController.clear();
                                    DemoNotificationService.showSuccess(context, 'Internal note saved.');
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFB45309),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                child: const Text('Add Note', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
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

  void _showEscalationDialog(BuildContext context, SupportProvider support, SupportTicketModel t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Escalate Ticket Priority & Tier', style: AdminTextStyles.h3),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current Ticket: ${t.id} (${t.subject})', style: AdminTextStyles.bodySmall),
              const SizedBox(height: 14),
              const Text('Select Target Escalation Tier:', style: AdminTextStyles.caption),
              const SizedBox(height: 8),
              ListTile(
                title: const Text('Tier 2 - Senior Operations Lead'),
                subtitle: const Text('For financial discrepancies and tenant contract disputes'),
                onTap: () {
                  support.escalateTicket(t.id, 'Tier 2 - Senior Support');
                  Navigator.pop(ctx);
                  DemoNotificationService.showSuccess(context, 'Ticket escalated to Tier 2.');
                },
              ),
              ListTile(
                title: const Text('Tier 3 - Engineering & Infrastructure'),
                subtitle: const Text('For server downtime, hardware webhooks and database sync bugs'),
                onTap: () {
                  support.escalateTicket(t.id, 'Tier 3 - Engineering');
                  Navigator.pop(ctx);
                  DemoNotificationService.showSuccess(context, 'Ticket escalated to Tier 3.');
                },
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }
}
