import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/banks.dart';
import '../../../core/theme/app_colors.dart';
import 'bank_badge.dart';

/// Single badge: merchant logo preferred, then bank logo / bundled mark.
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
    final code = bankCode ?? bankName;
    final merchantOk = BankBadge.isUsableRemote(merchantLogoUrl);
    final bankRemoteOk = BankBadge.isUsableRemote(bankLogoUrl);
    final localBank = BankBadge.localAssetFor(code);

    if (!merchantOk && !bankRemoteOk && localBank == null) {
      return BankBadge(bankName: code, compact: compact);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = compact ? 22.0 : 26.0;

    Widget bankFallback() =>
        BankBadge(bankName: code, logoUrl: bankLogoUrl, compact: true);

    Widget imageMark(String url, {required bool network}) {
      final mark = Container(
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
        child:
            network
                ? CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  errorWidget: (_, __, ___) => bankFallback(),
                )
                : Image.asset(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => bankFallback(),
                ),
      );
      if (compact) return mark;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: mark),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              CanonicalBanks.nameFor(
                code,
                Localizations.maybeLocaleOf(context)?.languageCode,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color:
                    isDark
                        ? AppColors.dTextSecondary
                        : AppColors.lTextSecondary,
              ),
            ),
          ),
        ],
      );
    }

    if (merchantOk) {
      return imageMark(merchantLogoUrl!.trim(), network: true);
    }
    if (bankRemoteOk) {
      return imageMark(bankLogoUrl!.trim(), network: true);
    }
    if (localBank != null) {
      return imageMark(localBank, network: false);
    }
    return bankFallback();
  }
}
