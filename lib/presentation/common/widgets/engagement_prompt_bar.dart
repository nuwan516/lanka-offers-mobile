import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/consumer_banner.dart';
import 'engagement_bottom_sheet.dart';

/// Small invitation to vote, above the bottom navigation. Starting opens the
/// questions in a sheet.
class EngagementPromptBar extends StatelessWidget {
  const EngagementPromptBar({
    super.key,
    required this.prompt,
    required this.onDismiss,
  });

  final SubmitOfferPrompt prompt;
  final VoidCallback onDismiss;

  Future<void> _start(BuildContext context) async {
    await showEngagementBottomSheet(context, prompt: prompt);
    onDismiss();
  }

  Future<void> _dismiss() async {
    await getIt<EngagementPromptService>().markPromptShown(
      cooldownDays: prompt.cooldownDays ?? 7,
    );
    onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: MediaQuery.disableAnimationsOf(context) ? 0 : 1,
        end: 0,
      ),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder:
          (_, t, card) => Opacity(
            opacity: 1 - t,
            child: Transform.translate(offset: Offset(0, 40 * t), child: card),
          ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? AppColors.dSurfaceHigh : AppColors.lSurface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(
            color: isDark ? AppColors.dBorder : AppColors.lBorder,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.brandYellow,
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      child: const Icon(
                        Icons.chat_outlined,
                        color: AppColors.onYellow,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prompt.title.isNotEmpty
                                ? prompt.title
                                : l10n.text('feedbackTitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            prompt.body.isNotEmpty
                                ? prompt.body
                                : l10n.text('feedbackThanksHint'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _start(context),
                        child: Text(
                          prompt.ctaText.isNotEmpty
                              ? prompt.ctaText
                              : l10n.text('feedbackCta'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _dismiss,
                      child: Text(l10n.text('voteLater')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Host that loads the vote/prompt bar (and drawer banners as fallback).
class EngagementHost extends StatefulWidget {
  const EngagementHost({super.key, required this.child});

  final Widget child;

  @override
  State<EngagementHost> createState() => _EngagementHostState();
}

class _EngagementHostState extends State<EngagementHost> {
  SubmitOfferPrompt? _prompt;
  bool _barVisible = false;
  bool _checked = false;
  Timer? _reveal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reveal?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_checked || !mounted) return;
    _checked = true;
    final service = getIt<EngagementPromptService>();

    try {
      final prompt = await service.loadPromptIfDue();
      if (!mounted) return;
      if (prompt != null && prompt.questions.isNotEmpty) {
        // People look at offers first; the invitation arrives after a while.
        _reveal = Timer(const Duration(seconds: 8), () {
          setState(() {
            _prompt = prompt;
            _barVisible = true;
          });
        });
        return;
      }

      final drawers = await service.loadDrawerBanners();
      if (!mounted || drawers.isEmpty) return;
      await showAnnouncementSheet(context, banner: drawers.first);
    } catch (_) {
      // Soft-fail: Stage 1 stays quiet if engagement API is unreachable.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_barVisible && _prompt != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: SafeArea(
              top: false,
              child: EngagementPromptBar(
                prompt: _prompt!,
                onDismiss: () {
                  if (!mounted) return;
                  setState(() => _barVisible = false);
                },
              ),
            ),
          ),
      ],
    );
  }
}
