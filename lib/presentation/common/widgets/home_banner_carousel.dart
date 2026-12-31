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

  final _controller = PageController(initialPage: _loopStart);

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

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) return const SizedBox.shrink();
    final count = _slides.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      // The banner has a fixed height, so very large type is capped here only.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.lg),
          child: SizedBox(
            height: 212,
            // A finger on the banner holds the current slide.
            child: Listener(
              onPointerDown: (_) => _dwell.stop(),
              onPointerUp: (_) => _play(),
              onPointerCancel: (_) => _play(),
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _controller,
                    physics:
                        count == 1
                            ? const NeverScrollableScrollPhysics()
                            : null,
                    onPageChanged: (i) {
                      setState(() => _page = i);
                      _play(restart: true);
                    },
                    itemBuilder: (context, i) {
                      final slide = _slides[i % count];
                      return AnimatedBuilder(
                        animation: Listenable.merge([_controller, _dwell]),
                        builder:
                            (context, _) => _SlideFrame(
                              banner: slide.banner,
                              imageUrl:
                                  slide is _PromoSlide
                                      ? slide.banner.imageUrl
                                      : null,
                              offset: _still ? 0 : _offset(i),
                              progress: i == _page ? _dwell.value : 0,
                              onTap: switch (slide) {
                                _PromoSlide(:final banner) =>
                                  banner.ctaUrl?.isNotEmpty == true
                                      ? () => _openPromo(banner)
                                      : null,
                                _FeaturedSlide(:final offer) =>
                                  () => _openFeatured(offer),
                              },
                              child: switch (slide) {
                                _PromoSlide(:final banner) => _PromoCopy(
                                  banner,
                                ),
                                _FeaturedSlide(:final banner, :final offer) =>
                                  _FeaturedCopy(banner, offer),
                              },
                            ),
                      );
                    },
                  ),
                  if (count > 1)
                    Positioned(
                      left: 18,
                      bottom: 14,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Row(
                            children: [
                              for (var i = 0; i < count; i++)
                                Container(
                                  width: 28,
                                  height: 3,
                                  margin: const EdgeInsets.only(right: 6),
                                  color: Colors.white38,
                                  alignment: Alignment.centerLeft,
                                  child:
                                      i == _page % count
                                          ? AnimatedBuilder(
                                            animation: _dwell,
                                            builder:
                                                (_, __) => FractionallySizedBox(
                                                  widthFactor:
                                                      _still ? 1 : _dwell.value,
                                                  heightFactor: 1,
                                                  child: const ColoredBox(
                                                    color:
                                                        AppColors.brandYellow,
                                                  ),
                                                ),
                                          )
                                          : null,
                                ),
                            ],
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
    );
  }
}

/// A slide's background (the admin's picture or colour, otherwise the brand
/// gradient) with its copy. While swiping, the picture lags and the copy leads.
class _SlideFrame extends StatelessWidget {
  const _SlideFrame({
    required this.banner,
    required this.imageUrl,
    required this.offset,
    required this.progress,
    required this.onTap,
    required this.child,
  });

  final ConsumerBanner banner;
  final String? imageUrl;
  final double offset;
  final double progress;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final customBg = _parseHexColor(banner.backgroundColor);
    final textColor = _parseHexColor(banner.textColor) ?? Colors.white;

    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: customBg,
            gradient: customBg == null ? AppColors.heroWarmGradient : null,
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null && imageUrl!.isNotEmpty) ...[
                  Transform.translate(
                    offset: Offset(-60 * offset, 0),
                    child: Transform.scale(
                      scale: 1.12 - 0.08 * progress,
                      child: CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Color(0xD9000000),
                          Color(0x80000000),
                          Color(0x1A000000),
                        ],
                      ),
                    ),
                  ),
                ],
                Opacity(
                  opacity: (1 - offset.abs() * 1.4).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(48 * offset, 0),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: textColor, height: 1.3),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small label above a slide title.
class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 8),
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: AppColors.brandYellow, width: 3)),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
    ),
  );
}

class _PromoCopy extends StatelessWidget {
  const _PromoCopy(this.banner);

  final ConsumerBanner banner;

  @override
  Widget build(BuildContext context) {
    final cta = banner.ctaText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (banner.badgeText?.isNotEmpty == true) ...[
          _Eyebrow(banner.badgeText!),
          const SizedBox(height: 8),
        ],
        Text(
          banner.title.isNotEmpty ? banner.title : 'Lanka Offers',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            height: 1.18,
          ),
        ),
        if (banner.subtitle?.isNotEmpty == true) ...[
          const SizedBox(height: 4),
          Text(
            banner.subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5),
          ),
        ],
        if (cta?.isNotEmpty == true && banner.ctaUrl?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.brandYellow,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Text(
              cta!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onYellow,
              ),
            ),
          ),
        ],
      ],
    );
  }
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
    final facts = [
      if (offer.bank.isNotEmpty)
        CanonicalBanks.nameFor(offer.bank, l10n.locale.languageCode),
      if (validTo != null)
        l10n.format('validUntilDate', {
          'date': OfferPresentation.formatDate(validTo, l10n.locale),
        }),
    ].join(' · ');
    final image = [
      offer.imageUrl,
      offer.merchantLogoUrl,
      offer.bankLogoUrl,
    ].firstWhere((u) => u != null && u.isNotEmpty, orElse: () => null);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (banner.title.isNotEmpty) ...[
                _Eyebrow(banner.title),
                const SizedBox(height: 8),
              ],
              Text(
                offer.displayMerchant,
                maxLines: benefit == null ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  height: 1.2,
                ),
              ),
              if (benefit != null)
                Text(
                  benefit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppColors.brandYellow,
                  ),
                ),
              if (title != offer.displayMerchant) ...[
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
              if (facts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  facts,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (image != null) ...[
          const SizedBox(width: 14),
          Container(
            width: 112,
            height: 112,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: CachedNetworkImage(
              imageUrl: image,
              fit: BoxFit.contain,
              errorWidget:
                  (_, __, ___) => const Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.lTextTertiary,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}
