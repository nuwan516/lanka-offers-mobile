import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../domain/entities/bank_offer.dart';
import 'offer_presentation.dart';

/// The offer's headline benefit, in the brand red used for it on the web.
///
/// Wording stays source-faithful via [OfferPresentation.benefit].
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.offer, this.large = false});

  final BankOffer offer;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = OfferPresentation.benefit(l10n, offer);
    if (text == null) return const SizedBox.shrink();

    return Text(
      text,
      style: TextStyle(
        fontSize: large ? 28 : 17,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
