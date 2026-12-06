import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/consumer_banner.dart';

/// Bottom sheet for submit-offer / announcement special cases.
/// Privacy-first: dismissal is stored only on-device.
Future<void> showEngagementBottomSheet(
  BuildContext context, {
  required SubmitOfferPrompt prompt,
}) async {
  final service = getIt<EngagementPromptService>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder:
        (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.brandYellow,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    child: const Icon(
                      Icons.thumb_up_alt_rounded,
                      color: AppColors.onYellow,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  prompt.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  prompt.body,
                  style: TextStyle(
                    height: 1.45,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.dTextSecondary
                            : AppColors.lTextSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    await service.markPromptShown(
                      cooldownDays: prompt.cooldownDays,
                    );
                    await service.openCta(prompt.ctaUrl);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(prompt.ctaText),
                ),
                TextButton(
                  onPressed: () async {
                    await service.markPromptShown(
                      cooldownDays: prompt.cooldownDays ?? 14,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(AppLocalizations.of(context)!.text('notNow')),
                ),
              ],
            ),
          ),
        ),
  );
}

/// Lightweight announcement sheet for drawer-placement banners.
Future<void> showAnnouncementSheet(
  BuildContext context, {
  required ConsumerBanner banner,
}) async {
  final service = getIt<EngagementPromptService>();
  await showModalBottomSheet<void>(
    context: context,
    builder:
        (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.brandYellow,
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: AppColors.onYellow,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        banner.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                if (banner.subtitle != null && banner.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(banner.subtitle!, style: const TextStyle(height: 1.4)),
                ],
                const SizedBox(height: 20),
                if (banner.ctaUrl != null && banner.ctaUrl!.isNotEmpty)
                  FilledButton(
                    onPressed: () async {
                      await service.openCta(banner.ctaUrl);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Text(
                      banner.ctaText?.isNotEmpty == true
                          ? banner.ctaText!
                          : 'Open',
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.text('notNow')),
                ),
              ],
            ),
          ),
        ),
  );
}
