import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanka_offers/core/di/injection.dart';
import 'package:lanka_offers/core/semantics/offer_semantics.dart';
import 'package:lanka_offers/core/utils/offer_labels.dart';
import 'package:lanka_offers/domain/entities/consumer_banner.dart';
import 'package:lanka_offers/domain/entities/installment_plan.dart';
import 'package:lanka_offers/presentation/common/widgets/home_banner_carousel.dart';
import 'package:lanka_offers/presentation/common/widgets/offer_card.dart';
import 'package:lanka_offers/presentation/screens/offer_detail/offer_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

InstallmentPlan plan(int months, String description) =>
    InstallmentPlan(interestRate: 0, months: months, description: description);

void main() {
  final plans = [
    plan(12, '12 months 0% installments'),
    plan(6, '6 months 0% installments'),
    plan(25, '25 months installments'),
  ];

  group('rules', () {
    test('0% is claimed only for plans whose wording says so', () {
      expect(
        OfferSemantics.zeroInterestMonths(testOffer(installmentPlans: plans)),
        [6, 12],
      );
      expect(
        OfferSemantics.zeroInterestMonths(
          testOffer(installmentPlans: [plan(3, '10% off, 3 months')]),
        ),
        isEmpty,
      );
    });

    test('a discount is never rounded up', () {
      expect(
        OfferSemantics.percentLabel(OfferSemantics.parseDiscount('7.50')),
        '7.5%',
      );
      expect(
        OfferSemantics.percentLabel(OfferSemantics.parseDiscount('20.00')),
        '20%',
      );
    });

    test('phone numbers are read in any spacing; fragments are dropped', () {
      expect(
        OfferSemantics.phoneNumbers(
          testOffer(phone: '0773 121 165 / +94 11 287 4874 / 005 8058'),
        ),
        ['077 312 1165', '011 287 4874'],
      );
    });

    test('a title that only repeats the shop name uses the description', () {
      String title(String description) => displayOfferTitle(
        title: 'Sunimals',
        merchantName: 'SUNIMALS',
        description: description,
      );
      expect(title('20% off on the bill.'), '20% off on the bill.');
      expect(title('...'), 'Sunimals');
    });
  });

  testWidgets('the card shows minimum spend and the 0% headline', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    await configureDependencies();
    await tester.pumpWidget(
      localized(
        SingleChildScrollView(
          child: OfferCard(
            offer: testOffer(
              title: 'Easy payments',
              discountRaw: null,
              installmentPlans: plans,
              minTransaction: 10000,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('0% installments up to 12 months'), findsOneWidget);
    expect(find.textContaining('Minimum transaction LKR\u00a010,000'), findsOneWidget);
  });

  testWidgets('the detail page offers a call button for a real number', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localized(
        OfferDetailContent(
          offer: testOffer(phone: '0112818181', installmentPlans: plans),
          isSaved: false,
          onToggleSaved: () {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Call 011 281 8181'), findsOneWidget);
    expect(find.text('0% installments: 6, 12 months'), findsOneWidget);
  });

  group('banner carousel', () {
    const banners = [
      ConsumerBanner(id: 'a', title: 'First'),
      ConsumerBanner(id: 'b', title: 'Second'),
    ];

    Future<void> pump(WidgetTester tester, {bool reduced = false}) =>
        tester.pumpWidget(
          localized(
            Builder(
              builder:
                  (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: reduced),
                    child: const HomeBannerCarousel(banners: banners),
                  ),
            ),
          ),
        );

    Future<void> wait(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 6600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
    }

    testWidgets('moves on by itself, and loops', (tester) async {
      await pump(tester);
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
      await wait(tester);
      expect(find.text('Second'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      await wait(tester);
      expect(find.text('First'), findsOneWidget);
    });

    testWidgets('holds while touched', (tester) async {
      await pump(tester);
      await tester.pump();
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(HomeBannerCarousel)),
      );
      await wait(tester);
      expect(find.text('First'), findsOneWidget);
      await finger.up();
      await tester.pump();
      await wait(tester);
      expect(find.text('Second'), findsOneWidget);
    });

    testWidgets('stays put when the device asks for reduced motion', (
      tester,
    ) async {
      await pump(tester, reduced: true);
      await wait(tester);
      expect(find.text('First'), findsOneWidget);
    });
  });
}
