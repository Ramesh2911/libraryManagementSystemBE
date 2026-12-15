import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminConfirmationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final Color confirmColor;
  final bool isDestructive;
  final String? requireTypedText;
  final bool askReason;
  final String reasonHint;

  const AdminConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Confirm Action',
    this.confirmColor = AdminColors.primary,
    this.isDestructive = false,
    this.requireTypedText,
    this.askReason = false,
    this.reasonHint = 'Provide an administrative reason for audit records...',
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm Action',
    Color confirmColor = AdminColors.primary,
    bool isDestructive = false,
    String? requireTypedText,
    bool askReason = false,
    String reasonHint = 'Provide an administrative reason for audit records...',
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AdminConfirmationDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        confirmColor: isDestructive ? AdminColors.error : confirmColor,
        isDestructive: isDestructive,
        requireTypedText: requireTypedText,
        askReason: askReason,
        reasonHint: reasonHint,
      ),
    );
  }

  @override
  State<AdminConfirmationDialog> createState() => _AdminConfirmationDialogState();
}

class _AdminConfirmationDialogState extends State<AdminConfirmationDialog> {
  final _typedController = TextEditingController();
  final _reasonController = TextEditingController();
  bool _canSubmit = true;

  @override
  void initState() {
    super.initState();
    if (widget.requireTypedText != null && widget.requireTypedText!.isNotEmpty) {
      _canSubmit = false;
      _typedController.addListener(() {
        setState(() {
          _canSubmit = _typedController.text.trim() == widget.requireTypedText;
        });
      });
    }
  }

  @override
  void dispose() {
    _typedController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (widget.isDestructive ? AdminColors.error : widget.confirmColor).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              widget.isDestructive ? Icons.warning_rounded : Icons.info_outline,
              color: widget.isDestructive ? AdminColors.error : widget.confirmColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(widget.title, style: AdminTextStyles.h3),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message, style: AdminTextStyles.body),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AdminColors.warningLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AdminColors.warning.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: AdminColors.warningDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SIMULATION: This action updates local mock state and creates an audit entry.',
                      style: AdminTextStyles.caption.copyWith(color: AdminColors.warningDark),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.askReason) ...[
              const SizedBox(height: 14),
              const Text('Audit Reason:', style: AdminTextStyles.bodySmall),
              const SizedBox(height: 6),
              TextField(
                controller: _reasonController,
                maxLines: 2,
                style: AdminTextStyles.bodySmall,
                decoration: InputDecoration(
                  hintText: widget.reasonHint,
                  hintStyle: AdminTextStyles.caption,
                ),
              ),
            ],
            if (widget.requireTypedText != null && widget.requireTypedText!.isNotEmpty) ...[
              const SizedBox(height: 14),
              RichText(
                text: TextSpan(
                  text: 'To confirm, type ',
                  style: AdminTextStyles.bodySmall,
                  children: [
                    TextSpan(
                      text: widget.requireTypedText,
                      style: AdminTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AdminColors.error,
                      ),
                    ),
                    const TextSpan(text: ' below:'),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _typedController,
                style: AdminTextStyles.bodySmall,
                decoration: InputDecoration(
                  hintText: widget.requireTypedText,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _canSubmit
              ? () {
                  Navigator.pop(context, {
                    'confirmed': true,
                    'reason': _reasonController.text.trim(),
                  });
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.isDestructive ? AdminColors.error : widget.confirmColor,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
