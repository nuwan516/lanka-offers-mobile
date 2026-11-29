import 'package:equatable/equatable.dart';

/// Public seasonal / campaign banner from engagement API or Remote Config.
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

  factory ConsumerBanner.fromJson(Map<String, dynamic> json) => ConsumerBanner(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String?,
    imageUrl: json['imageUrl'] as String?,
    ctaText: json['ctaText'] as String?,
    ctaUrl: json['ctaUrl'] as String?,
    placement: json['placement'] as String? ?? 'homepage-hero',
    priority: (json['priority'] as num?)?.toInt() ?? 100,
    targetAudience: json['targetAudience'] as String?,
  );

  @override
  List<Object?> get props => [id, title, subtitle, imageUrl, placement, priority];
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
