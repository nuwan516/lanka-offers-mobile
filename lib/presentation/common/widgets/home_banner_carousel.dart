import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/banks.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/semantics/offer_semantics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/offer_labels.dart';
import '../../../domain/entities/consumer_banner.dart';
import 'coupon.dart';
import 'offer_presentation.dart';

const int _maxHeroSlides = 6;

Color? _parseHexColor(String? raw) {
  if (raw == null) return null;
  final s = raw.trim().replaceFirst('#', '');
  if (s.length == 3) {
    final expanded = '${s[0]}${s[0]}${s[1]}${s[1]}${s[2]}${s[2]}';
    final value = int.tryParse(expanded, radix: 16);
    return value != null ? Color(0xFF000000 | value) : null;
  }
  if (s.length == 6) {
    final value = int.tryParse(s, radix: 16);
    return value != null ? Color(0xFF000000 | value) : null;
  }
  return null;
}

sealed class _HeroSlide {
  const _HeroSlide(this.banner);
  final ConsumerBanner banner;
}

class _PromoSlide extends _HeroSlide {
  const _PromoSlide(super.banner);
}

class _FeaturedSlide extends _HeroSlide {
  const _FeaturedSlide(super.banner, this.offer);
  final BannerFeaturedOffer offer;
}

List<_HeroSlide> _buildHeroSlides(List<ConsumerBanner> banners) {
  final slides = <_HeroSlide>[];
  for (final banner in banners) {
    if (slides.length >= _maxHeroSlides) break;
    if (banner.isMixed) {
      slides.add(_PromoSlide(banner));
      for (final offer in banner.offers) {
        if (slides.length >= _maxHeroSlides) break;
        slides.add(_FeaturedSlide(banner, offer));
      }
    } else if (banner.isFeaturedOffers) {
      for (final offer in banner.offers) {
        if (slides.length >= _maxHeroSlides) break;
        slides.add(_FeaturedSlide(banner, offer));
      }
    } else {
      slides.add(_PromoSlide(banner));
    }
  }
  return slides;
}

