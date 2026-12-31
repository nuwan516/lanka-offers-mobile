import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/semantics/offer_semantics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/offer_labels.dart';
import '../../../domain/entities/bank_offer.dart';
import '../../../core/services/local_deals_alerts_store.dart';
import '../../../domain/repositories/user_repository.dart';
import 'discount_badge.dart';
import 'offer_entity_badge.dart';
import 'offer_presentation.dart';
import 'offer_image.dart';

/// Offer list card aligned with the web app: picture with the discount in its
/// corner, bank and shop, then the facts that decide whether the offer fits.
class OfferCard extends StatefulWidget {
  const OfferCard({
    super.key,
    required this.offer,
    this.compact = false,
    this.contextOffers,
    this.initialIndex,
  });

  final BankOffer offer;
  final bool compact;
  final List<BankOffer>? contextOffers;
  final int? initialIndex;

  @override
  State<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<OfferCard> {
  bool _saved = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    getIt<UserRepository>().isOfferSaved(widget.offer.uniqueId).then((value) {
      if (mounted) setState(() => _saved = value);
    });
  }

  Future<void> _toggleSaved() async {
    HapticFeedback.selectionClick();
    final repository = getIt<UserRepository>();
    final offer = widget.offer;
    if (_saved) {
      await repository.unsaveOffer(offer.uniqueId);
    } else {
      await repository.saveOffer(offer.uniqueId);
      final merchant = displayMerchantName(
        merchantName: offer.merchantName,
        fallbackTitle: offer.title,
      );
      final title = displayOfferTitle(
        title: offer.title,
        description: offer.description,
        merchantName: merchant,
      );
      await getIt<LocalDealsAlertsStore>().createDealAlert(
        offerId: offer.uniqueId,
        title: 'Deal alert: $merchant',
        message: 'Saved for later — $title',
      );
    }
    if (mounted) setState(() => _saved = !_saved);
  }

  void _open() {
    HapticFeedback.lightImpact();
    final offers = widget.contextOffers;
    context.push(
      '/offer/${widget.offer.uniqueId}',
      extra: {
        'offers': offers ?? [widget.offer],
        'initialIndex':
            widget.initialIndex ??
            (offers != null ? offers.indexOf(widget.offer) : 0),
      },
    );
  }

  static String _distance(double km) =>
      km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final offer = widget.offer;
    final secondary =
        isDark ? AppColors.dTextSecondary : AppColors.lTextSecondary;
    final cardBorder = isDark ? AppColors.dBorder : AppColors.lBorder;

    final benefit = OfferPresentation.benefit(l10n, offer);
    final validity = OfferPresentation.validity(l10n, offer.validity);
    final expired = OfferSemantics.isExpired(offer.validity);
    final location = offerLocationLabel(l10n, offer);
    final merchant = displayMerchantName(
      merchantName: offer.merchantName,
      fallbackTitle: offer.title,
    );
    final title = displayOfferTitle(
      title: offer.title,
      description: offer.description,
      merchantName: merchant,
    );
    final pad = widget.compact ? 12.0 : 16.0;
    const corner = Radius.circular(Radii.lg);

    final cards = {
      ...offer.applicableCards.where((c) {
        final l = c.toLowerCase();
        return l.contains('credit') || l.contains('debit');
      }),
      ...?offer.cardEligibility?.networks,
    };
    // Without a discount the instalment plan is already the headline.
    final instalments =
        offer.discount == null
            ? null
            : OfferPresentation.zeroMonths(l10n, offer);
    final minSpend = OfferPresentation.lkr(offer.minTransaction);

    return Semantics(
      button: true,
      label: [
        merchant,
        title,
        if (benefit != null) benefit,
        validity.text,
      ].join(', '),
      child: Opacity(
        opacity: expired ? 0.7 : 1,
        child: Container(
          margin: EdgeInsets.only(bottom: widget.compact ? 8 : 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.dSurface : AppColors.lSurface,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: isDark ? null : AppColors.cardShadow,
          ),
          child: AnimatedScale(
            scale: _pressed ? 0.985 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.lg),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.lg),
                onTapDown: (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                onTap: _open,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        OfferImage(
                          imageUrl:
                              offer.featuredImage ?? offer.images.firstOrNull,
                          semanticLabel: '$merchant promotion image',
                          borderRadius: const BorderRadius.vertical(top: corner),
                        ),
                        if (benefit != null)
                          PositionedDirectional(
                            top: 0,
                            start: 0,
                            end: 64,
                            child: Align(
                              alignment: AlignmentDirectional.topStart,
                              child: DiscountBadge(
                                offer: offer,
                                compact: widget.compact,
                                borderRadius: const BorderRadius.only(
                                  topLeft: corner,
                                  bottomRight: Radius.circular(Radii.md),
                                ),
                              ),
                            ),
                          ),
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: IconButton.outlined(
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  isDark
                                      ? AppColors.dSurface
                                      : AppColors.lSurface,
                              side: BorderSide(color: cardBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(Radii.md),
                              ),
                            ),
                            tooltip:
                                _saved ? l10n.offerUnsaved : l10n.saveOffer,
                            onPressed: _toggleSaved,
                            icon: Icon(
                              _saved ? Icons.favorite : Icons.favorite_border,
                              size: 20,
                              color: _saved ? AppColors.brandRed : secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.all(pad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (offer.bankName.isNotEmpty) ...[
                            OfferEntityBadge(
                              bankName: offer.bankName,
                              bankCode: offer.bankCode,
                              merchantLogoUrl: offer.merchantLogoUrl,
                              bankLogoUrl: offer.bankLogoUrl,
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            merchant,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.35,
                              color: secondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Divider(height: 1, color: cardBorder),
                          const SizedBox(height: 6),
                          if (instalments != null)
                            _fact(Icons.percent, instalments, secondary),
                          if (minSpend != null)
                            _fact(
                              Icons.account_balance_wallet_outlined,
                              '${l10n.text('detailMinTransaction')} $minSpend',
                              secondary,
                            ),
                          if (cards.isNotEmpty)
                            _fact(
                              Icons.credit_card_outlined,
                              cards.join(', '),
                              secondary,
                            ),
                          if (offer.distanceKm != null &&
                              OfferSemantics.hasConfirmedBranch(offer))
                            _fact(
                              Icons.near_me_outlined,
                              _distance(offer.distanceKm!),
                              AppColors.brandRed,
                              bold: true,
                            )
                          else if (location != null)
                            _fact(
                              offer.locationScope == 'ONLINE'
                                  ? Icons.language
                                  : Icons.place_outlined,
                              location,
                              secondary,
                            ),
                          _fact(
                            Icons.event_outlined,
                            validity.text,
                            validity.color(isDark),
                            bold: validity.tone != ValidityTone.neutral,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fact(IconData icon, String text, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: color,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
