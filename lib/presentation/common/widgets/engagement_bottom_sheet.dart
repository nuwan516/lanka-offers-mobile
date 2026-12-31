import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/datasources/remote/engagement_datasource.dart';
import '../../../domain/entities/consumer_banner.dart';
import 'coupon.dart';

/// Asks the in-app feedback questions (never the Play Store), one at a time.
/// Closing it in any way starts the cooldown, which is stored only on-device.
Future<void> showEngagementBottomSheet(
  BuildContext context, {
  required SubmitOfferPrompt prompt,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _FeedbackSheet(prompt: prompt),
  );
  await getIt<EngagementPromptService>().markPromptShown(
    cooldownDays: prompt.cooldownDays,
  );
}

/// One tappable answer, with a tick when chosen.
class VoteOption extends StatelessWidget {
  const VoteOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shape = BorderRadius.circular(Radii.md);
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color:
                  selected ? AppColors.brandRed.withValues(alpha: 0.09) : null,
              borderRadius: shape,
              border: Border.all(
                color: selected ? AppColors.brandRed : theme.dividerColor,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.brandRed : null,
                    border: Border.all(
                      color: selected ? AppColors.brandRed : theme.dividerColor,
                      width: 1.5,
                    ),
                  ),
                  child:
                      selected
                          ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                          : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet({required this.prompt});

  final SubmitOfferPrompt prompt;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final Map<String, String> _answers = {};
  final _comment = <String, TextEditingController>{};
  Timer? _advance;

  /// Current question; one past the last is the thank-you.
  int _step = 0;
  bool _back = false;
  bool _submitting = false;
  String? _error;

  List<FeedbackQuestion> get _questions => widget.prompt.questions;

  @override
  void dispose() {
    _advance?.cancel();
    for (final c in _comment.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _goTo(int step) {
    _advance?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _back = step < _step;
      _step = step;
      _error = null;
    });
  }

  void _choose(FeedbackQuestion q, String option) {
    HapticFeedback.selectionClick();
    setState(() => _answers[q.id] = option);
    if (_step == _questions.length - 1) return;
    // Long enough to see the tick before the next question arrives.
    _advance?.cancel();
    _advance = Timer(const Duration(milliseconds: 260), () => _goTo(_step + 1));
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context)!;
    final ok = await getIt<EngagementDataSource>().submitFeedback(
      answers: Map<String, String>.from(_answers),
      source: 'mobile',
      locale: Localizations.localeOf(context).languageCode,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      _goTo(_questions.length);
    } else {
      setState(() => _error = l10n.text('feedbackError'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final done = _step >= _questions.length;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: AnimatedSize(
            duration: Duration(milliseconds: still ? 0 : 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!done) _progress(context),
                // Each question arrives from the side it is moving towards.
                TweenAnimationBuilder<double>(
                  key: ValueKey(_step),
                  tween: Tween(begin: still ? 0 : 1, end: 0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  builder:
                      (_, t, child) => Opacity(
                        opacity: 1 - t,
                        child: Transform.translate(
                          offset: Offset((_back ? -32 : 32) * t, 0),
                          child: child,
                        ),
                      ),
                  child: done ? const _Thanks() : _question(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final total = _questions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (_step > 0)
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: _submitting ? null : () => _goTo(_step - 1),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
            Expanded(
              child: Text(
                l10n.format('voteStep', {'step': _step + 1, 'total': total}),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(end: (_step + 1) / total),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          builder:
              (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                color: AppColors.brandRed,
                backgroundColor: Theme.of(context).dividerColor,
              ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _question(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final q = _questions[_step];
    final last = _step == _questions.length - 1;
    final answered = (_answers[q.id] ?? '').trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            q.prompt,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (q.type == 'text')
          TextField(
            controller: _comment.putIfAbsent(q.id, TextEditingController.new),
            maxLength: q.maxLength ?? 500,
            minLines: 4,
            maxLines: 6,
            onChanged: (v) => setState(() => _answers[q.id] = v),
            decoration: InputDecoration(
              hintText: l10n.text('feedbackCommentHint'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.md),
              ),
            ),
          )
        else
          for (final option in q.options)
            VoteOption(
              label: option.label,
              selected: _answers[q.id] == option.id,
              onTap: () => _choose(q, option.id),
            ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (last)
          FilledButton(
            onPressed:
                _submitting || (q.required && !answered) ? null : _submit,
            child: Text(l10n.text(_submitting ? 'loading' : 'voteSend')),
          )
        else if (answered || !q.required)
          OutlinedButton(
            onPressed: () => _goTo(_step + 1),
            child: Text(l10n.text(answered ? 'voteNext' : 'voteSkip')),
          ),
      ],
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, t, tick) => Transform.scale(scale: t, child: tick),
          child: const Icon(
            Icons.check_circle_outline_rounded,
            size: 64,
            color: AppColors.positive,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          l10n.text('feedbackThanks'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.text('feedbackThanksHint'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

/// Announcement for a banner with the mobile-drawer placement.
Future<void> showAnnouncementSheet(
  BuildContext context, {
  required ConsumerBanner banner,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final url = banner.ctaUrl?.trim() ?? '';
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder:
        (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.lg),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child:
                        banner.imageUrl?.isNotEmpty == true
                            ? CachedNetworkImage(
                              imageUrl: banner.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => const CardsArtwork(),
                              errorWidget: (_, __, ___) => const CardsArtwork(),
                            )
                            : const CardsArtwork(),
                  ),
                ),
                const SizedBox(height: 16),
                if (banner.badgeText?.isNotEmpty == true) ...[
                  CouponTicket(banner.badgeText!, fontSize: 14),
                  const SizedBox(height: 10),
                ],
                Text(
                  banner.title,
                  style: Theme.of(
                    sheet,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (banner.subtitle?.isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    banner.subtitle!,
                    style: Theme.of(sheet).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 18),
                if (url.isNotEmpty)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(sheet);
                        if (url.startsWith('/')) {
                          context.push(url);
                        } else {
                          getIt<EngagementPromptService>().openCta(url);
                        }
                      },
                      child: Text(
                        banner.ctaText?.isNotEmpty == true
                            ? banner.ctaText!
                            : l10n.text('bannerMore'),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheet),
                    child: Text(l10n.text('voteLater')),
                  ),
                ),
              ],
            ),
          ),
        ),
  );
}
