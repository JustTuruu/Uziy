import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/widgets/card_stack.dart';

const double _extent = 200;
const double _gap = 16;
const double _intro = 300;
const double _pinned = 80;
const double _viewport = 600;

/// Scroll offset at which the first card settles under the header.
const double _start = _intro;

/// An intro, a pinned header and a pile of [count] cards, in a 600pt view.
Future<ScrollController> _pump(
  WidgetTester tester, {
  int count = 6,
  ValueChanged<int>? onTap,
  CardStackAnchor? anchor,
}) async {
  tester.view.physicalSize = const Size(400, _viewport);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = ScrollController();
  addTearDown(controller.dispose);
  final stack = anchor ?? CardStackAnchor();
  await tester.pumpWidget(MaterialApp(
    home: CustomScrollView(
      controller: controller,
      physics: CardStackPhysics(anchor: stack),
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: _intro)),
        const PinnedHeaderSliver(child: SizedBox(height: _pinned)),
        SliverCardStack(
          anchor: stack,
          itemExtent: _extent,
          gap: _gap,
          pinnedExtent: _pinned,
          radius: 20,
          shade: Colors.black,
          delegate: SliverChildBuilderDelegate(
            (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: GestureDetector(
                onTap: () => onTap?.call(i),
                child: ColoredBox(
                  key: ValueKey(i),
                  color: Colors.primaries[i % Colors.primaries.length],
                  child: Text('card $i'),
                ),
              ),
            ),
            childCount: count,
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: CardStackRules.tailExtent(
                viewport: _viewport, pinned: _pinned, itemExtent: _extent),
          ),
        ),
      ],
    ),
  ));
  return controller;
}

Rect _card(WidgetTester tester, int i) =>
    tester.getRect(find.byKey(ValueKey(i), skipOffstage: false));

Future<void> _scrollTo(
    WidgetTester tester, ScrollController c, double offset) async {
  c.jumpTo(offset);
  await tester.pump();
}

