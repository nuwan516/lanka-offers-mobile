import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/semantics/offer_semantics.dart';
import '../../../core/services/engagement_survey_service.dart';
import '../../../core/services/local_deals_alerts_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/offer_labels.dart';
import '../../../domain/entities/bank_offer.dart';
import '../../../domain/entities/location.dart';
import '../../../domain/entities/validity_period.dart';
import '../../../domain/repositories/offer_repository.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../common/widgets/discount_badge.dart';
import '../../common/widgets/offer_entity_badge.dart';
import '../../common/widgets/offer_presentation.dart';
import '../../common/widgets/offer_image.dart';
import '../../common/widgets/state_views.dart';

class OfferDetailScreen extends StatefulWidget {
  const OfferDetailScreen({
    super.key,
    required this.offerId,
    this.contextOffers,
    this.initialIndex,
  });

  final String offerId;
  final List<BankOffer>? contextOffers;
  final int? initialIndex;

  @override
  State<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends State<OfferDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  late List<BankOffer> _offers;
  bool _isLoadingSingle = false;
  bool _singleFailed = false;
  final Set<String> _savedOfferIds = {};

  /// List endpoints return summaries; terms and transaction limits only exist
  /// on the detail endpoint, so the visible page loads it on demand.
  final Map<String, BankOffer> _full = {};
  final Set<String> _fetching = {};

  @override
  void initState() {
    super.initState();
    _setUp();
  }

  void _setUp() {
    final context = widget.contextOffers;
    if (context != null && context.isNotEmpty) {
      _offers = List<BankOffer>.from(context);
      final idx =
          widget.initialIndex ??
          _offers.indexWhere((o) => o.uniqueId == widget.offerId);
      _currentIndex = idx >= 0 ? idx : 0;
      _pageController = PageController(initialPage: _currentIndex);
      _checkSavedStatus(_offers[_currentIndex].uniqueId);
      _ensureFull(_offers[_currentIndex]);
      _recordView();
    } else {
      _offers = [];
      _currentIndex = 0;
      _pageController = PageController();
      _loadSingleOffer();
    }
  }

  @override
  void didUpdateWidget(OfferDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.offerId != widget.offerId ||
        oldWidget.contextOffers != widget.contextOffers) {
      _pageController.dispose();
      _setUp();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _recordView() async {
    try {
      await getIt<EngagementSurveyService>().recordOfferViewed();
    } catch (_) {}
  }

  Future<void> _checkSavedStatus(String id) async {
    try {
      final saved = await getIt<UserRepository>().isOfferSaved(id);
      if (mounted) {
        setState(() {
          saved ? _savedOfferIds.add(id) : _savedOfferIds.remove(id);
        });
      }
    } catch (_) {}
  }

  Future<void> _ensureFull(BankOffer offer) async {
    final id = offer.uniqueId;
    if (_full.containsKey(id) || !_fetching.add(id)) return;
    try {
      final value = await getIt<OfferRepository>().getOfferById(id);
      if (mounted && value is BankOffer) setState(() => _full[id] = value);
    } catch (_) {
      // The summary stays on screen; the section that needs the detail simply
      // shows what the summary has.
    } finally {
      _fetching.remove(id);
    }
  }

  Future<void> _loadSingleOffer() async {
    setState(() {
      _isLoadingSingle = true;
      _singleFailed = false;
    });
    await _recordView();
    try {
      final saved = await getIt<UserRepository>().isOfferSaved(widget.offerId);
      final value = await getIt<OfferRepository>().getOfferById(widget.offerId);
      if (!mounted) return;
      setState(() {
        _isLoadingSingle = false;
        if (saved) _savedOfferIds.add(widget.offerId);
        if (value is BankOffer) {
          _offers = [value];
          _full[value.uniqueId] = value;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingSingle = false;
          _singleFailed = true;
        });
      }
    }
  }

  Future<void> _toggleSaved(BankOffer offer) async {
    final repo = getIt<UserRepository>();
    if (_savedOfferIds.contains(offer.uniqueId)) {
      await repo.unsaveOffer(offer.uniqueId);
      if (mounted) setState(() => _savedOfferIds.remove(offer.uniqueId));
    } else {
      await repo.saveOffer(offer.uniqueId);
      final merchant = displayMerchantName(
        merchantName: offer.merchantName,
        fallbackTitle: offer.title,
      );
      final title = displayOfferTitle(
        title: offer.title,
        description: offer.description,
        merchantName: merchant,
      );
      await getIt<LocalDealsAlertsStore>().createDealAlert(
        offerId: offer.uniqueId,
        title: 'Deal alert: $merchant',
        message: 'Saved for later — $title',
      );
      if (mounted) setState(() => _savedOfferIds.add(offer.uniqueId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (_isLoadingSingle) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.offerDetails)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_offers.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.offerDetails)),
        body:
            _singleFailed
                ? LoadFailedView(onRetry: _loadSingleOffer)
                : StateMessage(
                  icon: Icons.search_off_rounded,
                  title: l10n.text('noOffers'),
                ),
      );
    }

