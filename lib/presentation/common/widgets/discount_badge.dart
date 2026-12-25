import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/bank_offer.dart';
import 'offer_presentation.dart';

/// Bold yellow discount badge — the primary visual punch on offer cards.
///
/// Wording stays source-faithful via [OfferPresentation.benefit].
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({
    super.key,
    required this.offer,
    this.large = false,
    this.compact = false,
  });

  final BankOffer offer;
  final bool large;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = OfferPresentation.benefit(l10n, offer);
    if (text == null) return const SizedBox.shrink();

    final padH = compact ? 8.0 : (large ? 14.0 : 12.0);
    final padV = compact ? 3.0 : (large ? 8.0 : 6.0);
    final fontSize = compact ? 12.0 : (large ? 22.0 : 14.0);

    // The large detail-page seal keeps its circular gold halo (mirrors the
    // web `.badge-glow`); card badges become tilted "sticker" price tags —
    // gold fill, hairline white border and a hard offset shadow, the way the
    // Themu-inspired web redesign marks discounts.
    final glow =
        large
            ? [
              BoxShadow(
                color: AppColors.brandYellow.withValues(alpha: 0.42),
                blurRadius: 26,
                spreadRadius: -10,
                offset: const Offset(0, 12),
              ),
              ...AppColors.elevatedShadow,
            ]
            : [
              // Hard offset shadow = the sticker look; no blur on the first.
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.20),
                blurRadius: 0,
                offset: const Offset(2.5, 3),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ];

    final badge = Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        gradient: AppColors.goldBadgeGradient,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5),
        boxShadow: glow,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: AppColors.onYellow,
          fontFeatures: AppTextStyles.tabularFeatures,
        ),
      ),
    );

    // The seal on the detail page stays upright; the card sticker tilts a few
    // degrees like a price tag slapped on the offer.
    return large
        ? badge
        : Transform.rotate(angle: -4 * 3.14159265 / 180, child: badge);
  }
}
