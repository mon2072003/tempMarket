import 'package:flutter/material.dart';

/// Shared breakpoints and sizing helpers for phones, tablets and desktop/web.
class AppResponsive {
  static const tablet = 600.0;
  static const desktop = 900.0;
  static const wideDesktop = 1200.0;
  static const maxContentWidth = 1280.0;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static bool isDesktop(BuildContext context) => width(context) >= desktop;
  static bool isWideDesktop(BuildContext context) => width(context) >= wideDesktop;

  static double pagePadding(BuildContext context) {
    final value = width(context);
    if (value < 360) return 12;
    if (value < tablet) return 16;
    if (value < desktop) return 24;
    return 32;
  }

  static Widget centeredContent({
    required BuildContext context,
    required Widget child,
    double maxWidth = maxContentWidth,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
