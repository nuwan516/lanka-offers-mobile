import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/pressable.dart';
import '../../../domain/entities/consumer_banner.dart';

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
  const _HeroSlide();
}

class _PromoSlide extends _HeroSlide {
  const _PromoSlide(this.banner);
  final ConsumerBanner banner;
}

class _FeaturedSlide extends _HeroSlide {
  const _FeaturedSlide(this.banner, this.offer);
  final ConsumerBanner banner;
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

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  final _controller = PageController();
  int _page = 0;
  Timer? _auto;
  late List<_HeroSlide> _slides;

  @override
  void initState() {
    super.initState();
    _slides = _buildHeroSlides(widget.banners);
    _restartAuto();
  }

  @override
  void didUpdateWidget(covariant HomeBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners != widget.banners) {
      _slides = _buildHeroSlides(widget.banners);
      _page = 0;
      _restartAuto();
    }
  }

  void _restartAuto() {
    _auto?.cancel();
    if (_slides.length <= 1) return;
    _auto = Timer.periodic(const Duration(milliseconds: 5500), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_page + 1) % _slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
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

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          SizedBox(
            height: 188,
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) {
                final slide = _slides[i];
                return switch (slide) {
                  _PromoSlide(:final banner) => _PromoCard(
                    banner: banner,
                    onTap: () => _openPromo(banner),
                  ),
                  _FeaturedSlide(:final banner, :final offer) => _FeaturedCard(
                    banner: banner,
                    offer: offer,
                    onTap: () => _openFeatured(offer),
                  ),
                };
              },
            ),
          ),
          if (_slides.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color:
                          i == _page
                              ? AppColors.brandRed
                              : (isDark
                                  ? AppColors.dBorder
                                  : AppColors.lBorder),
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.banner, required this.onTap});

  final ConsumerBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badge =
        banner.badgeText?.isNotEmpty == true
            ? banner.badgeText!
            : (banner.ctaText?.isNotEmpty == true ? banner.ctaText! : 'Featured');
    final hasImage = banner.imageUrl != null && banner.imageUrl!.isNotEmpty;
    final customBg = _parseHexColor(banner.backgroundColor);
    final textColor = _parseHexColor(banner.textColor) ?? Colors.white;

    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.lg),
          color: customBg,
          gradient: customBg == null ? AppColors.heroWarmGradient : null,
          boxShadow: AppColors.redGlowShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const _AtmosphereGlow(),
            if (hasImage) ...[
              CachedNetworkImage(
                imageUrl: banner.imageUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.78),
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.18),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Chip(label: badge),
                  const Spacer(),
                  Text(
                    banner.title.isNotEmpty ? banner.title : 'Lanka Offers',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      height: 1.18,
                    ),
                  ),
                  if (banner.subtitle != null && banner.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      banner.subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.9),
                        fontSize: 13.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.banner,
    required this.offer,
    required this.onTap,
  });

  final ConsumerBanner banner;
  final BannerFeaturedOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final discount = offer.discountPercentage;
    final badge =
        banner.badgeText?.isNotEmpty == true
            ? banner.badgeText!
            : (discount != null && discount.isNotEmpty
                ? '$discount%'
                : (banner.ctaText?.isNotEmpty == true
                    ? banner.ctaText!
                    : 'Deal'));
    final image = offer.imageUrl;
    final logo = offer.merchantLogoUrl ?? offer.bankLogoUrl;
    final title =
        offer.title.trim().isNotEmpty ? offer.title.trim() : banner.title;
    final customBg = _parseHexColor(banner.backgroundColor);
    final textColor = _parseHexColor(banner.textColor) ?? Colors.white;

    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.lg),
          color: customBg,
          gradient: customBg == null ? AppColors.heroWarmGradient : null,
          boxShadow: AppColors.redGlowShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const _AtmosphereGlow(),
            if (image != null && image.isNotEmpty) ...[
              CachedNetworkImage(
                imageUrl: image,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      (customBg ?? AppColors.brandRed).withValues(alpha: 0.9),
                      (customBg ?? AppColors.brandRedDark).withValues(alpha: 0.6),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Chip(
                          label:
                              banner.title.isNotEmpty
                                  ? banner.title
                                  : 'Featured',
                        ),
                        const Spacer(),
                        Text(
                          offer.displayMerchant,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor.withValues(alpha: 0.92),
                            fontSize: 13.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _FeaturedVisual(imageUrl: image, logoUrl: logo, badge: badge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedVisual extends StatelessWidget {
  const _FeaturedVisual({
    required this.imageUrl,
    required this.logoUrl,
    required this.badge,
  });

  final String? imageUrl;
  final String? logoUrl;
  final String badge;

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 78,
          height: 78,
          child: CachedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => _BadgeCircle(badge: badge),
          ),
        ),
      );
    }
    if (logoUrl != null && logoUrl!.isNotEmpty) {
      return Container(
        width: 78,
        height: 78,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: CachedNetworkImage(
          imageUrl: logoUrl!,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) => _BadgeCircle(badge: badge),
        ),
      );
    }
    return _BadgeCircle(badge: badge);
  }
}

class _BadgeCircle extends StatelessWidget {
  const _BadgeCircle({required this.badge});
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppColors.goldBadgeGradient,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 3),
        boxShadow: AppColors.yellowGlowShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text(
          badge,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: AppColors.onYellow,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: AppColors.goldBadgeGradient,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.onYellow,
        ),
      ),
    );
  }
}

/// Soft radial glows that give the hero banner depth, matching the web
/// BannerAtmosphere treatment.
class _AtmosphereGlow extends StatelessWidget {
  const _AtmosphereGlow();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          top: -70,
          right: -30,
          child: _GlowBlob(color: Color(0x44FCD34D), size: 190),
        ),
        Positioned(
          bottom: -80,
          left: -40,
          child: _GlowBlob(color: Color(0x4488001F), size: 210),
        ),
      ],
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
