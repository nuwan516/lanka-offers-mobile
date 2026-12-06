import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/datasources/remote/engagement_datasource.dart';
import '../../../domain/entities/consumer_banner.dart';

/// Bottom sheet for in-app feedback questions (not Play Store).
/// Privacy-first: dismissal is stored only on-device.
Future<void> showEngagementBottomSheet(
  BuildContext context, {
  required SubmitOfferPrompt prompt,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder:
        (context) => _FeedbackSheet(
          prompt: prompt,
        ),
  );
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet({required this.prompt});

  final SubmitOfferPrompt prompt;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final Map<String, String> _answers = {};
  bool _submitting = false;
  bool _done = false;
  String? _error;

  SubmitOfferPrompt get prompt => widget.prompt;

  bool get _requiredOk {
    final questions = prompt.questions;
    if (questions.isEmpty) return true;
    return questions
        .where((q) => q.required)
        .every((q) => (_answers[q.id] ?? '').trim().isNotEmpty);
  }

  Future<void> _dismiss({bool markCooldown = true}) async {
    final service = getIt<EngagementPromptService>();
    if (markCooldown) {
      await service.markPromptShown(
        cooldownDays: prompt.cooldownDays ?? 14,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _submit() async {
    if (!_requiredOk || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final ok = await getIt<EngagementDataSource>().submitFeedback(
      answers: Map<String, String>.from(_answers),
      source: 'mobile',
      locale: locale,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _submitting = false;
        _error = l10n.text('feedbackError');
      });
      return;
    }
    await getIt<EngagementPromptService>().markPromptShown(
      cooldownDays: prompt.cooldownDays ?? 14,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final title =
        prompt.title.isNotEmpty ? prompt.title : l10n.text('feedbackTitle');
    final body =
        prompt.body.isNotEmpty ? prompt.body : l10n.text('feedbackHint');
    final cta =
        prompt.ctaText.isNotEmpty ? prompt.ctaText : l10n.text('feedbackCta');

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottomInset),
        child: SingleChildScrollView(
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
                    Icons.rate_review_rounded,
                    color: AppColors.onYellow,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  body,
                  style: TextStyle(
                    height: 1.45,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.dTextSecondary
                            : AppColors.lTextSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (_done) ...[
                Text(
                  l10n.text('feedbackThanks'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.text('feedbackThanksHint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.4,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.dTextSecondary
                            : AppColors.lTextSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => _dismiss(markCooldown: false),
                  child: Text(l10n.text('notNow')),
                ),
              ] else ...[
                for (final q in prompt.questions) ...[
                  Text(
                    q.required ? '${q.prompt} *' : q.prompt,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (q.type == 'text')
                    TextField(
                      maxLength: q.maxLength ?? 500,
                      maxLines: 3,
                      onChanged: (v) => setState(() => _answers[q.id] = v),
                      decoration: InputDecoration(
                        hintText: l10n.text('feedbackCommentHint'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.md),
                        ),
                      ),
                    )
                  else
                    ...q.options.map((opt) {
                      final selected = _answers[q.id] == opt.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color:
                              selected
                                  ? AppColors.brandYellow.withValues(alpha: 0.35)
                                  : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(Radii.md),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(Radii.md),
                            onTap:
                                () => setState(() => _answers[q.id] = opt.id),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Radii.md),
                                border: Border.all(
                                  color:
                                      selected
                                          ? AppColors.brandRedDark
                                          : Theme.of(context).dividerColor,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                opt.label,
                                style: TextStyle(
                                  fontWeight:
                                      selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                ],
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton(
                  onPressed:
                      _requiredOk && !_submitting ? () => _submit() : null,
                  child: Text(
                    _submitting ? l10n.loading : cta,
                  ),
                ),
                TextButton(
                  onPressed: _submitting ? null : () => _dismiss(),
                  child: Text(l10n.text('notNow')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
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
