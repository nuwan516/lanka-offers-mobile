import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanka_offers/domain/entities/location.dart';
import 'package:lanka_offers/presentation/screens/explore/cubit/nearby_cubit.dart';
import 'package:lanka_offers/presentation/screens/explore/widgets/nearby_groups.dart';
import 'package:lanka_offers/presentation/screens/explore/widgets/nearby_map.dart';
import 'package:lanka_offers/presentation/screens/privacy/privacy_screen.dart';

import '../support/fakes.dart';

Location branch(double lat, double lng) => Location(
  name: 'Shop',
  address: '12 Chatham Street, Colombo 01',
  district: 'Colombo',
  city: 'Colombo',
  latitude: lat,
  longitude: lng,
);

void main() {
  test('offers are grouped by distance; no branch means no distance group', () {
    final groups = groupByDistance([
      testOffer(id: 'a', distanceKm: 0.4, locations: [branch(6.93, 79.85)]),
      testOffer(id: 'b', distanceKm: 1, locations: [branch(6.94, 79.85)]),
      testOffer(id: 'c', distanceKm: 30, locations: [branch(7.2, 79.85)]),
      testOffer(id: 'area'),
    ]);

    expect(groups.map((g) => (g.fromKm, g.toKm)), [
      (0.0, 1.0),
      (1.0, 5.0),
      (10.0, null),
      (null, null),
    ]);
    expect(groups.last.offers.single.uniqueId, 'area');
  });

  test('pins that would cover each other are merged', () {
    final groups = mergeClose(const [
      Point(0.0, 0.0),
      Point(20.0, 0.0),
      Point(200.0, 0.0),
    ], (p) => p);
    expect(groups.map((g) => g.length), [2, 1]);
  });

  testWidgets('the map shows one count for close offers and a card to swipe', (
    tester,
  ) async {
    // Tests have no network, so every map tile fails to download.
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.library != 'image resource service') report?.call(details);
    };
    addTearDown(() => FlutterError.onError = report);
    await tester.pumpWidget(
      localized(
        Scaffold(
          body: NearbyMap(
            place: presetCities.first,
            radiusKm: 10,
            offers: [
              for (final id in ['a', 'b'])
                testOffer(
                  id: id,
                  distanceKm: 0.4,
                  locations: [branch(6.93, 79.85)],
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('2'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final cards = tester.widget<PageView>(find.byType(PageView)).controller!;
    expect(cards.page!.round(), 1);
  });

  for (final lang in ['en', 'si', 'ta']) {
    testWidgets('the privacy policy is complete in $lang', (tester) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        localized(const PrivacyScreen(), locale: Locale(lang)),
      );
      await tester.pump();

      // A missing string would show its key.
      expect(find.textContaining(RegExp('^privacy[A-Z]')), findsNothing);
      expect(find.byIcon(Icons.money_off), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
