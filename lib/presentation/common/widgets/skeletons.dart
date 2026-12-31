import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Placeholder shaped like an [OfferCard], shown while offers load.
class OfferCardSkeleton extends StatelessWidget {
  const OfferCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final block =
        isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant;

    Widget bar(double width, double height, [double radius = 4]) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              bar(96, 96),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(110, 12),
                    const SizedBox(height: 10),
                    bar(90, 18),
                    const SizedBox(height: 10),
                    bar(double.infinity, 12),
                    const SizedBox(height: 8),
                    bar(double.infinity, 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          bar(180, 12),
          const SizedBox(height: 16),
          bar(double.infinity, 12),
        ],
      ),
    );
  }
}

/// A few skeleton cards. Does not scroll, so it can sit anywhere, including
/// inside a sliver.
class SkeletonFeed extends StatelessWidget {
  const SkeletonFeed({
    super.key,
    this.count = 3,
    this.padding = const EdgeInsets.all(16),
  });

  final int count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final loadingLabel =
        AppLocalizations.of(context)?.text('loading') ?? 'Loading';
    final column = Padding(
      padding: padding,
      child: Column(
        children: [for (var i = 0; i < count; i++) const OfferCardSkeleton()],
      ),
    );
    return Semantics(
      label: loadingLabel,
      child:
          reduceMotion
              ? column
              : Shimmer.fromColors(
                baseColor:
                    isDark ? const Color(0xFF263033) : const Color(0xFFEDECE7),
                highlightColor:
                    isDark ? const Color(0xFF30393C) : const Color(0xFFFAFAF7),
                child: column,
              ),
    );
  }
}

/// [SkeletonFeed] for use as a screen body: clipped, never scrolls.
class SkeletonBody extends StatelessWidget {
  const SkeletonBody({super.key});

  @override
  Widget build(BuildContext context) => const ClipRect(
    child: SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: SkeletonFeed(),
    ),
  );
}

/// Mirrors the offer detail layout: hero media, merchant header, large
/// discount seal, then stacked fact sections. Replaces the bare spinner.
class OfferDetailSkeleton extends StatelessWidget {
  const OfferDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final block =
        isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final loadingLabel =
        AppLocalizations.of(context)?.text('loading') ?? 'Loading';

    Widget bar(double width, double height, [double radius = 4]) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    Widget pill(double width, double height) => bar(width, height, height / 2);

    Widget circle(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: block, shape: BoxShape.circle),
    );

    Widget section() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(112, 14, 3),
        const SizedBox(height: 10),
        Container(
          height: 68,
          width: double.infinity,
          decoration: BoxDecoration(
            color: block,
            borderRadius: BorderRadius.circular(Radii.lg),
          ),
        ),
      ],
    );

    Widget fractionBar(double widthFactor, double height) =>
        FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widthFactor,
          child: bar(double.infinity, height, 3),
        );

    Widget content() => ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: block,
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            circle(38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  fractionBar(0.7, 18),
                  const SizedBox(height: 8),
                  fractionBar(0.45, 12),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        pill(132, 32),
        const SizedBox(height: 22),
        section(),
        const SizedBox(height: 20),
        section(),
      ],
    );

    return Semantics(
      label: loadingLabel,
      child:
          reduceMotion
              ? content()
              : Shimmer.fromColors(
                baseColor:
                    isDark ? const Color(0xFF263033) : const Color(0xFFEDECE7),
                highlightColor:
                    isDark ? const Color(0xFF30393C) : const Color(0xFFFAFAF7),
                child: content(),
              ),
    );
  }
}
