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
    this.borderRadius = const BorderRadius.all(Radius.circular(Radii.sm)),
  });

  final BankOffer offer;
  final bool large;
  final bool compact;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = OfferPresentation.benefit(l10n, offer);
    if (text == null) return const SizedBox.shrink();

    final padH = compact ? 8.0 : (large ? 14.0 : 10.0);
    final padV = compact ? 3.0 : (large ? 8.0 : 5.0);
    final fontSize = compact ? 12.0 : (large ? 22.0 : 14.0);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: AppColors.brandYellow,
        borderRadius: borderRadius,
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
  }
}
