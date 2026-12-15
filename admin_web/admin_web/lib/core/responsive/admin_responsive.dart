import 'package:flutter/material.dart';
import 'admin_breakpoints.dart';

class AdminResponsive extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget desktop;
  final Widget? wideDesktop;

  const AdminResponsive({
    super.key,
    required this.mobile,
    this.tablet,
    required this.desktop,
    this.wideDesktop,
  });

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width <= AdminBreakpoints.mobileMax;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width > AdminBreakpoints.mobileMax &&
      MediaQuery.of(context).size.width <= AdminBreakpoints.tabletMax;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width > AdminBreakpoints.tabletMax;

  static bool isWideDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= AdminBreakpoints.wideDesktopMin;

  static double screenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static double screenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AdminBreakpoints.wideDesktopMin && wideDesktop != null) {
          return wideDesktop!;
        }
        if (constraints.maxWidth > AdminBreakpoints.tabletMax) {
          return desktop;
        }
        if (constraints.maxWidth > AdminBreakpoints.mobileMax && tablet != null) {
          return tablet!;
        }
        return mobile;
      },
    );
  }
}
