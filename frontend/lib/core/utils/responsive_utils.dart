// FILE: lib/core/utils/responsive_utils.dart
import 'package:flutter/material.dart';

/// Helpers for responsive layout across Android mobile and Windows desktop.
class ResponsiveUtils {
  ResponsiveUtils._();

  /// Breakpoint: screens wider than this are considered desktop.
  static const double desktopBreakpoint = 800.0;

  /// Returns true when running on a wide (desktop) screen.
  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  /// Maximum content width on desktop to prevent over-stretching.
  static const double maxContentWidth = 520.0;

  /// Wraps [child] in a centred constrained box on desktop.
  static Widget constrainedContent({required Widget child}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }

  /// Returns a cross-axis count suitable for the screen width.
  static int gridColumns(BuildContext context) =>
      isDesktop(context) ? 3 : 2;

  /// Adaptive horizontal padding.
  static double horizontalPadding(BuildContext context) =>
      isDesktop(context) ? 40.0 : 24.0;
}
