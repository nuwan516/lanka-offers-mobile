import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanka_offers/core/constants/storage_keys.dart';
import 'package:lanka_offers/core/di/injection.dart';
import 'package:lanka_offers/core/services/engagement_prompt_service.dart';
import 'package:lanka_offers/core/services/local_deals_alerts_store.dart';
import 'package:lanka_offers/data/datasources/remote/engagement_datasource.dart';
import 'package:lanka_offers/domain/entities/consumer_banner.dart';
import 'package:lanka_offers/presentation/common/widgets/engagement_prompt_bar.dart';
import 'package:lanka_offers/presentation/common/widgets/home_banner_carousel.dart';
import 'package:lanka_offers/presentation/common/widgets/seasonal_overlay.dart';
import 'package:lanka_offers/presentation/common/widgets/seasonal_particles.dart';
import 'package:lanka_offers/presentation/screens/notifications/notifications_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

class _FakeApi implements EngagementDataSource {
  final sent = <Map<String, String>>[];

  @override
  Future<bool> submitFeedback({
    required Map<String, String> answers,
    String source = 'mobile',
    String? locale,
  }) async {
    sent.add(answers);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ConsumerBanner _banner(Map<String, dynamic> json) =>
    ConsumerBanner.fromJson({'id': 'b', 'title': 'Weekend dining', ...json});

void main() {
  late SharedPreferences prefs;

  Future<void> setUpPrefs([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    prefs = await SharedPreferences.getInstance();
    await getIt.reset();
    getIt.registerSingleton(LocalDealsAlertsStore(prefs));
  }

  for (final (locale, width, scale) in const [
    (Locale('en'), 390.0, 1.0),
    (Locale('si'), 320.0, 2.0),
    (Locale('ta'), 320.0, 2.0),
  ]) {
    testWidgets('banner slides fit in ${locale.languageCode} at $width px', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        localized(
          HomeBannerCarousel(
            banners: [
              _banner({
                'bannerType': 'FEATURED_OFFERS',
                'offers': [
                  {
                    'id': 'o1',
                    'title': 'Up to 30% off at D.S. Jayasinghe Opticians',
                    'bank': 'hnb',
                    'merchant_name': 'D.S. Jayasinghe Opticians and Hearing',
                    'discount_percentage': '30',
                    'valid_to': '2027-01-31T00:00:00Z',
                  },
                ],
              }),
              _banner({
                'title': 'New Year savings on every card you carry',
                'subtitle': 'Dining, hotels and shopping from ten banks',
                'badgeText': 'Until 14 April',
                'ctaUrl': '/explore',
              }),
            ],
          ),
          locale: locale,
          textScale: scale,
          width: width,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('1 / 2'), findsOneWidget);
      if (locale.languageCode == 'en') {
        // The bank's own words decide "Up to".
        expect(find.text('Up to 30% off'), findsOneWidget);
      }
      await tester.pump(const Duration(milliseconds: 6600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('2 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the vote asks one question at a time and sends every answer', (
    tester,
  ) async {
    await setUpPrefs();
    final api = _FakeApi();
    getIt
      ..registerSingleton<EngagementDataSource>(api)
      ..registerSingleton(EngagementPromptService(prefs, api));
    var dismissed = false;
    await tester.pumpWidget(
      localized(
        EngagementPromptBar(
          prompt: SubmitOfferPrompt.fromJson(const {
            'show': true,
            'title': 'Help us improve',
            'body': '',
            'ctaText': 'Vote now',
            'cooldownDays': 7,
            'questions': [
              {
                'id': 'one',
                'type': 'single',
                'required': true,
                'prompt': 'Useful?',
                'options': [
                  {'id': 'yes', 'label': 'Yes'},
                  {'id': 'no', 'label': 'No'},
                ],
              },
              {
                'id': 'two',
                'type': 'text',
                'required': false,
                'prompt': 'Anything else?',
              },
            ],
          }),
          onDismiss: () => dismissed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vote now'));
    await tester.pumpAndSettle();
    expect(find.text('Anything else?'), findsNothing);
    await tester.tap(find.text('Yes'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 2'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'More hotels');
    await tester.pump();
    await tester.tap(find.text('Send answers'));
    await tester.pumpAndSettle();
    expect(api.sent, [
      {'one': 'yes', 'two': 'More hotels'},
    ]);
    expect(find.text('Thanks for your feedback!'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(dismissed, isTrue);
    expect(
      prefs.getString(StorageKeys.submitOfferPromptCooldownUntil),
      isNotNull,
    );
  });

  test('alerts are dated by the calendar day, not by 24 hours', () {
    final now = DateTime(2026, 12, 31, 9);
    expect(alertAge(DateTime(2026, 12, 31, 0, 5), now), AlertAge.today);
    expect(alertAge(DateTime(2026, 12, 30, 23, 55), now), AlertAge.week);
    expect(alertAge(DateTime(2026, 12, 25), now), AlertAge.week);
    expect(alertAge(DateTime(2026, 12, 24, 23, 59), now), AlertAge.earlier);
  });

  test('the first admin alert reaches a phone that has none', () async {
    await setUpPrefs();
    final store = getIt<LocalDealsAlertsStore>();
    remote(String id, Duration age) => (
      id: id,
      title: id,
      body: '',
      imageUrl: null,
      deepLink: '/offers/o1',
      sentAt: DateTime.now().subtract(age),
    );
    await store.mergeRemote([
      remote('new', Duration.zero),
      remote('stale', const Duration(days: 45)),
    ]);
    expect(store.listActive().map((n) => n.id), ['new']);
    expect(store.unreadCount(), 1);
  });

  testWidgets('a removed alert can be put back, still unread', (tester) async {
    Map<String, Object?> alert(String id, String title, Duration age) => {
      'id': id,
      'type': 'deal_alert',
      'title': title,
      'message': 'Message',
      'createdAt': DateTime.now().subtract(age).toUtc().toIso8601String(),
    };
    await setUpPrefs({
      StorageKeys.localNotifications: jsonEncode({
        'version': 1,
        'items': [
          alert('a', 'Fresh', Duration.zero),
          alert('b', 'Old', const Duration(days: 40)),
        ],
      }),
    });
    await tester.pumpWidget(localized(const NotificationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Older'), findsOneWidget);
    expect(find.text('2 new'), findsOneWidget);

    await tester.drag(find.text('Fresh'), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Fresh'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Fresh'), findsOneWidget);
    expect(find.text('2 new'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear All'));
    await tester.pumpAndSettle();
    expect(find.text('No alerts yet'), findsOneWidget);
    // The old one is past its retention, so storage has dropped it by now.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Old'), findsOneWidget);
    expect(getIt<LocalDealsAlertsStore>().unreadCount(), 2);
  });

  testWidgets('a homepage effect plays on Home only and stops when scrolled', (
    tester,
  ) async {
    Widget overlay(int tab, String scope) => localized(
      SeasonalOverlay(
        tab: tab,
        effect: SiteEffect(
          show: true,
          effectType: 'lanterns',
          intensity: 'low',
          scope: scope,
        ),
        child: ListView(children: const [SizedBox(height: 4000)]),
      ),
    );
    await tester.pumpWidget(overlay(0, 'homepage'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(overlay(1, 'homepage'));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  test('confetti opens with a burst and settles to a light fall', () {
    final scene = SeasonalScene(
      type: 'confetti',
      intensity: 'medium',
      size: const Size(390, 800),
    );
    expect(scene.count, 55);
    for (var i = 0; i < 60 * 40; i++) {
      scene.advance(1 / 60);
    }
    expect(scene.count, inInclusiveRange(14, 20));
  });
}
