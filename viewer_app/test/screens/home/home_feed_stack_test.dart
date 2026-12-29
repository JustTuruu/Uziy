import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/screens/home/feed_logic.dart';
import 'package:viewer_app/screens/home/feed_widgets.dart';
import 'package:viewer_app/screens/home/home_feed_screen.dart';
import 'package:viewer_app/services/api_service.dart';
import 'package:viewer_app/services/campaign_events.dart';
import 'package:viewer_app/theme/app_theme.dart';
import 'package:viewer_app/widgets/card_stack.dart';

import '../../support/fake_api.dart';

/// Odd ids are videos, even ones surveys; texts differ in length on purpose.
Map<String, Object?> _campaign(int id) => {
      'id': id,
      'title': id.isOdd
          ? 'Кампанит $id'
          : 'Кампанит $id гэсэн нэлээд урт гарчигтай судалгаа - Дэд гарчиг',
      'videoUrl': '',
      'durationSeconds': id.isOdd ? 45 : 0,
      'hasVideo': id.isOdd,
      'rewardPerUser': 500,
      'companyName': 'MobiCom',
    };

Future<void> _pumpHome(
  WidgetTester tester, {
  int campaigns = 5,
  Size size = const Size(390, 844),
  bool reduceMotion = false,
  bool screenReader = false,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final done = <int>{};
  CampaignEvents.instance.completed.listen((e) => done.add(e.campaignId));
  FakeApi.install((call) => switch (call.path) {
        '/viewer/feed' => FakeReply(200, [
            for (var i = 1; i <= campaigns; i++)
              if (!done.contains(i)) _campaign(i),
          ]),
        '/viewer/me' => const FakeReply(200, {
            'id': 100,
            'phoneNumber': '88112233',
            'role': 'VIEWER',
            'balance': 1000,
            'isVerified': false,
            'age': 30,
          }),
        _ => const FakeReply(404),
      });
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduceMotion,
        accessibleNavigation: screenReader,
        textScaler: TextScaler.linear(textScale),
      ),
      child: app!,
    ),
    home: const Scaffold(body: HomeFeedScreen()),
  ));
  await tester.pumpAndSettle();
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(find
        .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable))
        .first)
    .position;

/// Also finds covered cards: the framework calls those offstage, because
/// their place in the list has scrolled past.
Finder _cardOf(int id) => find.descendant(
    of: find.byKey(ValueKey('campaign-$id'), skipOffstage: false),
    matching: find.byType(CampaignCard, skipOffstage: false),
    skipOffstage: false);

/// Drags up until card [id] has settled on the pile.
Future<void> _scrollToCard(WidgetTester tester, int id) async {
  for (var i = 0; i < id * 3; i++) {
    if (_cardOf(id).evaluate().isNotEmpty && _isTop(tester, id)) {
      return;
    }
    await tester.timedDrag(find.byType(CustomScrollView), const Offset(0, -220),
        const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }
  fail('card $id never reached the top');
}

double _pinLine(WidgetTester tester) => tester
    .getRect(find
        .descendant(
            of: find.byKey(const ValueKey('feed-filter-pinned')),
            matching: find.byType(SizedBox))
        .first)
    .bottom;

bool _isTop(WidgetTester tester, int id) =>
    (tester.getRect(_cardOf(id)).top - _pinLine(tester)).abs() < 1 &&
    _position(tester).pixels > 0;

void main() {
  setUp(() => ApiService.instance.setAuthToken('test-token'));
  tearDown(() => ApiService.instance.setAuthToken(null));

  testWidgets('cards settle over each other under the pinned filter',
      (tester) async {
    await _pumpHome(tester);
    expect(find.byType(SliverCardStack), findsOneWidget);

    await _scrollToCard(tester, 3);

    final top = tester.getRect(_cardOf(3));
    final under = tester.getRect(_cardOf(2));
    expect(under.top, closeTo(top.top - CardStackRules.peek, 1));
    expect(under.bottom, lessThan(top.bottom));
    // The filter is still there, clear of the covered edges.
    final chips = tester.getRect(find.byType(FeedFilterBar));
    expect(chips.top, greaterThanOrEqualTo(0));
    expect(chips.bottom, lessThan(tester.getRect(_cardOf(1)).top));
  });

  testWidgets('all cards are the same size, whatever their text',
      (tester) async {
    await _pumpHome(tester);
    expect(tester.getSize(_cardOf(1)), tester.getSize(_cardOf(2)));
  });

  testWidgets('a tap on a covered edge brings that card back', (tester) async {
    await _pumpHome(tester);
    await _scrollToCard(tester, 3);

    await tester.tapAt(tester.getRect(_cardOf(2)).topCenter +
        const Offset(0, CardStackRules.peek / 2));
    await tester.pumpAndSettle();

    expect(_isTop(tester, 2), isTrue);
  });

  testWidgets('the last card settles too and the end is announced',
      (tester) async {
    await _pumpHome(tester);
    final position = _position(tester);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(_isTop(tester, 5), isTrue);
    expect(find.text(kFeedEndNote), findsOneWidget);
  });

  testWidgets('a new filter starts from its first card', (tester) async {
    await _pumpHome(tester);
    await _scrollToCard(tester, 4);

    await tester.tap(find.text('Видео'));
    await tester.pumpAndSettle();

    expect(_isTop(tester, 1), isTrue);
    expect(_cardOf(2), findsNothing);
  });

  testWidgets('a finished card leaves the pile and the next one takes over',
      (tester) async {
    await _pumpHome(tester);
    await _scrollToCard(tester, 3);

    CampaignEvents.instance.publishCompleted(const CampaignCompleted(3));
    await tester.pumpAndSettle();

    expect(_cardOf(3), findsNothing);
    expect(_isTop(tester, 4), isTrue);
  });

  group('falls back to the plain list', () {
    Future<void> expectPlain(WidgetTester tester) async {
      expect(find.byType(SliverCardStack), findsNothing);
      expect(_cardOf(1), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testWidgets('for a single card', (tester) async {
      await _pumpHome(tester, campaigns: 1);
      await expectPlain(tester);
    });
    testWidgets('under reduce-motion', (tester) async {
      await _pumpHome(tester, reduceMotion: true);
      await expectPlain(tester);
    });
    testWidgets('with a screen reader', (tester) async {
      await _pumpHome(tester, screenReader: true);
      await expectPlain(tester);
    });
    testWidgets('when a card has no room (landscape)', (tester) async {
      await _pumpHome(tester, size: const Size(844, 390));
      expect(find.byType(SliverCardStack), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('small phone at ${scale}x text scrolls without overflow',
        (tester) async {
      await _pumpHome(tester, size: const Size(320, 640), textScale: scale);
      final position = _position(tester);
      for (var y = 0.0; y < position.maxScrollExtent; y += 150) {
        position.jumpTo(y);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
