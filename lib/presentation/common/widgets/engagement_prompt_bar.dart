import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/consumer_banner.dart';
import 'engagement_bottom_sheet.dart';

/// Web-parity floating bar for server-driven engagement prompts (vote / rate /
/// submit-offer). Sits above the bottom navigation; tapping opens a sheet.
class EngagementPromptBar extends StatelessWidget {
  const EngagementPromptBar({
    super.key,
    required this.prompt,
    required this.onDismiss,
  });

  final SubmitOfferPrompt prompt;
  final VoidCallback onDismiss;

  Future<void> _openSheet(BuildContext context) async {
    await showEngagementBottomSheet(context, prompt: prompt);
    // Sheet CTA / Not now already writes cooldown; hide the bar afterward.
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

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: AppColors.brandRedDark,
          borderRadius: BorderRadius.circular(Radii.xl),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandRedDark.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.brandYellow,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: const Icon(
                Icons.thumb_up_alt_rounded,
                color: AppColors.onYellow,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: () => _openSheet(context),
                borderRadius: BorderRadius.circular(Radii.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prompt.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    if (prompt.body.isNotEmpty)
                      Text(
                        prompt.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4),
            TextButton(
              onPressed: () => _openSheet(context),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.onYellow,
                backgroundColor: AppColors.brandYellow,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
              child: Text(
                prompt.ctaText,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
            IconButton(
              tooltip: l10n.text('notNow'),
              onPressed: _dismiss,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close_rounded,
                color: Colors.white.withValues(alpha: 0.75),
                size: 18,
              ),
            ),
          ],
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (_checked || !mounted) return;
    _checked = true;
    final service = getIt<EngagementPromptService>();

    try {
      final prompt = await service.loadPromptIfDue();
      if (!mounted) return;
      if (prompt != null) {
        setState(() {
          _prompt = prompt;
          _barVisible = true;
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
