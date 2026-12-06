import 'package:flutter/material.dart';

import '../../../core/constants/banks.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/pressable.dart';
import 'bank_badge.dart';

/// Compact bank directory tile used on Explore → Banks.
class BankTile extends StatelessWidget {
  const BankTile({
    super.key,
    required this.bank,
    required this.count,
    required this.l10n,
    required this.onTap,
  });

  final CanonicalBank bank;

  /// Null = the API did not report a count; 0 = reported, none active.
  final int? count;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.dTextSecondary : AppColors.lTextSecondary;
    final border = isDark ? AppColors.dBorder : AppColors.lBorder;
    final none = count == 0;
    final subtitle =
        count == null
            ? null
            : none
            ? l10n.text('bankNoActive')
            : l10n.format('bankActiveOffers', {'count': count!});
    final logoAsset = BankBadge.localAssetFor(bank.code);

    return Semantics(
      button: !none,
      enabled: !none,
      label: [bank.name, if (subtitle != null) subtitle].join(', '),
      child: Pressable(
        onTap: none ? null : onTap,
        child: Container(
          decoration: BoxDecoration(
            color:
                none
                    ? (isDark ? AppColors.dBackground : AppColors.lSurfaceHigh)
                    : (isDark ? AppColors.dSurface : AppColors.lSurface),
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: border, width: 0.8),
            boxShadow: none || isDark ? null : AppColors.cardShadow,
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (logoAsset != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        logoAsset,
                        width: 36,
                        height: 28,
                        fit: BoxFit.contain,
                        errorBuilder:
                            (_, __, ___) => _ShortPill(
                              short: bank.short,
                              isDark: isDark,
                            ),
                      ),
                    )
                  else
                    _ShortPill(short: bank.short, isDark: isDark),
                  if (count != null && count! > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? AppColors.dSurfaceHigh
                                : AppColors.lSurfaceHigh,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: secondary,
                          fontFeatures: AppTextStyles.tabularFeatures,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                bank.localizedName(l10n.locale.languageCode),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  height: 1.25,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: secondary,
                    fontFeatures: AppTextStyles.tabularFeatures,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortPill extends StatelessWidget {
  const _ShortPill({required this.short, required this.isDark});

  final String short;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color:
            isDark
                ? AppColors.brandRed.withValues(alpha: 0.25)
                : AppColors.brandRedSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        short,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isDark ? AppColors.brandRedLight : AppColors.brandRed,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