void main() {
  group('CardStackRules.poseAt', () {
    test('a card on its way up is untouched and at its list position', () {
      final pose = CardStackRules.poseAt(-0.5, _extent);
      expect(pose.offset, 100);
      expect((pose.scale, pose.dim, pose.opacity), (1, 0, 1));
    });

    test('a covered card moves up by its edge, shrinks and dims', () {
      final one = CardStackRules.poseAt(1, _extent);
      final two = CardStackRules.poseAt(2, _extent);
      expect(one.offset, -CardStackRules.peek);
      expect(two.offset, -CardStackRules.edgeRoom);
      expect(one.scale, lessThan(1));
      expect(two.scale, lessThan(one.scale));
      expect(two.dim, greaterThan(one.dim));
      expect(two.opacity, 1);
    });

    test('older cards stay put and fade away', () {
      final fading = CardStackRules.poseAt(2.25, _extent);
      expect(fading.offset, -CardStackRules.edgeRoom);
      expect(fading.opacity, closeTo(0.5, 0.001));
      expect(CardStackRules.poseAt(3, _extent).hidden, isTrue);
    });
  });

  group('CardStackRules.restingCard', () {
    int? rest(double current, double natural, double velocity) =>
        CardStackRules.restingCard(
            current: current, natural: natural, velocity: velocity, count: 5);

    test('is free above the pile', () {
      expect(rest(-0.5, -0.2, 100), isNull);
      expect(rest(0.4, -1, -900), isNull);
    });
    test('goes to the nearest card without a flick', () {
      expect(rest(1.4, 1.4, 0), 1);
      expect(rest(1.6, 1.6, 0), 2);
    });
    test('a small flick reaches the next card in its direction', () {
      expect(rest(1.1, 1.2, 50), 2);
      expect(rest(1.9, 1.8, -50), 1);
    });
    test('a strong flick passes several cards, never beyond the last', () {
      expect(rest(0.2, 3.3, 3000), 3);
      expect(rest(3.2, 9, 5000), 4);
    });
    test('has nothing to rest on in an empty pile', () {
      expect(
          CardStackRules.restingCard(
              current: 1, natural: 1, velocity: 0, count: 0),
          isNull);
    });
  });

  test('the tail is never negative', () {
    expect(
        CardStackRules.tailExtent(viewport: 300, pinned: 80, itemExtent: 400),
        0);
  });

  group('SliverCardStack', () {
    testWidgets('looks like a plain list before scrolling', (tester) async {
      await _pump(tester);
      expect(_card(tester, 0).top, _intro + _pinned);
      expect(_card(tester, 1).top, _intro + _pinned + _extent);
      expect(_card(tester, 0).size, const Size(400, _extent - _gap));
    });

    testWidgets('the next card settles over the first, whose edge shows',
        (tester) async {
      final c = await _pump(tester);
      await _scrollTo(tester, c, _start);
      expect(_card(tester, 0).top, _pinned);

      await _scrollTo(tester, c, _start + _extent / 2);
      expect(_card(tester, 1).top, _pinned + _extent / 2);

      await _scrollTo(tester, c, _start + _extent);
      final under = _card(tester, 0);
      final over = _card(tester, 1);
      expect(over.top, _pinned);
      expect(under.top, _pinned - CardStackRules.peek);
      expect(under.width, lessThan(over.width));
      expect(under.center.dx, over.center.dx);
      // Nothing of it pokes out below the top card.
      expect(under.bottom, lessThan(over.bottom));
    });

    testWidgets('scrolling back up undoes the pile', (tester) async {
      final c = await _pump(tester);
      await _scrollTo(tester, c, _start + 3 * _extent);
      await _scrollTo(tester, c, 0);
      expect(_card(tester, 0),
          const Rect.fromLTWH(0, _intro + _pinned, 400, _extent - _gap));
    });

    testWidgets('the last card settles exactly at the end of the scroll',
        (tester) async {
      final c = await _pump(tester);
      await _scrollTo(tester, c, c.position.maxScrollExtent);
      expect(c.position.maxScrollExtent, _start + 5 * _extent);
      expect(_card(tester, 5).top, _pinned);
      expect(_card(tester, 4).top, _pinned - CardStackRules.peek);
    });

    testWidgets('a released scroll rests on a whole card', (tester) async {
      final c = await _pump(tester);
      await _scrollTo(tester, c, _start + 1);
      await tester.timedDrag(find.byType(CustomScrollView),
          const Offset(0, -150), const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final cards = (c.offset - _start) / _extent;
      expect(cards, closeTo(cards.roundToDouble(), 0.01));
      expect(cards.round(), greaterThanOrEqualTo(1));
    });

    testWidgets('above the pile the scroll stays where it was left',
        (tester) async {
      final c = await _pump(tester);
      final gesture =
          await tester.startGesture(tester.getCenter(find.text('card 0')));
      await gesture.moveBy(const Offset(0, -60));
      await gesture.moveBy(const Offset(0, -60));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(c.offset, inExclusiveRange(1, _start - 1));
    });

    testWidgets('taps reach the top card and the visible edge under it',
        (tester) async {
      final taps = <int>[];
      final c = await _pump(tester, onTap: taps.add);
      await _scrollTo(tester, c, _start + 2 * _extent);
      await tester.tapAt(const Offset(200, _pinned + 60));
      await tester.tapAt(const Offset(200, _pinned - 5));
      await tester.tapAt(const Offset(200, _pinned - 15));
      expect(taps, [2, 1, 0]);
    });

    testWidgets('builds only the cards near the top one', (tester) async {
      final c = await _pump(tester, count: 100);
      await _scrollTo(tester, c, _start + 50 * _extent);
      expect(find.text('card 50'), findsOneWidget);
      expect(find.text('card 40', skipOffstage: false), findsNothing);
      expect(find.text('card 60', skipOffstage: false), findsNothing);
    });

    testWidgets('covered cards are not announced', (tester) async {
      final handle = tester.ensureSemantics();
      final c = await _pump(tester);
      await _scrollTo(tester, c, _start + 2 * _extent);
      expect(find.semantics.byLabel('card 2'), findsOne);
      expect(find.semantics.byLabel('card 1'), findsNothing);
      handle.dispose();
    });

    testWidgets('the anchor knows the way back to a covered card',
        (tester) async {
      final anchor = CardStackAnchor();
      final c = await _pump(tester, anchor: anchor);
      await _scrollTo(tester, c, _start + 2 * _extent);
      expect(anchor.start, _start);
      expect(anchor.isCovered(1, c.offset), isTrue);
      expect(anchor.isCovered(2, c.offset), isFalse);
      expect(anchor.offsetOf(1), _start + _extent);
      anchor.clear();
      expect(anchor.count, 0);
    });
  });
}
