import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/semantics/offer_semantics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/offer_labels.dart';
import '../../../../domain/entities/bank_offer.dart';
import '../../../common/widgets/discount_badge.dart';
import '../../../common/widgets/offer_image.dart';
import '../../../common/widgets/offer_presentation.dart';
import '../cubit/nearby_cubit.dart';
import 'nearby_groups.dart';

typedef _Pin = ({BankOffer offer, LatLng at});

/// Map of offers that have confirmed branch coordinates. Every pin is a
/// location the source gave; nothing is approximated or inferred. The cards
/// below follow the pins: swipe to the next offer, or press a pin to jump to it.
class NearbyMap extends StatefulWidget {
  const NearbyMap({
    super.key,
    required this.place,
    required this.radiusKm,
    required this.offers,
  });

  final NearbyPlace place;
  final double radiusKm;

  /// Nearest first.
  final List<BankOffer> offers;

  @override
  State<NearbyMap> createState() => _NearbyMapState();
}

class _NearbyMapState extends State<NearbyMap> {
  final _map = MapController();
  final _cards = PageController(viewportFraction: 0.9);
  int _index = 0;

  late final LatLng _center = LatLng(
    widget.place.latitude,
    widget.place.longitude,
  );

  /// Branches outside the radius belong to a nearby offer but are not nearby.
  late final List<_Pin> _pins = [
    for (final offer in widget.offers)
      for (final branch in branchesFrom(_center, offer))
        if (kmBetween(_center, branch) <= widget.radiusKm * 1.1)
          (offer: offer, at: LatLng(branch.latitude, branch.longitude)),
  ];

  @override
  void dispose() {
    _cards.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Swiping the cards moves the map to that offer's nearest branch.
  void _onCard(int index) {
    setState(() => _index = index);
    final pin =
        _pins
            .where((p) => identical(p.offer, widget.offers[index]))
            .firstOrNull;
    if (pin != null) {
      _map.move(pin.at, _map.camera.zoom < 14 ? 14 : _map.camera.zoom);
    }
  }

  void _onPin(List<_Pin> group) {
    final samePlace = group.every(
      (p) => const Distance().as(LengthUnit.Meter, p.at, group.first.at) < 25,
    );
    if (samePlace) {
      // Offers at one address follow each other, so the next is one swipe away.
      final index = widget.offers.indexOf(group.first.offer);
      _cards.jumpToPage(index);
      setState(() => _index = index);
      return;
    }
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final p in group) p.at],
        padding: const EdgeInsets.fromLTRB(64, 64, 64, 190),
        maxZoom: 18,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.offers.isEmpty ? null : widget.offers[_index];
    // Grows with the reader's text size, so the card text is never cut off.
    final cardHeight = 24 + MediaQuery.textScalerOf(context).scale(94);

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: [_center, for (final p in _pins) p.at],
              padding: const EdgeInsets.fromLTRB(40, 40, 40, 170),
              maxZoom: 15,
            ),
            minZoom: 6,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.lankalk.offers',
              maxZoom: 19,
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: _center,
                  width: 22,
                  height: 22,
                  child: Semantics(
                    label:
                        widget.place.name ??
                        AppLocalizations.of(
                          context,
                        )!.text('nearbyYourLocation'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.info,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            _PinLayer(pins: _pins, selected: selected, onTap: _onPin),
            Padding(
              padding: EdgeInsets.only(bottom: cardHeight + 12),
              child: const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
              ),
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          height: cardHeight,
          child: PageView.builder(
            controller: _cards,
            itemCount: widget.offers.length,
            onPageChanged: _onCard,
            itemBuilder:
                (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: _MapCard(offers: widget.offers, index: i),
                ),
          ),
        ),
      ],
    );
  }
}

/// Rebuilt with the camera, so pins split up as the reader zooms in.
class _PinLayer extends StatelessWidget {
  const _PinLayer({
    required this.pins,
    required this.selected,
    required this.onTap,
  });

  final List<_Pin> pins;
  final BankOffer? selected;
  final ValueChanged<List<_Pin>> onTap;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final groups = mergeClose(pins, (p) => camera.project(p.at));
    // The selected pin is drawn last, on top of its neighbours.
    bool active(List<_Pin> g) => g.any((p) => identical(p.offer, selected));
    groups.sort((a, b) => (active(a) ? 1 : 0) - (active(b) ? 1 : 0));

    return MarkerLayer(
      markers: [
        for (final group in groups)
          Marker(
            point: group.first.at,
            width: 64,
            height: 44,
            child: _PinView(
              offers: Set.identity()..addAll([for (final p in group) p.offer]),
              active: active(group),
              onTap: () => onTap(group),
            ),
          ),
      ],
    );
  }
}

/// One offer: a tag with its discount. Several: a circle with how many.
class _PinView extends StatelessWidget {
  const _PinView({
    required this.offers,
    required this.active,
    required this.onTap,
  });

  final Set<BankOffer> offers;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final offer = offers.first;
    final many = offers.length > 1;
    final percent = OfferSemantics.percentLabel(offer.discount);
    final text =
        many
            ? '${offers.length}'
            : percent ??
                (OfferSemantics.zeroInterestMonths(offer).isEmpty
                    ? null
                    : '0%');
    final background =
        active
            ? AppColors.brandYellow
            : many
            ? Colors.white
            : AppColors.brandRed;
    final foreground =
        active
            ? const Color(0xFF3B1D0F)
            : many
            ? AppColors.brandRed
            : Colors.white;

    return Semantics(
      button: true,
      label:
          many
              ? l10n.format('offersCount', {'count': offers.length})
              : [
                offer.merchantName,
                OfferPresentation.benefit(l10n, offer),
              ].nonNulls.join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            constraints: BoxConstraints(
              minWidth: many ? 38 : 30,
              minHeight: many ? 38 : 26,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(many ? 19 : Radii.sm),
              border: Border.all(
                color: many ? AppColors.brandRed : Colors.white,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child:
                  text == null
                      ? Icon(Icons.local_offer, size: 13, color: foreground)
                      : Text(
                        text,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: foreground,
                        ),
                      ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.offers, required this.index});

  final List<BankOffer> offers;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final offer = offers[index];
    final merchant = displayMerchantName(
      merchantName: offer.merchantName,
      fallbackTitle: offer.title,
    );
    final km = offer.distanceKm;

    return Material(
      color: isDark ? AppColors.dSurface : AppColors.lSurface,
      elevation: 3,
      shadowColor: Colors.black45,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            () => context.push(
              '/offer/${offer.uniqueId}',
              extra: {'offers': offers, 'initialIndex': index},
            ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: OfferImage(
                  imageUrl: offer.featuredImage ?? offer.images.firstOrNull,
                  semanticLabel: '$merchant promotion image',
                  name: merchant,
                  aspectRatio: 1,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      merchant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Flexible(child: DiscountBadge(offer: offer)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (km != null) OfferPresentation.distance(km),
                        offer.bankName,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            isDark
                                ? AppColors.dTextSecondary
                                : AppColors.lTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
