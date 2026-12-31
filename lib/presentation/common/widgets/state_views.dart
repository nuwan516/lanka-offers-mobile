import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Visual tone of [StateMessage]: warm brand wash for empty states, quiet
/// error tones for failures. Mirrors the web EmptyState / ErrorState pair.
enum StateTone { brand, error }

/// Quiet, centred message used for empty and failed states.
///
/// Brand-gradient icon tile, soft radial wash, dashed (brand) or solid
/// (error) panel border, and a pill action button.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? hint;
  final String? actionLabel;
  final VoidCallback? onAction;
  final StateTone tone;

  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.hint,
    this.actionLabel,
    this.onAction,
    this.tone = StateTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isError = tone == StateTone.error;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final accent = isError
        ? (isDark ? AppColors.negative : AppColors.negative)
        : AppColors.brandRed;
    final tileFrom = isError
        ? AppColors.negative.withValues(alpha: 0.12)
        : AppColors.brandRedSoft;
    final tileTo = isError
        ? AppColors.negative.withValues(alpha: 0.05)
        : AppColors.brandYellowSoft;
    final wash = isError
        ? AppColors.negative.withValues(alpha: isDark ? 0.14 : 0.10)
        : AppColors.brandRedSoft.withValues(alpha: isDark ? 0.12 : 0.85);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Semantics(
          liveRegion: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.xl),
            child: Stack(
              children: [
                // Soft radial wash so the panel feels intentional, not like
                // an error. Decorative only.
                Positioned(
                  top: -110,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 270,
                        height: 270,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [wash, wash.withValues(alpha: 0.0)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 40,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (isDark
                                ? AppColors.darkSurfaceVariant
                                : AppColors.surfaceVariant)
                            .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(Radii.xl),
                    border: Border.all(
                      color: isError
                          ? AppColors.negative.withValues(alpha: 0.25)
                          : (isDark
                                ? AppColors.darkBorder
                                : AppColors.border),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon on a slightly rotated brand-gradient tile.
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: Transform.rotate(
                                angle: isError ? -0.05 : 0.05,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [tileFrom, tileTo],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: isError
                                          ? AppColors.negative.withValues(
                                              alpha: 0.2,
                                            )
                                          : (isDark
                                              ? AppColors.darkBorder
                                              : AppColors.border),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Icon(icon, size: 27, color: accent),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: Text(
                            hint!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: secondary, height: 1.4),
                          ),
                        ),
                      ],
                      if (actionLabel != null && onAction != null) ...[
                        const SizedBox(height: 18),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: accent.withValues(alpha: 0.45),
                            ),
                            foregroundColor: accent,
                          ),
                          onPressed: onAction,
                          child: Text(actionLabel!),
                        ),
                      ],
                    ],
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

class EmptyOffersView extends StatelessWidget {
  final VoidCallback? onClear;
  final String? title;
  final String? hint;

  const EmptyOffersView({super.key, this.onClear, this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StateMessage(
      icon: Icons.search_off_rounded,
      title: title ?? l10n.text('emptyOffersTitle'),
      hint: hint ?? l10n.text('emptyOffersHint'),
      actionLabel: onClear == null ? null : l10n.text('clearFilters'),
      onAction: onClear,
    );
  }
}

class LoadFailedView extends StatelessWidget {
  final VoidCallback? onRetry;

  const LoadFailedView({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StateMessage(
      icon: Icons.cloud_off_rounded,
      tone: StateTone.error,
      title: l10n.text('errorLoadTitle'),
      hint: l10n.text('errorLoadHint'),
      actionLabel: onRetry == null ? null : l10n.retry,
      onAction: onRetry,
    );
  }
}
