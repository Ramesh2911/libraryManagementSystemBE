import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';
import '../../core/constants/admin_constants.dart';
import '../responsive/admin_responsive.dart';
import 'admin_mobile_drawer.dart';
import 'admin_page_container.dart';
import 'admin_sidebar.dart';
import 'admin_topbar.dart';
import '../../features/support_mode/providers/support_mode_provider.dart';

class AdminScaffold extends StatefulWidget {
  final String currentRoute;
  final Widget body;
  final Widget? floatingActionButton;
  final bool scrollable;

  const AdminScaffold({
    super.key,
    required this.currentRoute,
    required this.body,
    this.floatingActionButton,
    this.scrollable = true,
  });

  @override
  State<AdminScaffold> createState() => _AdminScaffoldState();
}

class _AdminScaffoldState extends State<AdminScaffold> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isSidebarCollapsed = false;

  void _toggleSidebar() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = AdminResponsive.isDesktop(context);

    // Watch SupportModeProvider safely if available
    SupportModeProvider? supportMode;
    try {
      supportMode = Provider.of<SupportModeProvider>(context, listen: true);
    } catch (_) {}

    final isSupportModeActive = supportMode?.isSupportModeActive ?? false;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminColors.background,
      drawer: !isDesktop ? AdminMobileDrawer(currentRoute: widget.currentRoute) : null,
      floatingActionButton: widget.floatingActionButton,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Desktop Fixed/Collapsible Sidebar
          if (isDesktop)
            AdminSidebar(
              currentRoute: widget.currentRoute,
              isCollapsed: _isSidebarCollapsed,
              onToggleCollapse: _toggleSidebar,
            ),

          // Main Screen Area
          Expanded(
            child: Column(
              children: [
                // Topbar
                AdminTopbar(
                  onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
                  isSupportModeActive: isSupportModeActive,
                  supportModeOwnerName: supportMode?.activeOwner?.name,
                  onExitSupportMode: () {
                    supportMode?.exitSupportMode();
                  },
                ),

                // Persistent Support Mode Banner
                if (isSupportModeActive)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFFF7ED),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shield_outlined, color: Color(0xFFC2410C), size: 16),
                        const SizedBox(width: 8),
                        Text(
                          AdminConstants.supportModeBanner,
                          style: AdminTextStyles.caption.copyWith(
                            color: const Color(0xFFC2410C),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Viewing as: ${supportMode?.activeOwner?.name ?? "Owner"} (${supportMode?.activeOwner?.businessName ?? ""})',
                          style: AdminTextStyles.caption.copyWith(
                            color: const Color(0xFF7C2D12),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 16),
                        TextButton.icon(
                          onPressed: () => supportMode?.exitSupportMode(),
                          icon: const Icon(Icons.exit_to_app, size: 14, color: Color(0xFFC2410C)),
                          label: const Text('Exit Support Mode', style: TextStyle(fontSize: 12, color: Color(0xFFC2410C), fontWeight: FontWeight.w700)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Body
                Expanded(
                  child: widget.scrollable
                      ? SingleChildScrollView(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AdminPageContainer(child: widget.body),
                              const _AdminFooter(),
                            ],
                          ),
                        )
                      : widget.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminFooter extends StatelessWidget {
  const _AdminFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AdminColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'LIBWORK SaaS Platform • Super Admin Suite',
            style: AdminTextStyles.caption,
          ),
          Text(
            AdminConstants.appVersion,
            style: AdminTextStyles.caption.copyWith(color: AdminColors.textMuted),
          ),
        ],
      ),
    );
  }
}
