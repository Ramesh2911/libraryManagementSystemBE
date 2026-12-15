import 'package:flutter/material.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';

class SessionExpiredScreen extends StatelessWidget {
  const SessionExpiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AdminColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminColors.warningLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.timer_off_outlined, size: 36, color: AdminColors.warningDark),
                    ),
                    const SizedBox(height: 16),
                    const Text('Admin Session Expired', style: AdminTextStyles.h2),
                    const SizedBox(height: 8),
                    const Text(
                      'Your administrative session has timed out due to inactivity or token renewal. Please sign in again to continue managing the platform.',
                      textAlign: TextAlign.center,
                      style: AdminTextStyles.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, AdminRouteNames.login);
                        },
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('Return to Login'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AccessDeniedScreen extends StatelessWidget {
  final String? missingPermission;

  const AccessDeniedScreen({super.key, this.missingPermission});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AdminColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminColors.errorLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.gpp_bad_outlined, size: 36, color: AdminColors.errorDark),
                    ),
                    const SizedBox(height: 16),
                    const Text('Access Denied', style: AdminTextStyles.h2),
                    const SizedBox(height: 8),
                    Text(
                      missingPermission != null
                          ? 'Your staff role does not possess the required permission: "$missingPermission". Contact the Super Admin to request elevated authorization.'
                          : 'You do not have administrative privileges to view this section.',
                      textAlign: TextAlign.center,
                      style: AdminTextStyles.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, AdminRouteNames.dashboard);
                        },
                        icon: const Icon(Icons.dashboard_outlined, size: 18),
                        label: const Text('Back to Dashboard'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