/// API-driven homepage hero. Expands FEATURED_OFFERS and MIXED into per-offer slides.
class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({super.key, required this.banners});

  final List<ConsumerBanner> banners;

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel>
    with SingleTickerProviderStateMixin {
  /// A multiple of every possible slide count, so the pager can loop both ways.
  static const _loopStart = 6000;

  /// Slightly narrower than the screen, so the next slide shows at the edge.
  final _controller = PageController(
    initialPage: _loopStart,
    viewportFraction: 0.92,
  );

  /// One slide's time on screen. Drives the progress bar and the picture's slow
  /// drift, and moves to the next slide when it completes.
  late final _dwell = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6500),
  )..addStatusListener((status) {
    if (status != AnimationStatus.completed || !_controller.hasClients) return;
    _controller.nextPage(
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
    );
  });
  int _page = _loopStart;
  late List<_HeroSlide> _slides;

  /// No automatic movement when the device asks for reduced motion.
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _slides = _buildHeroSlides(widget.banners);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _play();
  }

  @override
  void didUpdateWidget(covariant HomeBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners != widget.banners) {
      _slides = _buildHeroSlides(widget.banners);
      _play(restart: true);
    }
  }

  void _play({bool restart = false}) {
    if (_still || _slides.length <= 1) {
      _dwell.stop();
      return;
    }
    _dwell.forward(from: restart ? 0 : null);
  }

  @override
  void dispose() {
    _dwell.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openPromo(ConsumerBanner banner) async {
    final url = banner.ctaUrl;
    if (url == null || url.isEmpty) return;
    if (url.startsWith('/')) {
      if (!mounted) return;
      context.push(url);
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openFeatured(BannerFeaturedOffer offer) {
    final id = offer.uniqueId.isNotEmpty ? offer.uniqueId : offer.id;
    context.push('/offer/$id');
  }

  /// How far page [i] is from the centre: 0 when settled, ±1 when off screen.
  double _offset(int i) {
    final page =
        _controller.hasClients && _controller.position.haveDimensions
            ? _controller.page!
            : _page.toDouble();
    return (i - page).clamp(-1.0, 1.0);
  }

  Widget _slide(int i) {
    final slide = _slides[i % _slides.length];
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _dwell]),
      builder:
          (context, _) => _CouponSlide(
            slide: slide,
            offset: _still ? 0 : _offset(i),
            progress: i == _page ? _dwell.value : 0,
            onTap: switch (slide) {
              _PromoSlide(:final banner) =>
                banner.ctaUrl?.isNotEmpty == true
                    ? () => _openPromo(banner)
                    : null,
              _FeaturedSlide(:final offer) => () => _openFeatured(offer),
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) return const SizedBox.shrink();
    final count = _slides.length;

    // The banner has a fixed height, so very large type is capped here only.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 208,
              // A finger on the banner holds the current slide.
              child:
                  count == 1
                      ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        child: _slide(_page),
                      )
                      : Listener(
                        onPointerDown: (_) => _dwell.stop(),
                        onPointerUp: (_) => _play(),
                        onPointerCancel: (_) => _play(),
                        child: PageView.builder(
                          controller: _controller,
                          onPageChanged: (i) {
                            setState(() => _page = i);
                            _play(restart: true);
                          },
                          itemBuilder: (context, i) => _slide(i),
                        ),
                      ),
            ),
            if (count > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _dwell,
                    builder:
                        (context, _) => _SlideProgress(
                          count: count,
                          current: _page % count,
                          value: _still ? 1 : _dwell.value,
                        ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One bar per slide; the current one fills over its time on screen.
class _SlideProgress extends StatelessWidget {
  const _SlideProgress({
    required this.count,
    required this.current,
    required this.value,
  });

  final int count;
  final int current;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: i == current ? 36 : 14,
            height: 4,
            margin: const EdgeInsets.only(right: 6),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color:
                  i == current
                      ? AppColors.brandRed.withValues(alpha: 0.3)
                      : theme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
            child:
                i == current
                    ? FractionallySizedBox(
                      widthFactor: value,
                      heightFactor: 1,
                      child: const ColoredBox(color: AppColors.brandRed),
                    )
                    : null,
          ),
        const Spacer(),
        Text(
          '${current + 1} / $count',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// A slide drawn as a coupon: the message on a coloured panel, a perforated
/// edge, and the picture uncovered beside it. While swiping, the copy trails
/// the panel and the picture settles into place.
class _CouponSlide extends StatelessWidget {
  const _CouponSlide({
    required this.slide,
    required this.offset,
    required this.progress,
    required this.onTap,
  });

  final _HeroSlide slide;
  final double offset;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final panel =
        _parseHexColor(slide.banner.backgroundColor) ?? AppColors.brandRed;
    final textColor = _parseHexColor(slide.banner.textColor) ?? Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Semantics(
        button: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.xl),
              border: Border.all(
                color: isDark ? AppColors.dBorder : AppColors.lBorder,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.xl),
              child: LayoutBuilder(
                builder: (context, box) {
                  final panelWidth = box.maxWidth * 0.62;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        left: panelWidth - CouponPanelPainter.bite * 2,
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: ColoredBox(
                          color: Colors.white,
                          child: Transform.scale(
                            scale: 1 + 0.12 * offset.abs(),
                            child: _SlidePicture(slide, progress),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: panelWidth,
                        child: CustomPaint(
                          painter: CouponPanelPainter(panel),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Opacity(
                              opacity: (1 - offset.abs() * 1.4).clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(40 * offset, 0),
                                child: DefaultTextStyle.merge(
                                  style: TextStyle(
                                    color: textColor,
                                    height: 1.3,
                                  ),
                                  child: switch (slide) {
                                    _PromoSlide(:final banner) => _PromoCopy(
                                      banner,
                                    ),
                                    _FeaturedSlide(
                                      :final banner,
                                      :final offer,
                                    ) =>
                                      _FeaturedCopy(banner, offer),
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidePicture extends StatelessWidget {
  const _SlidePicture(this.slide, this.progress);

  final _HeroSlide slide;
  final double progress;

  @override
  Widget build(BuildContext context) {
    switch (slide) {
      case _PromoSlide(:final banner):
        final url = banner.imageUrl;
        if (url == null || url.isEmpty) return const CardsArtwork();
        return Transform.scale(
          scale: 1.08 - 0.08 * progress,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder: (_, __) => const CardsArtwork(),
            errorWidget: (_, __, ___) => const CardsArtwork(),
          ),
        );
      case _FeaturedSlide(:final offer):
        final name = Center(
          child: Text(
            offer.displayMerchant,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.lTextSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        final url = [
          offer.imageUrl,
          offer.merchantLogoUrl,
          offer.bankLogoUrl,
        ].firstWhere((u) => u != null && u.isNotEmpty, orElse: () => null);
        // Shop logos are shown whole.
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
          child:
              url == null
                  ? name
                  : CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: (_, __) => name,
                    errorWidget: (_, __, ___) => name,
                  ),
        );
    }
  }
}

/// Small label above a slide title.
class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );
}

const _titleStyle = TextStyle(
  fontWeight: FontWeight.w800,
  fontSize: 21,
  height: 1.15,
  letterSpacing: -0.3,
);

class _PromoCopy extends StatelessWidget {
  const _PromoCopy(this.banner);

  final ConsumerBanner banner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasBadge = banner.badgeText?.isNotEmpty == true;
    final cta =
        banner.ctaText?.isNotEmpty == true
            ? banner.ctaText!
            : l10n.text('bannerMore');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Text(
          banner.title.isNotEmpty ? banner.title : l10n.text('appName'),
          maxLines: hasBadge ? 2 : 3,
          overflow: TextOverflow.ellipsis,
          style: _titleStyle,
        ),
        if (hasBadge) CouponTicket(banner.badgeText!, fontSize: 14),
        if (banner.subtitle?.isNotEmpty == true)
          Flexible(
            child: Text(
              banner.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        if (banner.ctaUrl?.isNotEmpty == true) _CallToAction(cta),
      ],
    );
  }
}

/// The whole slide is tappable; this says where the tap goes.
class _CallToAction extends StatelessWidget {
  const _CallToAction(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.brandYellow,
          ),
        ),
      ),
      const Icon(
        Icons.arrow_forward_rounded,
        size: 17,
        color: AppColors.brandYellow,
      ),
    ],
  );
}

class _FeaturedCopy extends StatelessWidget {
  const _FeaturedCopy(this.banner, this.offer);

  final ConsumerBanner banner;
  final BannerFeaturedOffer offer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final discount = OfferSemantics.parseDiscount(
      offer.discountPercentage,
      evidence: offer.title,
      qualifier: offer.discountQualifier,
    );
    final benefit =
        discount == null
            ? null
            : OfferPresentation.discountText(l10n, discount);
    final title = displayOfferTitle(
      title: offer.title,
      merchantName: offer.displayMerchant,
    );
    final validTo = DateTime.tryParse(offer.validTo ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 7,
      children: [
        if (banner.title.isNotEmpty) _Eyebrow(banner.title),
        Text(
          offer.displayMerchant,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _titleStyle,
        ),
        if (benefit != null)
          CouponTicket(benefit)
        else if (title != offer.displayMerchant)
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final fact in [
              if (offer.bank.isNotEmpty)
                CanonicalBanks.nameFor(offer.bank, l10n.locale.languageCode),
              if (validTo != null)
                l10n.format('validUntilDate', {
                  'date': OfferPresentation.formatDate(validTo, l10n.locale),
                }),
            ])
              Text(
                fact,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
