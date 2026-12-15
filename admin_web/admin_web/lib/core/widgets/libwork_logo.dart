import 'package:flutter/material.dart';

/// Full stacked LIBWORK lockup, used on larger surfaces such as the login card.
class LibworkLogo extends StatelessWidget {
  const LibworkLogo({super.key, this.height = 104});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/libwork_logo.jpeg',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'LIBWORK',
    );
  }
}

/// Compact square mark used when space is very tight (collapsed sidebar).
class LibworkMark extends StatelessWidget {
  const LibworkMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/libwork_mark.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'LIBWORK',
    );
  }
}

/// Horizontal LIBWORK lockup for compact horizontal bars.
class LibworkLogoHorizontal extends StatelessWidget {
  const LibworkLogoHorizontal({super.key, this.height = 28});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/libwork_logo_horizontal.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'LIBWORK',
    );
  }
}

/// Logo lockup on a white chip, for dark surfaces such as the sidebar.
class LibworkLogoBadge extends StatelessWidget {
  const LibworkLogoBadge({
    super.key,
    this.height = 28,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: LibworkLogoHorizontal(height: height),
    );
  }
}
