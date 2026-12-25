import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Offer media with a branded, calm fallback.
///
/// While loading: soft brand wash + spinner.
/// When missing/failed: oversized merchant monogram over a warm brand
/// gradient, plus a small "no image" tile — mirrors the web placeholder.
class OfferImage extends StatelessWidget {
  const OfferImage({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
    this.height,
    this.label,
  });

  final String? imageUrl;
  final String semanticLabel;
  final double? height;

  /// Merchant/bank name used for the branded monogram when no image exists.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final image =
        url == null || url.isEmpty
            ? _placeholder(context)
            : CachedNetworkImage(
              key: const ValueKey('offer_network_image'),
              imageUrl: url,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 150),
              placeholder: (_, __) => _placeholder(context, loading: true),
              errorWidget: (_, __, ___) => _placeholder(context),
            );

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          key: const ValueKey('offer_image_frame'),
          width: double.infinity,
          height: height,
          child: AspectRatio(aspectRatio: 16 / 9, child: image),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initial = (label ?? '').trim().isEmpty
        ? ''
        : (label!.trim())[0].toUpperCase();

    final wash = isDark
        ? const [
            Color(0xFF241A1C),
            Color(0xFF1B1B20),
            Color(0xFF23201A),
          ]
        : const [
            AppColors.brandRedSoft,
            AppColors.lSurfaceHigh,
            AppColors.brandYellowSoft,
          ];

    return Container(
      key: ValueKey(
        loading ? 'offer_image_loading' : 'offer_image_placeholder',
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: wash,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Oversized soft monogram: a branded placeholder instead of a bare
          // "no image" glyph. Decorative only.
          if (initial.isNotEmpty)
            Positioned(
              right: -6,
              bottom: -26,
              child: ExcludeSemantics(
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 120,
                    height: 1.0,
                    fontWeight: FontWeight.w900,
                    color: AppColors.brandRed.withValues(
                      alpha: isDark ? 0.24 : 0.10,
                    ),
                  ),
                ),
              ),
            ),
          Center(
            child: loading
                ? SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isDark ? AppColors.brandRedLight : AppColors.brandRed,
                  ),
                )
                : Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        (isDark ? AppColors.dSurface : Colors.white)
                            .withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          isDark ? AppColors.dBorder : AppColors.lBorder,
                      width: 1,
                    ),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    size: 22,
                    color: isDark
                        ? AppColors.brandRedLight.withValues(alpha: 0.8)
                        : AppColors.brandRed.withValues(alpha: 0.7),
                  ),
                ),
          ),
        ],
      ),
    );
  }
}
