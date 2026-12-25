import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/banks.dart';
import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/semantics/offer_semantics.dart';
import '../../../core/services/engagement_survey_service.dart';
import '../../../core/services/local_deals_alerts_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/pressable.dart';
import '../../../domain/entities/bank_offer.dart';
import '../../../domain/entities/bank_summary.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../common/widgets/bank_badge.dart';
import '../../common/widgets/brand_logo.dart';
import '../../common/widgets/category_badge.dart';
import '../../common/widgets/home_banner_carousel.dart';
import '../../common/widgets/seasonal_overlay.dart';
import '../../common/widgets/skeletons.dart';
import '../../common/widgets/offer_card.dart';
import '../../common/widgets/state_views.dart';
import '../../routes/tab_navigation.dart';
import 'bloc/home_bloc.dart';
import 'bloc/home_event.dart';
import 'bloc/home_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<HomeBloc>()..add(LoadHomeData()),
    child: const _HomeView(),
  );
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  bool _hasPreferences = false;
  int _unreadAlerts = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
    _prepareLocalExperience();
  }

  Future<void> _refreshUnread() async {
    final store = getIt<LocalDealsAlertsStore>();
    await store.maintain();
    if (!mounted) return;
    setState(() => _unreadAlerts = store.unreadCount());
  }

  Future<void> _prepareLocalExperience() async {
    final preferences = await getIt<UserRepository>().getPreferences();
    final saved = await getIt<UserRepository>().getSavedOffers();
    final survey = getIt<EngagementSurveyService>();
    await survey.recordAppOpen(DateTime.now());
    if (!mounted) return;
    setState(
      () =>
          _hasPreferences =
              preferences.selectedBanks.isNotEmpty ||
              preferences.cardTypes.isNotEmpty ||
              preferences.cardNetworks.isNotEmpty,
    );
    // Vote / engagement drawer is hosted in MainNavigationScreen (web parity).\n    // Home only keeps the local product survey when eligible.
    if (await survey.isEligible(savedCount: saved.length) && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showSurvey());
    }
  }

  Future<void> _showSurvey() async {
    String? response;
    final service = getIt<EngagementSurveyService>();
    final l10n = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setModalState) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.text('surveyTitle'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.text('surveyBody')),
                        const SizedBox(height: 12),
                        RadioGroup<String>(
                          groupValue: response,
                          onChanged:
                              (value) => setModalState(() => response = value),
                          child: Column(
                            children: [
                              for (final option in [
                                'surveyShops',
                                'surveyEvents',
                                'surveyBoth',
                                'surveyEnough',
                              ])
                                RadioListTile<String>(
                                  value: option,
                                  title: Text(l10n.text(option)),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed:
                              response == null
                                  ? null
                                  : () async {
                                    await service.submit(response: response!);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                          child: Text(l10n.text('submit')),
                        ),
                        TextButton(
                          onPressed: () async {
                            await service.dismiss(optOut: true);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Text(l10n.text('dontAskAgain')),
                        ),
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: BlocBuilder<HomeBloc, HomeState>(
              builder: (context, state) {
                return RefreshIndicator(
                  color: AppColors.brandRed,
                  onRefresh:
                      () async =>
                          context.read<HomeBloc>().add(RefreshHomeData()),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _Header(
                          isDark: isDark,
                          l10n: l10n,
                          unreadAlerts: _unreadAlerts,
                          onNotificationsClosed: _refreshUnread,
                          totalOffers:
                              state is HomeLoaded
                                  ? state.allOffers.length
                                  : null,
                        ),
                      ),
                      if (state is HomeLoaded)
                        ..._loadedSlivers(context, state, l10n),
                      if (state is HomeError)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: LoadFailedView(
                            onRetry:
                                () => context.read<HomeBloc>().add(
                                  LoadHomeData(),
                                ),
                          ),
                        ),
                      if (state is! HomeLoaded && state is! HomeError)
                        const SliverToBoxAdapter(child: SkeletonFeed()),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  ),
                );
              },
            ),
          ),
          const Positioned.fill(child: SeasonalOverlay()),
        ],
      ),
    );
  }

  List<Widget> _loadedSlivers(
    BuildContext context,
    HomeLoaded state,
    AppLocalizations l10n,
  ) {
    final bankCode = state.selectedBankCode;
    final live =
        state.allOffers
            .where((o) => !OfferSemantics.isExpired(o.validity))
            .where((o) {
              if (bankCode == null) return true;
              final code = (o.bankCode ?? '').toLowerCase();
              return code == bankCode.toLowerCase();
            })
            .toList();
    final highest =
        (live.where((o) => o.discount?.type == 'percentage').toList()..sort(
              (a, b) => ((b.discount!.value as num?) ?? 0).compareTo(
                (a.discount!.value as num?) ?? 0,
              ),
            ))
            .take(6)
            .toList();
    final endingSoon =
        (live.where((o) => OfferSemantics.isEndingSoon(o.validity)).toList()
              ..sort(
                (a, b) => OfferSemantics.daysLeft(
                  a.validity,
                )!.compareTo(OfferSemantics.daysLeft(b.validity)!),
              ))
            .take(4)
            .toList();
    final categories =
        state.categories
            .where((c) => c.name.toLowerCase() != 'all')
            .take(8)
            .toList();

    return [
      if (state.banners.isNotEmpty)
        SliverToBoxAdapter(child: HomeBannerCarousel(banners: state.banners)),
      if (!_hasPreferences)
        SliverToBoxAdapter(child: _PersonalizePrompt(l10n: l10n)),
      SliverToBoxAdapter(
        child: _BankFilterChips(
          banks: state.banks,
          selectedCode: state.selectedBankCode,
          onSelected:
              (code) => context.read<HomeBloc>().add(FilterHomeByBank(code)),
        ),
      ),
      if (categories.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.text('sectionCategories'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      if (live.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brandRedSoft,
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                          child: Text(
                            l10n.format('offersCount', {'count': live.length}),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandRed,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 82,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: categories.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return CategoryBadgeTile(
                          label: l10n.text('allOffers'),
                          isAll: true,
                          onTap:
                              () => TabNavigation.openExplore(
                                const ExploreRequest(),
                              ),
                        );
                      }
                      final c = categories[i - 1];
                      return CategoryBadgeTile(
                        label: c.name,
                        onTap:
                            () => TabNavigation.openExplore(
                              ExploreRequest(category: c.name),
                            ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      if (live.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 24),
            child: EmptyOffersView(),
          ),
        )
      else
        _offersSliver(l10n.text('sectionHighestDiscounts'), highest, l10n),
      if (endingSoon.isNotEmpty)
        _offersSliver(l10n.text('sectionEndingSoon'), endingSoon, l10n),
    ];
  }

  Widget _offersSliver(
    String title,
    List<BankOffer> offers,
    AppLocalizations l10n,
  ) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed:
                      () => TabNavigation.openExplore(const ExploreRequest()),
                  child: Text(l10n.seeAll),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(
            itemCount: offers.length,
            itemBuilder:
                (_, i) => OfferCard(
                  offer: offers[i],
                  contextOffers: offers,
                  initialIndex: i,
                ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.isDark,
    required this.l10n,
    required this.unreadAlerts,
    required this.onNotificationsClosed,
    this.totalOffers,
  });

  final bool isDark;
  final AppLocalizations l10n;
  final int unreadAlerts;
  final Future<void> Function() onNotificationsClosed;
  final int? totalOffers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        isDark ? AppColors.dTextPrimary : AppColors.lTextPrimary;
    final secondary =
        isDark ? AppColors.dTextSecondary : AppColors.lTextSecondary;
    final cardBorder = isDark ? AppColors.dBorder : AppColors.lBorder;
    final surfaceColor = isDark ? AppColors.dSurface : AppColors.lSurface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const BrandLogo(size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.text('appName'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: -0.3,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.notifications,
                onPressed: () async {
                  await context.push('/notifications');
                  await onNotificationsClosed();
                },
                color: AppColors.brandRed,
                icon: Badge(
                  isLabelVisible: unreadAlerts > 0,
                  label: Text(
                    unreadAlerts > 9 ? '9+' : '$unreadAlerts',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                  ),
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
              Pressable(
                onTap:
                    () => TabNavigation.openExplore(
                      const ExploreRequest(segment: ExploreSegment.nearby),
                    ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(color: cardBorder, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 14,
                        color: AppColors.brandRed,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.text('currentLocation'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Typographic hero (web redesign parity): gold-starred eyebrow and
          // an oversized display headline, the key phrase on a tilted gold
          // marker — the first thing a customer reads on launch.
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 13,
                color: AppColors.brandYellowDark,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.text('homeEyebrow'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: AppColors.brandRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.text('homeHeadlineA'),
            style: TextStyle(
              fontSize: 27,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Transform.rotate(
            angle: -0.022,
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.brandYellow,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 0,
                    offset: const Offset(2, 2.5),
                  ),
                ],
              ),
              // Long translations (Tamil/Sinhala) scale down rather than
              // overflow the marker; English renders at full size.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.text('homeHeadlineB'),
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: AppColors.onYellow,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: l10n.text('searchBankOffers'),
            child: Pressable(
              onTap: () => context.push('/search'),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: Border.all(color: cardBorder, width: 1.0),
                  borderRadius: BorderRadius.circular(Radii.pill),
                  boxShadow: isDark ? null : AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: secondary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.text('searchBankOffers'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              isDark
                                  ? AppColors.dTextTertiary
                                  : AppColors.lTextTertiary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickPill(
                  icon: Icons.near_me_outlined,
                  label: l10n.text('nearbyOffers'),
                  isDark: isDark,
                  onTap:
                      () => TabNavigation.openExplore(
                        const ExploreRequest(segment: ExploreSegment.nearby),
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickPill(
                  icon: Icons.credit_card_outlined,
                  label: l10n.text('myCards'),
                  isDark: isDark,
                  onTap: () => context.push('/preferences'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickPill(
                  icon: Icons.timer_outlined,
                  label: l10n.text('endingSoon'),
                  isDark: isDark,
                  onTap:
                      () => TabNavigation.openExplore(const ExploreRequest()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickPill(
                  icon: Icons.explore_outlined,
                  label: l10n.text('allOffers'),
                  isDark: isDark,
                  onTap:
                      () => TabNavigation.openExplore(const ExploreRequest()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.dSurface : AppColors.lSurface;
    final fg = isDark ? AppColors.dTextPrimary : AppColors.lTextPrimary;
    final border = isDark ? AppColors.dBorder : AppColors.lBorder;

    return Pressable(
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: border, width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.brandRed, size: 14),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal bank filter chips — filters home offer lists locally.
class _BankFilterChips extends StatelessWidget {
  const _BankFilterChips({
    required this.banks,
    required this.selectedCode,
    required this.onSelected,
  });

  final List<BankSummary> banks;
  final String? selectedCode;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final counts = {for (final b in banks) b.code: b.activeOfferCount};
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.text('sectionBanks'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                TextButton(
                  onPressed:
                      () => TabNavigation.openExplore(
                        const ExploreRequest(segment: ExploreSegment.banks),
                      ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(50, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.seeAll,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: CanonicalBanks.all.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                if (i == 0) {
                  final selected = selectedCode == null;
                  return FilterChip(
                    selected: selected,
                    label: Text(l10n.text('scopeAll')),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => onSelected(null),
                    selectedColor: AppColors.brandRedSoft,
                    checkmarkColor: AppColors.brandRed,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color:
                          selected
                              ? AppColors.brandRed
                              : (isDark
                                  ? AppColors.dTextPrimary
                                  : AppColors.lTextPrimary),
                    ),
                  );
                }
                final bank = CanonicalBanks.all[i - 1];
                final count = counts[bank.code];
                final none = count == 0;
                final selected =
                    selectedCode?.toLowerCase() == bank.code.toLowerCase();
                final label =
                    count == null
                        ? bank.short
                        : '${bank.short}${count > 0 ? ' · $count' : ''}';
                return FilterChip(
                  selected: selected,
                  avatar: BankBadge(bankName: bank.code, compact: true),
                  label: Text(label),
                  visualDensity: VisualDensity.compact,
                  onSelected:
                      none
                          ? null
                          : (_) => onSelected(selected ? null : bank.code),
                  selectedColor: AppColors.brandRedSoft,
                  checkmarkColor: AppColors.brandRed,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTextStyles.tabularFeatures,
                    color:
                        selected
                            ? AppColors.brandRed
                            : (none
                                ? (isDark
                                    ? AppColors.dTextTertiary
                                    : AppColors.lTextTertiary)
                                : (isDark
                                    ? AppColors.dTextPrimary
                                    : AppColors.lTextPrimary)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonalizePrompt extends StatelessWidget {
  const _PersonalizePrompt({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColors.dBorder : AppColors.lBorder;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.dSurface : AppColors.lSurface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: border, width: 1.0),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.brandYellowSoft,
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              child: const Icon(
                Icons.credit_card_rounded,
                color: AppColors.brandYellowDark,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.text('chooseBanksCards'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.text('relevantOffers'),
                    style: TextStyle(
                      height: 1.35,
                      fontSize: 12.5,
                      color:
                          isDark
                              ? AppColors.dTextSecondary
                              : AppColors.lTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
              ),
              onPressed: () => context.push('/preferences'),
              child: Text(
                l10n.text('chooseCards'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
