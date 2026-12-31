import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../../../../core/semantics/offer_semantics.dart';
import '../../../../domain/entities/bank_offer.dart';
import '../../../../domain/entities/location.dart';

/// Offers in one distance range, e.g. 1–5 km. [toKm] is null for the last,
/// open range; [fromKm] is null when there is no confirmed branch to measure to.
typedef DistanceGroup =
    ({double? fromKm, double? toKm, List<BankOffer> offers});

/// Splits [offers] (already nearest first) into ranges, without the empty ones.
List<DistanceGroup> groupByDistance(List<BankOffer> offers) {
  bool measured(BankOffer o) =>
      o.distanceKm != null && OfferSemantics.hasConfirmedBranch(o);
  List<BankOffer> within(double from, double to) => [
    for (final o in offers)
      if (measured(o) && o.distanceKm! >= from && o.distanceKm! < to) o,
  ];
  return [
    (fromKm: 0.0, toKm: 1.0, offers: within(0, 1)),
    (fromKm: 1.0, toKm: 5.0, offers: within(1, 5)),
    (fromKm: 5.0, toKm: 10.0, offers: within(5, 10)),
    (fromKm: 10.0, toKm: null, offers: within(10, double.infinity)),
    (
      fromKm: null,
      toKm: null,
      offers: [
        for (final o in offers)
          if (!measured(o)) o,
      ],
    ),
  ].where((g) => g.offers.isNotEmpty).toList();
}

const _distance = Distance();

double kmBetween(LatLng a, Location b) =>
    _distance.as(LengthUnit.Meter, a, LatLng(b.latitude, b.longitude)) / 1000;

/// Confirmed branches of [offer], nearest to [from] first.
List<Location> branchesFrom(LatLng from, BankOffer offer) =>
    [...OfferSemantics.confirmedBranches(offer)]
      ..sort((a, b) => kmBetween(from, a).compareTo(kmBetween(from, b)));

/// Gathers items whose screen positions are closer than [px], so pins never
/// cover each other. The first item of a group is where its pin is drawn.
List<List<T>> mergeClose<T>(
  List<T> items,
  Point<double> Function(T) position, {
  double px = 48,
}) {
  final groups = <(Point<double>, List<T>)>[];
  for (final item in items) {
    final at = position(item);
    final near = groups.where((g) => g.$1.distanceTo(at) < px).firstOrNull;
    near == null ? groups.add((at, [item])) : near.$2.add(item);
  }
  return [for (final g in groups) g.$2];
}
