import 'package:flutter/material.dart';

/// Lanka Offers brand palette — crimson primary, gold accent, warm cream surface.
/// Matches the consumer web redesign tokens (#C8102E / #F5C518).
abstract final class AppColors {
  // Brand crimson
  static const Color brandRed = Color(0xFFC8102E);
  static const Color brandRedDark = Color(0xFF9F0C24);
  static const Color brandRedLight = Color(0xFFF06A76);
  static const Color brandRedSoft = Color(0xFFFFE4E8);

  // Accent gold (discount badges, highlights)
  static const Color brandYellow = Color(0xFFF5C518);
  static const Color brandYellowDark = Color(0xFFC9970D);
  static const Color brandYellowSoft = Color(0xFFFFF4C2);
  static const Color onYellow = Color(0xFF3B1D0F);

  // Primary action
  static const Color accent = brandRed;
  static const Color accentPressed = brandRedDark;
  static const Color onAccent = Colors.white;

  // Dark theme neutrals
  static const Color dBackground = Color(0xFF0C0C0F);
  static const Color dSurface = Color(0xFF16161B);
  static const Color dSurfaceHigh = Color(0xFF1F1F26);
  static const Color dBorder = Color(0xFF2B2B34);
  static const Color dTextPrimary = Color(0xFFEFF6F2);
  static const Color dTextSecondary = Color(0xFFAABAB1);
  static const Color dTextTertiary = Color(0xFF6F7C75);

  // Light theme neutrals (warm cream)
  static const Color lBackground = Color(0xFFFAF8F5);
  static const Color lSurface = Color(0xFFFFFFFF);
  static const Color lSurfaceHigh = Color(0xFFF3F0EB);
  static const Color lBorder = Color(0xFFE8E4DE);
  static const Color lTextPrimary = Color(0xFF1C1917);
  static const Color lTextSecondary = Color(0xFF57534E);
  static const Color lTextTertiary = Color(0xFF78716C);

  // Semantic
  static const Color positive = Color(0xFF1C7554);
  static const Color negative = Color(0xFFB93838);
  static const Color warning = Color(0xFFB45309);
  static const Color info = Color(0xFF2563EB);

  // Public aliases (screens + tests)
  static const Color primary = brandRed;
  static const Color primaryVariant = brandRedDark;
  static const Color primaryLight = brandRedLight;
  static const Color primarySoft = brandRedSoft;

  static const Color secondary = brandYellow;
  static const Color secondaryVariant = brandYellowDark;
  static const Color secondaryLight = brandYellow;
  static const Color secondarySoft = brandYellowSoft;

  /// @Deprecated Keep names so older call sites compile; map to brand red.
  static const Color brandTeal = brandRed;
  static const Color brandTealLight = brandRedLight;
  static const Color brandTealSoft = brandRedSoft;
  static const Color brandTealDark = brandRedDark;

  static const Color flashYellow = brandYellow;
  static const Color hotRed = brandRed;
  static const Color accentLight = brandRedLight;

  static const Color background = lBackground;
  static const Color surface = lSurface;
  static const Color surfaceVariant = lSurfaceHigh;
  static const Color border = lBorder;
  static const Color borderSubtle = Color(0xFFF0EDE8);

  static const Color darkBackground = dBackground;
  static const Color darkSurface = dSurface;
  static const Color darkSurfaceVariant = dSurfaceHigh;
  static const Color darkBorder = dBorder;

  static const Color textPrimary = lTextPrimary;
  static const Color textSecondary = lTextSecondary;
  static const Color textTertiary = lTextTertiary;
  static const Color textOnPrimary = Colors.white;
  static const Color textOnSecondary = onYellow;

  static const Color darkTextPrimary = dTextPrimary;
  static const Color darkTextSecondary = dTextSecondary;
  static const Color darkTextTertiary = dTextTertiary;

  static const Color success = positive;
  static const Color error = negative;

  static const Color urgentRed = brandRed;
  static const Color urgentOrange = brandYellowDark;
  static const Color urgentYellow = brandYellow;

  static const Color bankOfferColor = brandRed;
  static const Color shopOfferColor = brandYellowDark;
  static const Color promotionColor = Color(0xFF9F1239);
  static const Color eventColor = brandRedLight;

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [brandRed, brandRedDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient heroRedGradient = primaryGradient;
  static const LinearGradient yellowFlashGradient = LinearGradient(
    colors: [brandYellow, Color(0xFFF59E0B)],
  );
  static const LinearGradient redYellowBadgeGradient = LinearGradient(
    colors: [brandYellow, Color(0xFFF59E0B)],
  );
  static const LinearGradient accentGradient = LinearGradient(
    colors: [accent, accentPressed],
  );

  /// Full-width hero sweep shared with the web homepage banner.
  static const LinearGradient heroWarmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC8102E), Color(0xFFEA580C), Color(0xFFF59E0B)],
  );

  /// Gold badge fill with depth, used by discount badges and banner chips.
  static const LinearGradient goldBadgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandYellow, Color(0xFFEAB308)],
  );

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> redGlowShadow = [
    BoxShadow(
      color: brandRed.withValues(alpha: 0.18),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
  static List<BoxShadow> yellowGlowShadow = [
    BoxShadow(
      color: brandYellow.withValues(alpha: 0.35),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
