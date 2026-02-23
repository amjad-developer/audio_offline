import 'package:flutter/material.dart';

class ResponsiveHelper {
  // Check if the device is mobile (width < 600)
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  // Check if the device is tablet (width between 600 and 1200)
  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 &&
        MediaQuery.of(context).size.width < 1200;
  }

  // Check if the device is desktop (width >= 1200)
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= 1200;
  }

  // Check if the platform is web
  static bool isWeb(BuildContext context) {
    return identical(0, 0.0); // Web detection
  }

  // Get responsive value based on screen size
  static double getResponsiveValue({
    required BuildContext context,
    required double mobile,
    double? tablet,
    double? desktop,
  }) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile;
  }

  // Get cross axis count for grid based on screen size
  static int getCrossAxisCount(BuildContext context) {
    if (isDesktop(context)) return 4;
    if (isTablet(context)) return 3;
    return 2;
  }

  // Get card aspect ratio based on screen size
  static double getCardAspectRatio(BuildContext context) {
    if (isDesktop(context)) return 3.5;
    if (isTablet(context)) return 3.2;
    return 2.8;
  }

  // Get grid spacing based on screen size
  static double getGridSpacing(BuildContext context) {
    if (isDesktop(context)) return 16;
    if (isTablet(context)) return 14;
    return 12;
  }

  // Get font size based on screen size
  static double getFontSize(BuildContext context, {double? mobile, double? tablet, double? desktop}) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile ?? 14;
  }

  // Get icon size based on screen size
  static double getIconSize(BuildContext context, {double? mobile, double? tablet, double? desktop}) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile ?? 20;
  }

  // Get padding based on screen size
  static EdgeInsets getScreenPadding(BuildContext context) {
    if (isDesktop(context)) {
      return const EdgeInsets.symmetric(horizontal: 40, vertical: 20);
    }
    if (isTablet(context)) {
      return const EdgeInsets.symmetric(horizontal: 30, vertical: 16);
    }
    return const EdgeInsets.symmetric(horizontal: 20, vertical: 12);
  }

  // Get horizontal padding based on screen size
  static double getHorizontalPadding(BuildContext context) {
    if (isDesktop(context)) return 40;
    if (isTablet(context)) return 30;
    return 20;
  }

  // Get vertical padding based on screen size
  static double getVerticalPadding(BuildContext context) {
    if (isDesktop(context)) return 20;
    if (isTablet(context)) return 16;
    return 12;
  }

  // Get container height based on screen size
  static double getContainerHeight(BuildContext context, {double? mobile, double? tablet, double? desktop}) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile ?? 45;
  }

  // Get border radius based on screen size
  static double getBorderRadius(BuildContext context, {double? mobile, double? tablet, double? desktop}) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile ?? 12;
  }
}