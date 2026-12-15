import 'package:flutter/material.dart';
import '../responsive/admin_responsive.dart';

class AdminPageContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const AdminPageContainer({
    super.key,
    required this.child,
    this.maxWidth = 1440,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AdminResponsive.isMobile(context);
    final defaultPadding = isMobile
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 16)
        : const EdgeInsets.symmetric(horizontal: 28, vertical: 24);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? defaultPadding,
          child: child,
        ),
      ),
    );
  }
}
