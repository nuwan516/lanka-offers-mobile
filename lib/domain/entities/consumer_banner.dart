import 'package:equatable/equatable.dart';

/// Compact offer payload on FEATURED_OFFERS banners (snake_case from public API).
class BannerFeaturedOffer extends Equatable {
  const BannerFeaturedOffer({
    required this.id,
    required this.uniqueId,
    required this.title,
    required this.bank,
    this.category,
    this.merchantName,
    this.merchantLogoUrl,
    this.bankLogoUrl,
    this.discountPercentage,
    this.imageUrl,
    this.validFrom,
    this.validTo,
    this.discountQualifier,
  });

  final String id;
  final String uniqueId;
  final String title;
  final String bank;
  final String? category;
  final String? merchantName;
  final String? merchantLogoUrl;
  final String? bankLogoUrl;
  final String? discountPercentage;
  final String? imageUrl;
  final String? validFrom;
  final String? validTo;
  final String? discountQualifier;

  factory BannerFeaturedOffer.fromJson(Map<String, dynamic> json) =>
      BannerFeaturedOffer(
        id: json['id']?.toString() ?? '',
        uniqueId: json['unique_id']?.toString() ?? json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        bank: json['bank']?.toString() ?? '',
        category: json['category']?.toString(),
        merchantName: json['merchant_name']?.toString(),
        merchantLogoUrl: json['merchant_logo_url']?.toString(),
        bankLogoUrl: json['bank_logo_url']?.toString(),
        discountPercentage: json['discount_percentage']?.toString(),
        imageUrl: json['image_url']?.toString(),
        validFrom: json['valid_from']?.toString(),
        validTo: json['valid_to']?.toString(),
        discountQualifier: json['discount_qualifier']?.toString(),
      );

  String get displayMerchant {
    final m = merchantName?.trim();
    if (m != null && m.isNotEmpty) return m;
    final b = bank.trim();
    if (b.isNotEmpty) return b;
    return title;
  }

  @override
  List<Object?> get props => [id, uniqueId, title, bank];
}

/// Public seasonal / campaign banner from engagement API.
class ConsumerBanner extends Equatable {
  const ConsumerBanner({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.ctaText,
    this.ctaUrl,
    this.placement = 'homepage-hero',
    this.priority = 100,
    this.targetAudience,
    this.bannerType = 'PROMOTIONAL',
    this.badgeText,
    this.featuredMode,
    this.featuredLimit = 5,
    this.offers = const [],
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? ctaText;
  final String? ctaUrl;
  final String placement;
  final int priority;
  final String? targetAudience;
  final String bannerType;
  final String? badgeText;
  final String? featuredMode;
  final int featuredLimit;
  final List<BannerFeaturedOffer> offers;

  bool get isFeaturedOffers => bannerType == 'FEATURED_OFFERS';

  factory ConsumerBanner.fromJson(Map<String, dynamic> json) {
    final rawOffers = json['offers'] as List<dynamic>? ?? const [];
    return ConsumerBanner(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      imageUrl: json['imageUrl'] as String?,
      ctaText: json['ctaText'] as String?,
      ctaUrl: json['ctaUrl'] as String?,
      placement: json['placement'] as String? ?? 'homepage-hero',
      priority: (json['priority'] as num?)?.toInt() ?? 100,
      targetAudience: json['targetAudience'] as String?,
      bannerType: json['bannerType'] as String? ?? 'PROMOTIONAL',
      badgeText: json['badgeText'] as String?,
      featuredMode: json['featuredMode'] as String?,
      featuredLimit: (json['featuredLimit'] as num?)?.toInt() ?? 5,
      offers:
          rawOffers
              .whereType<Map<String, dynamic>>()
              .map(BannerFeaturedOffer.fromJson)
              .where((o) => o.id.isNotEmpty)
              .toList(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    subtitle,
    imageUrl,
    placement,
    priority,
    bannerType,
    featuredMode,
    offers,
  ];
}

/// Public submit-offer / announcement prompt payload.
class SubmitOfferPrompt extends Equatable {
  const SubmitOfferPrompt({
    required this.show,
    required this.title,
    required this.body,
    required this.ctaText,
    this.ctaUrl,
    this.cooldownDays,
  });

  final bool show;
  final String title;
  final String body;
  final String ctaText;
  final String? ctaUrl;
  final int? cooldownDays;

  factory SubmitOfferPrompt.fromJson(Map<String, dynamic> json) =>
      SubmitOfferPrompt(
        show: json['show'] as bool? ?? false,
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        ctaText: json['ctaText'] as String? ?? 'Learn more',
        ctaUrl: json['ctaUrl'] as String?,
        cooldownDays: (json['cooldownDays'] as num?)?.toInt(),
      );

  @override
  List<Object?> get props => [show, title, body, ctaText, ctaUrl, cooldownDays];
}

/// Admin-driven seasonal overlay preset from GET /api/site-effects.
class SiteEffect extends Equatable {
  const SiteEffect({
    required this.show,
    required this.effectType,
    required this.intensity,
    required this.scope,
    this.label,
  });

  static const SiteEffect hidden = SiteEffect(
    show: false,
    effectType: 'none',
    intensity: 'medium',
    scope: 'homepage',
  );

  final bool show;
  final String effectType;
  final String intensity;
  final String scope;
  final String? label;

  bool get shouldRender =>
      show &&
      effectType != 'none' &&
      (scope == 'homepage' || scope == 'sitewide');

  factory SiteEffect.fromJson(Map<String, dynamic> json) => SiteEffect(
    show: json['show'] as bool? ?? false,
    effectType: json['effectType'] as String? ?? 'none',
    intensity: json['intensity'] as String? ?? 'medium',
    scope: json['scope'] as String? ?? 'homepage',
    label: json['label'] as String?,
  );

  @override
  List<Object?> get props => [show, effectType, intensity, scope, label];
}
