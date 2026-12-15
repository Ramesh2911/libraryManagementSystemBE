import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/validation_helpers.dart';
import '../providers/admin_auth_provider.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleReset() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_passwordController.text != _confirmPasswordController.text) {
        DemoNotificationService.showError(context, 'Passwords do not match');
        return;
      }

      final auth = Provider.of<AdminAuthProvider>(context, listen: false);
      final res = await auth.resetPassword('DEMO_RESET_TOKEN', _passwordController.text);
      if (mounted) {
        DemoNotificationService.showSuccess(context, res.message);
        Navigator.pushReplacementNamed(context, AdminRouteNames.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AdminAuthProvider>(context);

    return Scaffold(
      backgroundColor: AdminColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AdminColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AdminColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.password, size: 32, color: AdminColors.primary),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Set New Password',
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.h2,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose a secure new master passphrase for your Super Admin account.',
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      const Text('New Password', style: AdminTextStyles.bodySmall),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        validator: ValidationHelpers.validatePassword,
                        style: AdminTextStyles.bodySmall,
                        decoration: InputDecoration(
                          hintText: 'Minimum 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline, size: 18),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Confirm New Password', style: AdminTextStyles.bodySmall),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscure,
                        validator: (v) {
                          if (v != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                        style: AdminTextStyles.bodySmall,
                        decoration: const InputDecoration(
                          hintText: 'Re-enter new password',
                          prefixIcon: Icon(Icons.lock_reset, size: 18),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: auth.isLoading ? null : _handleReset,
                        child: auth.isLoading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Update & Sign In'),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.pushReplacementNamed(context, AdminRouteNames.login),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
