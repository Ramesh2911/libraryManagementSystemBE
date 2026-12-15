import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/constants/admin_constants.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/widgets/libwork_logo.dart';
import '../../../core/utils/validation_helpers.dart';
import '../providers/admin_auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'vikram.m@libwork.in');
  final _passwordController = TextEditingController(text: 'admin123');
  bool _obscurePassword = true;
  bool _signInHover = false;

  static const LinearGradient _brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
  );

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (_formKey.currentState?.validate() ?? false) {
      final auth = Provider.of<AdminAuthProvider>(context, listen: false);
      final result = await auth.login(
        _emailController.text,
        _passwordController.text,
      );

      if (mounted) {
        if (result.success) {
          DemoNotificationService.showSuccess(context, result.message);
          Navigator.pushReplacementNamed(context, AdminRouteNames.dashboard);
        } else {
          DemoNotificationService.showError(context, result.message);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AdminAuthProvider>(context);

    return Scaffold(
      backgroundColor: AdminColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 5, child: _buildBrandPanel()),
                Expanded(flex: 6, child: _buildFormPanel(auth)),
              ],
            );
          }
          return _buildNarrowLayout(auth);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Wide layout — left brand panel
  // ---------------------------------------------------------------------------
  Widget _buildBrandPanel() {
    return Container(
      decoration: const BoxDecoration(gradient: _brandGradient),
      child: Stack(
        children: [
          Positioned(top: -70, left: -50, child: _glow(240, AdminColors.primary, 0.40)),
          Positioned(bottom: -90, right: -70, child: _glow(280, AdminColors.secondary, 0.28)),
          Positioned(top: 60, right: 70, child: _glow(150, AdminColors.purple, 0.16)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LibworkLogoBadge(height: 26),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Run your entire library business from one console.',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.25,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Real-time visibility across owners, hubs, subscriptions and revenue — all from a single Super Admin workspace.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFFCBD5E1),
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 28),
                            _featureBullet(
                              Icons.insights_outlined,
                              'Real-time revenue, occupancy & growth analytics',
                            ),
                            _featureBullet(
                              Icons.business_center_outlined,
                              'Owners, subscriptions, payments & invoices in one place',
                            ),
                            _featureBullet(
                              Icons.verified_user_outlined,
                              'Audit logs, backups & role-based security',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Text(
                  '© 2026 LIBWORK • Central SaaS Platform',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  Widget _featureBullet(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFFA5B4FC)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFFCBD5E1),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Wide layout — right form panel
  // ---------------------------------------------------------------------------
  Widget _buildFormPanel(AdminAuthProvider auth) {
    return Container(
      color: Colors.white,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: _buildForm(auth, compactBrand: false),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Narrow layout — gradient background + centered card
  // ---------------------------------------------------------------------------
  Widget _buildNarrowLayout(AdminAuthProvider auth) {
    return Container(
      decoration: const BoxDecoration(gradient: _brandGradient),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.30),
                    blurRadius: 40,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: _buildForm(auth, compactBrand: true),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared form
  // ---------------------------------------------------------------------------
  Widget _buildForm(AdminAuthProvider auth, {required bool compactBrand}) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compactBrand) ...[
            const Center(child: LibworkLogo(height: 104)),
            const SizedBox(height: 14),
            const Text(
              AdminConstants.appName,
              textAlign: TextAlign.center,
              style: AdminTextStyles.h2,
            ),
            const SizedBox(height: 6),
            const Text(
              'Central SaaS Platform Operations Portal',
              textAlign: TextAlign.center,
              style: AdminTextStyles.bodySmall,
            ),
            const SizedBox(height: 24),
          ] else ...[
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sign in to continue to the Super Admin console.',
              style: AdminTextStyles.bodySmall,
            ),
            const SizedBox(height: 28),
          ],

          // Admin Email
          const Text('Admin Email', style: AdminTextStyles.bodySmall),
          const SizedBox(height: 6),
          TextFormField(
            controller: _emailController,
            validator: ValidationHelpers.validateEmail,
            keyboardType: TextInputType.emailAddress,
            style: AdminTextStyles.bodySmall,
            decoration: const InputDecoration(
              hintText: 'admin@libwork.in',
              prefixIcon: Icon(Icons.email_outlined, size: 18),
            ),
          ),
          const SizedBox(height: 16),

          // Password
          const Text('Password', style: AdminTextStyles.bodySmall),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            validator: ValidationHelpers.validatePassword,
            style: AdminTextStyles.bodySmall,
            decoration: InputDecoration(
              hintText: '••••••••',
              prefixIcon: const Icon(Icons.lock_outline, size: 18),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: AdminColors.textSecondary,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
          ),

          // Forgot Password — password field er niche, right aligned
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.pushNamed(context, AdminRouteNames.forgotPassword);
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Sign In button
          _buildSignInButton(auth),
          const SizedBox(height: 20),

          // Demo hint
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AdminColors.primary.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AdminColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Demo credentials prefilled — sign in instantly as Super Admin.',
                    style: AdminTextStyles.caption.copyWith(
                      color: AdminColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Footer version
          Center(
            child: Text(
              '${AdminConstants.appName} • ${AdminConstants.appVersion}',
              style: AdminTextStyles.caption.copyWith(
                color: AdminColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInButton(AdminAuthProvider auth) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _signInHover = true),
      onExit: (_) => setState(() => _signInHover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 46,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _signInHover
                ? [AdminColors.primary, AdminColors.secondary]
                : [AdminColors.primaryDark, AdminColors.primary],
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: (_signInHover ? AdminColors.primary : AdminColors.primaryDark)
                  .withValues(alpha: 0.35),
              blurRadius: _signInHover ? 16 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: auth.isLoading ? null : _handleLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: Colors.white70,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
          child: auth.isLoading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Sign In as Super Admin'),
        ),
      ),
    );
  }
}
