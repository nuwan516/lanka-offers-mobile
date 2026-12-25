import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/banks.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../common/widgets/bank_badge.dart';
import '../../common/widgets/brand_logo.dart';
import '../../routes/tab_navigation.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.dSurface : AppColors.lSurface;
    final border = isDark ? AppColors.dBorder : AppColors.lBorder;
    final secondary =
        isDark ? AppColors.dTextSecondary : AppColors.lTextSecondary;

    final pillars = [
      (
        icon: Icons.verified_rounded,
        color: const Color(0xFFC8102E),
        bg: isDark ? const Color(0xFF4C0519) : const Color(0xFFFFF1F2),
        title: 'Official bank sources',
        body:
            'Every offer links back to the issuing bank\'s published promotion with stated discounts and validity dates.',
      ),
      (
        icon: Icons.place_rounded,
        color: const Color(0xFF059669),
        bg: isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
        title: 'Honest location precision',
        body:
            'Map pins are placed only on confirmed branch addresses — never guessed for online or island-wide offers.',
      ),
      (
        icon: Icons.shield_rounded,
        color: const Color(0xFF0284C7),
        bg: isDark ? const Color(0xFF0C4A6E) : const Color(0xFFF0F9FF),
        title: 'Privacy-first, no account',
        body:
            'No sign-up or personal profile required. Your saved offers and card preferences stay on your device.',
      ),
      (
        icon: Icons.translate_rounded,
        color: const Color(0xFFD97706),
        bg: isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB),
        title: 'English, සිංහල & தமிழ்',
        body:
            'Switch languages anytime in Settings to browse Sri Lankan bank card deals in your preferred language.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('aboutLankaOffers'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.lg),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFC8102E),
                  Color(0xFFEA580C),
                  Color(0xFFF59E0B),
                ],
              ),
              boxShadow: AppColors.redGlowShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const BrandLogo(size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.text('appName'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'All Sri Lankan bank card offers, clearly organized in one place.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Compare active credit and debit card discounts from leading Sri Lankan banks with validity dates, verified locations, and official bank sources.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'What makes Lanka Offers different',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final p in pillars) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(Radii.lg),
                border: Border.all(color: border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(p.icon, color: p.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.body,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          Text(
            'Sri Lankan banks we track',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final bank in CanonicalBanks.all)
                ActionChip(
                  avatar: BankBadge(bankName: bank.code, compact: true),
                  label: Text(bank.short),
                  onPressed: () {
                    context.pop();
                    TabNavigation.openExplore(
                      ExploreRequest(bankCode: bank.code),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: border),
            ),
            child: Text(
              'Lanka Offers is an independent discovery platform and is not affiliated with any individual bank. Always check the issuing bank\'s official terms for minimum spend, discount caps, and eligible card tiers before redeeming.',
              style: TextStyle(fontSize: 12.5, height: 1.45, color: secondary),
            ),
          ),
          const SizedBox(height: 12),
          // Giant outlined wordmark — the Themu-style closing statement,
          // echoing the web footer. Stroke-only text reads as texture, not
          // a heading; the bottom crops so it bleeds off the page edge.
          ExcludeSemantics(
            child: ClipRect(
              child: Align(
                heightFactor: 0.78,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.text('appName').toUpperCase(),
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                      foreground:
                          Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 1.4
                            ..color = (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
