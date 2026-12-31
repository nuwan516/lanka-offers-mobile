import 'package:flutter/material.dart';

import '../../../core/constants/banks.dart';
import '../../../core/theme/app_colors.dart';

/// Bank identification: logo mark when available, else monogram + name.
class BankBadge extends StatelessWidget {
  final String bankName;
  final String? logoUrl;
  final bool compact;
  final VoidCallback? onTap;

  const BankBadge({
    super.key,
    required this.bankName,
    this.logoUrl,
    this.compact = false,
    this.onTap,
  });

  /// Short monogram for [bank] (a code or a name).
  static String bankInitials(String bank) {
    final known = CanonicalBanks.lookup(bank);
    if (known != null) return known.short;
    final clean = bank.trim();
    if (clean.isEmpty) return 'BK';
    final words = clean.split(RegExp(r'\s+'));
    if (words.length == 1) {
      return clean.length >= 3
          ? clean.substring(0, 3).toUpperCase()
          : clean.toUpperCase();
    }
    return words.take(3).map((w) => w[0]).join().toUpperCase();
  }

  static String? localAssetFor(String bank) {
    final known = CanonicalBanks.lookup(bank);
    if (known == null) return null;
    return 'assets/banks/${known.code}.png';
  }

  static bool isUsableRemote(String? url) {
    final trimmed = url?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    if (trimmed.contains('clearbit.com')) return false;
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = Localizations.maybeLocaleOf(context)?.languageCode;
    final name = CanonicalBanks.nameFor(bankName, lang);
    final fg = isDark ? AppColors.primaryLight : AppColors.primary;
    final mark = _BankLogoMark(
      bankName: bankName,
      logoUrl: logoUrl,
      foreground: fg,
      soft:
          isDark
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.primarySoft,
    );

    // Alone, the mark can shrink to fit a chip's small avatar slot.
    final content =
        compact
            ? ExcludeSemantics(child: mark)
            : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: mark),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color:
                          isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            );

    return Semantics(
      label: name,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class _BankLogoMark extends StatelessWidget {
  const _BankLogoMark({
    required this.bankName,
    required this.logoUrl,
    required this.foreground,
    required this.soft,
  });

  final String bankName;
  final String? logoUrl;
  final Color foreground;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    final local = BankBadge.localAssetFor(bankName);
    final remoteOk = BankBadge.isUsableRemote(logoUrl);

    Widget fallback() {
      return Container(
        constraints: const BoxConstraints(minWidth: 32),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          BankBadge.bankInitials(bankName),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            color: foreground,
          ),
        ),
      );
    }

    if (remoteOk) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.network(
          logoUrl!.trim(),
          width: 24,
          height: 24,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) {
            if (local == null) return fallback();
            return Image.asset(
              local,
              width: 24,
              height: 24,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => fallback(),
            );
          },
        ),
      );
    }

    if (local != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset(
          local,
          width: 24,
          height: 24,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => fallback(),
        ),
      );
    }

    return fallback();
  }
}