    final hasMultiple = _offers.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.offerDetails, style: const TextStyle(fontSize: 18)),
            if (hasMultiple)
              Text(
                l10n.format('offerPosition', {
                  'current': _currentIndex + 1,
                  'total': _offers.length,
                }),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.share,
            onPressed: () {
              final cur = _offers[_currentIndex];
              Share.share('${cur.merchantName}: ${cur.title}');
            },
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: PageView.builder(
        key: const ValueKey('offer_detail_page_view'),
        controller: _pageController,
        itemCount: _offers.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);
          _checkSavedStatus(_offers[index].uniqueId);
          _ensureFull(_offers[index]);
        },
        itemBuilder: (context, index) {
          final summary = _offers[index];
          final offer = _full[summary.uniqueId] ?? summary;
          return OfferDetailContent(
            offer: offer,
            isSaved: _savedOfferIds.contains(offer.uniqueId),
            onToggleSaved: () => _toggleSaved(offer),
          );
        },
      ),
    );
  }
}

/// The body of one offer. Every figure shown comes from the source data: the
/// discount keeps the bank's wording, spend limits keep their exact meaning,
/// and anything the source did not state is shown as not specified.
class OfferDetailContent extends StatelessWidget {
  const OfferDetailContent({
    super.key,
    required this.offer,
    required this.isSaved,
    required this.onToggleSaved,
    this.now,
  });

  final BankOffer offer;
  final bool isSaved;
  final VoidCallback onToggleSaved;

  /// Overridable for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final expired = OfferSemantics.isExpired(offer.validity, now: now);
    final validity = OfferPresentation.validity(l10n, offer.validity, now: now);
    final benefit = OfferPresentation.benefit(l10n, offer);
    final branches =
        OfferSemantics.confirmedBranches(
          offer,
        ).where(_validCoordinates).toList();
    final pinnable = branches.isNotEmpty && OfferSemantics.canShowOnMap(offer);
    final precision = offer.locationPrecision?.toUpperCase();
    // Street-level branches override a stale API AREA stamp.
    final areaOnly = branches.isNotEmpty
        ? false
        : precision == 'AREA'
            ? true
            : precision == 'BRANCH' ||
                    precision == 'ONLINE' ||
                    precision == 'NATIONWIDE'
                ? false
                : offer.locations.isNotEmpty &&
                    offer.locationScope != 'ONLINE' &&
                    offer.locationScope != 'NATIONWIDE';
    final terms = offer.generalTerms;
    final statedLimits = [
      ...OfferSemantics.minSpendStatements(terms),
      ...OfferSemantics.capStatements(terms),
    ];

