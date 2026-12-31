import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// The same policy as the website: the summary first, then what we do not do,
/// what we may process, location and questions.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.dTextSecondary : AppColors.lTextSecondary;
    final border = isDark ? AppColors.dBorder : AppColors.lBorder;
    final body = theme.textTheme.bodyMedium?.copyWith(height: 1.5);

    Widget heading(String key) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Semantics(
        header: true,
        child: Text(
          l10n.text(key),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    Widget panel(List<(IconData, String)> rows) => Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.dSurface : AppColors.lSurface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          for (final (i, (icon, key)) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 22, color: theme.colorScheme.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.text('${key}Label'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.text(key),
                          style: body?.copyWith(color: secondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicy)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(Radii.xl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.text('privacySummaryBody'),
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.text('privacyUpdated'),
                  style: TextStyle(fontSize: 12.5, color: secondary),
                ),
              ],
            ),
          ),
          heading('privacyNotCollectTitle'),
          panel(const [
            (Icons.person_off_outlined, 'privacyNotAccounts'),
            (Icons.block, 'privacyNotProfiling'),
            (Icons.money_off, 'privacyNotSell'),
          ]),
          heading('privacyCollectTitle'),
          panel(const [
            (Icons.phone_android, 'privacyCollectLocal'),
            (Icons.notifications_none, 'privacyCollectDevice'),
            (Icons.bar_chart, 'privacyCollectAggregate'),
          ]),
          heading('privacyLocationTitle'),
          Text(l10n.text('privacyLocationBody'), style: body),
          heading('privacyContactTitle'),
          Text(l10n.text('privacyContactBody'), style: body),
        ],
      ),
    );
  }
}
