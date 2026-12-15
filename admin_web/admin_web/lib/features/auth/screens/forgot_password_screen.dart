import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/validation_helpers.dart';
import '../providers/admin_auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'vikram.m@libwork.in');
  bool _submitted = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _handleSubmit() async {
    if (_formKey.currentState?.validate() ?? false) {
      final auth = Provider.of<AdminAuthProvider>(context, listen: false);
      final res = await auth.requestPasswordReset(_emailController.text);
      if (mounted) {
        setState(() {
          _submitted = true;
        });
        DemoNotificationService.showSuccess(context, res.message);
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
                          child: const Icon(Icons.lock_reset, size: 32, color: AdminColors.primary),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Reset Admin Access',
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.h2,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Enter your registered staff email address to receive password recovery instructions.',
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      if (_submitted) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AdminColors.successLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AdminColors.success.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.check_circle_outline, color: AdminColors.successDark, size: 18),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Recovery Link Dispatched',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.successDark, fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'A simulated password reset email has been sent to ${_emailController.text}. You can proceed directly to Reset Password screen in this demo.',
                                style: AdminTextStyles.caption.copyWith(color: AdminColors.textPrimary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pushNamed(context, AdminRouteNames.resetPassword);
                          },
                          child: const Text('Proceed to Reset Password Screen'),
                        ),
                      ] else ...[
                        const Text('Registered Email', style: AdminTextStyles.bodySmall),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailController,
                          validator: ValidationHelpers.validateEmail,
                          style: AdminTextStyles.bodySmall,
                          decoration: const InputDecoration(
                            hintText: 'admin@libwork.in',
                            prefixIcon: Icon(Icons.email_outlined, size: 18),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: auth.isLoading ? null : _handleSubmit,
                          child: auth.isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Send Reset Instructions'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.pushReplacementNamed(context, AdminRouteNames.login),
                        child: const Text('Back to Login'),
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
