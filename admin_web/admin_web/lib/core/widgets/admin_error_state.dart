import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const AdminErrorState({
    super.key,
    this.title = 'Unable to Load Data',
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AdminColors.errorLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, size: 36, color: AdminColors.errorDark),
          ),
          const SizedBox(height: 14),
          Text(title, style: AdminTextStyles.h3),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Text(
              message,
              style: AdminTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }
}

class AdminLoadingState extends StatelessWidget {
  final String message;

  const AdminLoadingState({
    super.key,
    this.message = 'Loading dashboard insights...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(strokeWidth: 2.5),
            const SizedBox(height: 16),
            Text(message, style: AdminTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}
