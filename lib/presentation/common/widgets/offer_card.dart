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

/// Offer list card aligned with the web redesign: bordered surface, bank chip,
/// bold yellow discount badge, calm meta row.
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

    final cardTypes =
        offer.applicableCards.where((c) {
          final l = c.toLowerCase();
          return l.contains('credit') || l.contains('debit');
        }).toList();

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
            borderRadius: BorderRadius.circular(Radii.xl),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: isDark ? null : AppColors.cardShadow,
          ),
          child: AnimatedScale(
            scale: _pressed ? 0.985 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.xl),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.xl),
                onTapDown: (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                onTap: _open,
              child: Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Media zone with the same overlay language as the web
                    // card: warm scrim for legibility, save button floating
                    // top-right, badge pill bottom-left.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.lg),
                      child: Stack(
                        children: [
                          OfferImage(
                            imageUrl:
                                offer.featuredImage ?? offer.images.firstOrNull,
                            semanticLabel: '$merchant promotion image',
                            label: merchant,
                          ),
                          // Warm scrim so the floating controls stay legible
                          // over bright promotional images.
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 48,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.30),
                                      Colors.black.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: _SaveButton(
                              saved: _saved,
                              savedLabel: l10n.offerUnsaved,
                              unsavedLabel: l10n.saveOffer,
                              onPressed: _toggleSaved,
                              color: _saved ? AppColors.brandRed : secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (offer.bankName.isNotEmpty)
                      OfferEntityBadge(
                        bankName: offer.bankName,
                        bankCode: offer.bankCode,
                        merchantLogoUrl: offer.merchantLogoUrl,
                        bankLogoUrl: offer.bankLogoUrl,
                        compact: widget.compact,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      merchant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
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
                    if (benefit != null) ...[
                      const SizedBox(height: 10),
                      DiscountBadge(offer: offer, compact: widget.compact),
                    ],
                    const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      color: cardBorder.withValues(alpha: 0.8),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (offer.distanceKm != null &&
                            OfferSemantics.hasConfirmedBranch(offer))
                          _meta(
                            Icons.near_me_outlined,
                            _distance(offer.distanceKm!),
                            AppColors.brandRed,
                            bold: true,
                          )
                        else if (location != null)
                          _meta(
                            offer.locationScope == 'ONLINE'
                                ? Icons.language
                                : Icons.place_outlined,
                            location,
                            secondary,
                          ),
                        if (cardTypes.isNotEmpty)
                          _meta(
                            Icons.credit_card_outlined,
                            cardTypes.join(' · '),
                            secondary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      validity.text,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            validity.tone == ValidityTone.neutral
                                ? FontWeight.w400
                                : FontWeight.w600,
                        color: validity.color(isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text, Color color, {bool bold = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: color,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// Circular save control floating on card media. Mirrors the web card's
/// glassy heart button: surface-tinted circle, soft shadow, and a small
/// pop of the heart when the offer becomes saved.
class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saved,
    required this.savedLabel,
    required this.unsavedLabel,
    required this.onPressed,
    required this.color,
  });

  final bool saved;
  final String savedLabel;
  final String unsavedLabel;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color:
            (isDark ? AppColors.dSurface : Colors.white).withValues(
              alpha: 0.88,
            ),
        border: Border.all(
          color:
              isDark
                  ? AppColors.dBorder.withValues(alpha: 0.6)
                  : AppColors.lBorder.withValues(alpha: 0.6),
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.zero,
        tooltip: saved ? savedLabel : unsavedLabel,
        onPressed: onPressed,
        icon: AnimatedScale(
          scale: saved ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: Icon(
            saved ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: color,
          ),
        ),
      ),
    );
  }
}
