import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';
import '../services/demo_notification_service.dart';

class AdminExportButton extends StatelessWidget {
  final String label;
  final VoidCallback onExport;
  final bool isLoading;

  const AdminExportButton({
    super.key,
    this.label = 'Export CSV',
    required this.onExport,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : () {
        onExport();
        DemoNotificationService.showInfo(context, 'Export job triggered ($label). Check Data Exports menu.');
      },
      icon: isLoading
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_rounded, size: 16),
      label: Text(label, style: AdminTextStyles.button.copyWith(color: AdminColors.textPrimary)),
    );
  }
}