    final instalments =
        OfferPresentation.zeroMonths(l10n, offer) ??
        offer.installmentPlans?.map((p) => p.description).join(', ');
    final phone = OfferSemantics.phoneNumbers(offer).firstOrNull;
    final sourceUrl = _safeUrl(offer.sourceUrl);

    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // Capped so the offer itself stays on the first screen on wide devices.
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: OfferImage(
          imageUrl: offer.featuredImage ?? offer.images.firstOrNull,
          semanticLabel:
              '${offer.merchantName.isNotEmpty ? offer.merchantName : offer.title} promotion image',
          name: displayMerchantName(
            merchantName: offer.merchantName,
            fallbackTitle: offer.title,
          ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayMerchantName(
                      merchantName: offer.merchantName,
                      fallbackTitle: offer.title,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OfferEntityBadge(
                    bankName: offer.bankName,
                    bankCode: offer.bankCode,
                    merchantLogoUrl: offer.merchantLogoUrl,
                    bankLogoUrl: offer.bankLogoUrl,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isSaved ? l10n.offerUnsaved : l10n.saveOffer,
              onPressed: onToggleSaved,
              icon: Icon(
                isSaved ? Icons.favorite : Icons.favorite_border,
                color: isSaved ? AppColors.brandRed : secondary,
              ),
            ),
          ],
        ),
        if (expired) ...[
          const SizedBox(height: 12),
          _Notice(
            icon: Icons.event_busy_outlined,
            text: l10n.text('offerExpiredNotice'),
            color: AppColors.error,
          ),
        ],
        if (benefit != null) ...[
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DiscountBadge(offer: offer, large: true),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.text('detailDiscountNote'),
            style: TextStyle(color: secondary, fontSize: 12.5, height: 1.4),
          ),
        ],
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final displayTitle = displayOfferTitle(
              title: offer.title,
              description: offer.description,
              merchantName: offer.merchantName,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  style: TextStyle(color: secondary, height: 1.4),
                ),
                if (offer.description.isNotEmpty &&
                    offer.description.trim() != displayTitle.trim()) ...[
                  const SizedBox(height: 8),
                  Text(
                    offer.description,
                    style: TextStyle(color: secondary, height: 1.45),
                  ),
                ],
              ],
            );
          },
        ),
        _Section(
          title: l10n.text('detailKeyFacts'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, value) in [
                (
                  l10n.text('detailMinTransaction'),
                  OfferPresentation.lkr(offer.minTransaction),
                ),
                (
                  l10n.text('detailMaxTransaction'),
                  OfferPresentation.lkr(offer.maxTransaction),
                ),
                (l10n.text('detailInstallments'), instalments),
                (
                  l10n.text('detailValidFrom'),
                  offer.validity.validFrom.isAtSameMomentAs(
                        ValidityPeriod.unknownStartSentinel,
                      )
                      ? null
                      : OfferPresentation.formatDate(
                        offer.validity.validFrom,
                        l10n.locale,
                      ),
                ),
              ])
                if (value != null && value.isNotEmpty) _Fact(label, value),
              _Fact(
                l10n.validUntil,
                validity.text,
                valueColor: validity.color(isDark),
              ),
              if (statedLimits.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.text('detailFromTerms'),
                  style: TextStyle(color: secondary, fontSize: 12.5),
                ),
                for (final line in statedLimits) _Bullet('“$line”'),
              ],
            ],
          ),
        ),
        if (sourceUrl != null || phone != null) const SizedBox(height: 16),
        if (sourceUrl != null)
          FilledButton.icon(
            onPressed:
                () => launchUrl(sourceUrl, mode: LaunchMode.externalApplication),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(l10n.text('detailViewSource')),
          ),
        if (phone != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed:
                () => launchUrl(
                  Uri(scheme: 'tel', path: phone.replaceAll(' ', '')),
                ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.phone_outlined, size: 18),
            label: Text(l10n.format('detailCall', {'phone': phone})),
          ),
        ],

        // Location is a primary decision field for consumers. Keep the scope
        // and verified branch names near the offer header so they are built in
        // the initial viewport; the map remains below the same section.
        _Section(
          title: l10n.text('detailWhereApplies'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _scopeLabel(l10n),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (areaOnly && branches.isEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.text('detailAreaOnly'),
                  style: TextStyle(color: secondary, height: 1.4),
                ),
              ],
              for (final loc in branches.take(8))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    loc.name.isNotEmpty
                        ? loc.name
                        : (loc.address.isNotEmpty
                            ? loc.address.split(',').first.trim()
                            : offer.merchantName),
                  ),
                  subtitle:
                      loc.address.isNotEmpty && loc.address != loc.name
                          ? Text(loc.address)
                          : null,
                  trailing: IconButton(
                    tooltip: l10n.getDirections,
                    icon: const Icon(Icons.directions_outlined),
                    onPressed: () => _openDirections(loc),
                  ),
                ),
              if (offer.merchantLocation != null &&
                  offer.merchantLocation!.trim().isNotEmpty &&
                  offer.locationScope != 'ONLINE') ...[
                const SizedBox(height: 6),
                Text(
                  offer.merchantLocation!,
                  style: TextStyle(color: secondary, height: 1.4),
                ),
              ],
              if (branches.isEmpty &&
                  !areaOnly &&
                  (offer.merchantLocation == null ||
                      offer.merchantLocation!.trim().isEmpty) &&
                  offer.locations.isNotEmpty)
                for (final loc in offer.locations.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(
                      loc.name.isNotEmpty
                          ? loc.name
                          : (loc.address.isNotEmpty
                              ? loc.address.split(',').first.trim()
                              : offer.merchantName),
                    ),
                    subtitle:
                        loc.address.isNotEmpty && loc.address != loc.name
                            ? Text(loc.address)
                            : null,
                    trailing: IconButton(
                      tooltip: l10n.getDirections,
                      icon: const Icon(Icons.directions_outlined),
                      onPressed: () => _openDirections(loc),
                    ),
                  ),
            ],
          ),
        ),

        _Section(
          title: l10n.text('detailEligibility'),
          child: _eligibility(l10n, secondary),
        ),

        if (terms.isNotEmpty)
          _Section(
            title: l10n.termsAndConditions,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final t in terms) _Bullet(t)],
            ),
          ),

        if (pinnable) ...[
          const SizedBox(height: 12),
          _OfferLocationMap(
            locations: branches,
            merchantName: offer.merchantName,
          ),
        ],

      ],
    );
  }

  Widget _eligibility(AppLocalizations l10n, Color secondary) {
    final e = offer.cardEligibility;
    final chips =
        <String>{
          if (e != null) ...e.includedCards,
          if (e != null) ...e.cardTypes,
          if (e != null) ...e.networks,
          if (e == null || e.isEmpty) ...offer.applicableCards,
        }.toList();

    if (chips.isEmpty && (e == null || e.restrictions.isEmpty)) {
      return Text(
        l10n.text('detailEligibilityUnknown'),
        style: TextStyle(color: secondary, height: 1.4),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chips.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final c in chips) Chip(label: Text(c))],
          ),
        if (e != null && e.excludedCards.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final c in e.excludedCards) _Bullet('✕ $c'),
        ],
        if (e != null) ...[for (final r in e.restrictions) _Bullet(r)],
      ],
    );
  }

  String _scopeLabel(AppLocalizations l10n) => switch (offer.locationScope) {
    'ONLINE' => l10n.text('detailScopeOnline'),
    'NATIONWIDE' => l10n.text('detailScopeNationwide'),
    'SELECTED_OUTLETS' => l10n.text('detailScopeSelected'),
    'EXPLICIT_BRANCH' || 'MULTIPLE_BRANCHES' =>
      OfferSemantics.confirmedBranches(offer).isNotEmpty
          ? l10n.text('detailScopeBranch')
          : l10n.text('detailScopeUnresolved'),
    _ => l10n.text('detailScopeUnresolved'),
  };

  static Uri? _safeUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return null;
    }
    return uri;
  }

  static bool _validCoordinates(Location location) =>
      location.latitude >= -90 &&
      location.latitude <= 90 &&
      location.longitude >= -180 &&
      location.longitude <= 180 &&
      !(location.latitude == 0 && location.longitude == 0);

  static Future<void> _openDirections(Location location) => launchUrl(
    Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}',
    ),
    mode: LaunchMode.externalApplication,
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: Theme.of(context).dividerColor),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w600,              color: valueColor,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('•  '),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: TextStyle(color: color, height: 1.35)),
        ),
      ],
    ),
  );
}

class _OfferLocationMap extends StatelessWidget {
  const _OfferLocationMap({
    required this.locations,
    required this.merchantName,
  });

  final List<Location> locations;
  final String merchantName;

  @override
  Widget build(BuildContext context) {
    final first = locations.first;
    final markers = [
      for (final loc in locations)
        Marker(
          point: LatLng(loc.latitude, loc.longitude),
          width: 36,
          height: 36,
          child: Semantics(
            label: merchantName,
            child: Icon(
              Icons.location_on,
              size: 34,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 180,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(first.latitude, first.longitude),
            initialZoom: 13,
            minZoom: 5,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.lankalk.offers',
              maxZoom: 19,
              errorTileCallback: (tile, error, stackTrace) {},
            ),
            MarkerLayer(markers: markers),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
