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

/// Offer list card aligned with the web app: a small picture beside the bank,
/// discount and shop, then the facts that decide whether the offer fits. Kept
/// compact so several offers fit on one screen.
class OfferCard extends StatefulWidget {
  const OfferCard({
    super.key,
    required this.offer,
    this.compact = false,
    this.contextOffers,
    this.initialIndex,
    this.branchAddress,
  });

  final BankOffer offer;
  final bool compact;
  final List<BankOffer>? contextOffers;
  final int? initialIndex;

  /// Address of the branch the distance was measured to, on nearby lists.
  final String? branchAddress;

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
    final pad = widget.compact ? 10.0 : 12.0;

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
    final facts = [
      // 'General' is the app's own filler for a missing category.
      if (offer.category != 'General') offer.category,
      if (cards.isNotEmpty) cards.join(', '),
      if (minSpend != null)
        // Non-breaking, so the amount never wraps away from its currency.
        '${l10n.text('detailMinTransaction')} ${minSpend.replaceAll(' ', '\u00a0')}',
      if (instalments != null) instalments,
    ];
    final near =
        offer.distanceKm != null && OfferSemantics.hasConfirmedBranch(offer);
    final place =
        near
            ? [
              OfferPresentation.distance(offer.distanceKm!),
              if (widget.branchAddress?.isNotEmpty ?? false)
                widget.branchAddress!,
            ].join(' · ')
            : location;
    final small = TextStyle(fontSize: 13, height: 1.4, color: secondary);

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
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(pad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 96,
                                foregroundDecoration: BoxDecoration(
                                  border: Border.all(color: cardBorder),
                                  borderRadius: BorderRadius.circular(Radii.md),
                                ),
                                child: OfferImage(
                                  imageUrl:
                                      offer.featuredImage ??
                                      offer.images.firstOrNull,
                                  semanticLabel: '$merchant promotion image',
                                  name: merchant,
                                  aspectRatio: 1,
                                  borderRadius: BorderRadius.circular(Radii.md),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (offer.bankName.isNotEmpty)
                                      Padding(
                                        // Leaves room for the save button.
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              end: 32,
                                              bottom: 4,
                                            ),
                                        child: OfferEntityBadge(
                                          bankName: offer.bankName,
                                          bankCode: offer.bankCode,
                                          merchantLogoUrl:
                                              offer.merchantLogoUrl,
                                          bankLogoUrl: offer.bankLogoUrl,
                                        ),
                                      ),
                                    DiscountBadge(offer: offer),
                                    Text(
                                      merchant,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            height: 1.3,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: small,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (facts.isNotEmpty)
                            Text(facts.join(' · '), style: small),
                          Divider(height: 17, color: cardBorder),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 16,
                              children: [
                                if (place != null)
                                  Text(
                                    place,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: small.copyWith(
                                      color:
                                          near
                                              ? theme.colorScheme.onSurface
                                              : null,
                                      fontWeight: near ? FontWeight.w600 : null,
                                    ),
                                  ),
                                Text(
                                  validity.text,
                                  style: small.copyWith(
                                    color: validity.color(isDark),
                                    fontWeight:
                                        validity.tone == ValidityTone.neutral
                                            ? null
                                            : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: IconButton(
                        tooltip: _saved ? l10n.offerUnsaved : l10n.saveOffer,
                        onPressed: _toggleSaved,
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder:
                              (child, animation) => ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                          child: Icon(
                            _saved ? Icons.favorite : Icons.favorite_border,
                            key: ValueKey(_saved),
                            size: 21,
                            color: _saved ? AppColors.brandRed : secondary,
                          ),
                        ),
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
}
