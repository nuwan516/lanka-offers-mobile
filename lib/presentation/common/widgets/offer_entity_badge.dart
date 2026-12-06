import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'bank_badge.dart';

/// Single badge: merchant logo preferred, then bank logo, then bank monogram.
class OfferEntityBadge extends StatelessWidget {
  const OfferEntityBadge({
    super.key,
    required this.bankName,
    this.bankCode,
    this.merchantLogoUrl,
    this.bankLogoUrl,
    this.compact = false,
  });

  final String bankName;
  final String? bankCode;
  final String? merchantLogoUrl;
  final String? bankLogoUrl;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logo = merchantLogoUrl ?? bankLogoUrl;
    if (logo == null || logo.isEmpty) {
      return BankBadge(bankName: bankCode ?? bankName, compact: compact);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = compact ? 22.0 : 26.0;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dSurface : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? AppColors.dBorder : AppColors.lBorder,
        ),
      ),
      child: CachedNetworkImage(
        imageUrl: logo,
        fit: BoxFit.contain,
        errorWidget:
            (_, __, ___) =>
                BankBadge(bankName: bankCode ?? bankName, compact: true),
      ),
    );
  }
}
