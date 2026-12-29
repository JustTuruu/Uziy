import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Where and how one card of a [SliverCardStack] is drawn.
@immutable
class CardPose {
  const CardPose({
    required this.offset,
    required this.scale,
    required this.dim,
    required this.opacity,
  });

  /// Distance of the card's top from the pin line (negative = above it).
  final double offset;
  final double scale;

  /// Strength of the shade over a covered card, 0..1.
  final double dim;
  final double opacity;

  bool get hidden => opacity <= 0;
}

/// The rules of the stack, free of any rendering.
///
/// A card's *depth* says how covered it is: 0 = resting at the pin line with
/// nothing over it, 1 = one card fully over it, negative = still on its way
/// up from below.
abstract final class CardStackRules {
  /// How much of a covered card's top edge stays in sight.
  static const double peek = 10;

  /// Covered cards whose edge stays visible; older ones fade away, so a
  /// long feed never crowds the top of the screen.
  static const int visibleEdges = 2;

  /// Space above the pin line that the edges need.
  static const double edgeRoom = peek * visibleEdges;

  static const double _shrinkPerCard = 0.05;
  static const double _dimPerCard = 0.22;

  /// How fast a card older than [visibleEdges] fades (gone after half a card).
  static const double _fadeRate = 2;

  static CardPose poseAt(double depth, double itemExtent) {
    if (depth <= 0) {
      return CardPose(
          offset: -depth * itemExtent, scale: 1, dim: 0, opacity: 1);
    }
    final settled = math.min(depth, visibleEdges.toDouble());
    return CardPose(
      offset: -settled * peek,
      scale: 1 - settled * _shrinkPerCard,
      dim: settled * _dimPerCard,
      opacity: (1 - (depth - settled) * _fadeRate).clamp(0.0, 1.0),
    );
  }

  /// The card a released scroll should rest on, or null when the scroll
  /// ends above the stack and should stay free.
  ///
  /// [current] and [natural] are positions in cards (0 = first card at the
  /// pin line): where the finger let go and where the scroll would end by
  /// itself. A flick always reaches at least the next card in its direction.
  static int? restingCard({
    required double current,
    required double natural,
    required double velocity,
    required int count,
  }) {
    if (count == 0 || natural <= 0) return null;
    var target = natural.round();
    if (velocity > 0) target = math.max(target, current.ceil());
    if (velocity < 0) target = math.min(target, current.floor());
    return target.clamp(0, count - 1);
  }

  /// Empty scroll room after the last card, so that it too can reach the
  /// pin line.
  static double tailExtent({
    required double viewport,
    required double pinned,
    required double itemExtent,
  }) =>
      math.max(0, viewport - pinned - itemExtent);
}

/// Where the stack sits in its scroll view. [SliverCardStack] writes it
/// during layout; [CardStackPhysics] and tap handlers read it.
class CardStackAnchor {
  double _start = 0;
  double _itemExtent = 0;
  int _count = 0;

  /// Scroll offset at which the first card reaches the pin line.
  double get start => _start;
  int get count => _count;

  void _set(
      {required double start, required double itemExtent, required int count}) {
    _start = start;
    _itemExtent = itemExtent;
    _count = count;
  }

  /// No stack on screen: scrolling is free again.
  void clear() => _count = 0;

  /// [pixels] measured in cards from the first one.
  double cardsAt(double pixels) =>
      _itemExtent == 0 ? 0 : (pixels - _start) / _itemExtent;

  double offsetOf(int index) => _start + index * _itemExtent;

  /// Whether card [index] is mostly under a later one at [pixels].
  bool isCovered(int index, double pixels) => cardsAt(pixels) - index > 0.5;
}

/// Lets a released scroll come to rest on a whole card, never half way
/// through a stacking. Above the stack it scrolls freely.
class CardStackPhysics extends ScrollPhysics {
  const CardStackPhysics({required this.anchor, super.parent});

  final CardStackAnchor anchor;

  @override
  CardStackPhysics applyTo(ScrollPhysics? ancestor) =>
      CardStackPhysics(anchor: anchor, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position, double velocity) {
    final free = super.createBallisticSimulation(position, velocity);
    if (anchor.count == 0 || position.outOfRange) return free;

    final card = CardStackRules.restingCard(
      current: anchor.cardsAt(position.pixels),
      natural: anchor.cardsAt(free?.x(double.infinity) ?? position.pixels),
      velocity: velocity,
      count: anchor.count,
    );
    if (card == null) return free;

    final target = anchor
        .offsetOf(card)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    final tolerance = toleranceFor(position);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity,
        tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// A list whose cards pile up while scrolling: each new card comes from
/// below and settles over the previous one, which shrinks a little and
/// leaves only its top edge in sight.
///
/// Cards settle at the bottom edge of the pinned header before this sliver
/// ([pinnedExtent] tall), which must leave [CardStackRules.edgeRoom] free at
/// its bottom for the edges. Every item is [itemExtent] tall including the
/// [gap] under the card. Items are built lazily, like in a normal list.
class SliverCardStack extends SliverMultiBoxAdaptorWidget {
  const SliverCardStack({
    super.key,
    required super.delegate,
    required this.anchor,
    required this.itemExtent,
    required this.gap,
    required this.pinnedExtent,
    required this.radius,
    required this.shade,
  });

  final CardStackAnchor anchor;
  final double itemExtent;
  final double gap;
  final double pinnedExtent;

  /// Corner radius of the cards; the shade follows it.
  final double radius;

  /// Colour laid over covered cards.
  final Color shade;

  @override
  RenderSliverCardStack createRenderObject(BuildContext context) =>
      RenderSliverCardStack(
        childManager: context as SliverMultiBoxAdaptorElement,
        anchor: anchor,
        itemExtent: itemExtent,
        gap: gap,
        pinnedExtent: pinnedExtent,
        radius: radius,
        shade: shade,
      );

  @override
  void updateRenderObject(
      BuildContext context, RenderSliverCardStack renderObject) {
    renderObject
      ..anchor = anchor
      ..itemExtent = itemExtent
      ..gap = gap
      ..pinnedExtent = pinnedExtent
      ..radius = radius
      ..shade = shade;
  }
}

/// Lays children out like a fixed-extent list and only paints (and hit
/// tests) them at their [CardPose].
class RenderSliverCardStack extends RenderSliverFixedExtentBoxAdaptor {
  RenderSliverCardStack({
    required super.childManager,
    required CardStackAnchor anchor,
    required double itemExtent,
    required double gap,
    required double pinnedExtent,
    required double radius,
    required Color shade,
  })  : _anchor = anchor,
        _itemExtent = itemExtent,
        _gap = gap,
        _pinnedExtent = pinnedExtent,
        _radius = radius,
        _shade = shade;

  CardStackAnchor _anchor;
  set anchor(CardStackAnchor value) {
    if (value == _anchor) return;
    _anchor = value;
    markNeedsLayout();
  }

  double _itemExtent;
  @override
  double get itemExtent => _itemExtent;
  set itemExtent(double value) {
    if (value == _itemExtent) return;
    _itemExtent = value;
    markNeedsLayout();
  }

  double _pinnedExtent;
  set pinnedExtent(double value) {
    if (value == _pinnedExtent) return;
    _pinnedExtent = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsPaint();
  }

  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  Color _shade;
  set shade(Color value) {
    if (value == _shade) return;
    _shade = value;
    markNeedsPaint();
  }

  /// Cards kept alive behind the top one: the visible edges and the one
  /// that is fading out.
  static const int _coveredKept = CardStackRules.visibleEdges + 1;

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset, double itemExtent) =>
      math.max(
          0,
          super.getMinChildIndexForScrollOffset(scrollOffset, itemExtent) -
              _coveredKept);

  @override
  void performLayout() {
    super.performLayout();
    _anchor._set(
      start: constraints.precedingScrollExtent - _pinnedExtent,
      itemExtent: _itemExtent,
      count: childManager.childCount,
    );
  }

  /// How many cards have settled. While a pinned header covers the start of
  /// this sliver, `overlap` is the covered part, so the sum counts from the
  /// moment the first card touches the header. Held at the last card, so
  /// overscroll does not push it into the pile.
  double get _progress {
    final last = math.max(0, childManager.childCount - 1);
    return ((constraints.scrollOffset + constraints.overlap) / _itemExtent)
        .clamp(0.0, last.toDouble());
  }

  double _depthOf(RenderBox child) => _progress - indexOf(child);

  CardPose _poseOf(RenderBox child) =>
      CardStackRules.poseAt(_depthOf(child), _itemExtent);

  double _topOf(CardPose pose) =>
      math.max(0, constraints.overlap) + pose.offset;

  /// Sliver-local transform of [child]: down to its place, shrunk towards
  /// the middle of its top edge.
  Matrix4 _transformOf(RenderBox child, CardPose pose) {
    final inset = child.size.width * (1 - pose.scale) / 2;
    return Matrix4.translationValues(inset, _topOf(pose), 0)
      ..scaleByDouble(pose.scale, pose.scale, 1, 1);
  }

  @override
  double childMainAxisPosition(RenderBox child) => _topOf(_poseOf(child));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transformOf(child, _poseOf(child)));

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final pose = _poseOf(child);
      if (pose.hidden || _topOf(pose) >= constraints.remainingPaintExtent) {
        continue;
      }
      _paintCard(context, offset, child, pose);
    }
  }

  void _paintCard(
      PaintingContext context, Offset offset, RenderBox child, CardPose pose) {
    void paintShaded(PaintingContext context, Offset offset) {
      context.paintChild(child, offset);
      if (pose.dim == 0) return;
      final card = offset & Size(child.size.width, child.size.height - _gap);
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(card, Radius.circular(_radius)),
        Paint()..color = _shade.withValues(alpha: pose.dim),
      );
    }

    void paintPosed(PaintingContext context, Offset offset) {
      context.pushTransform(
          needsCompositing, offset, _transformOf(child, pose), paintShaded);
    }

    if (pose.opacity >= 1) {
      paintPosed(context, offset);
    } else {
      context.pushOpacity(offset, (pose.opacity * 255).round(), paintPosed);
    }
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) {
    final box = BoxHitTestResult.wrap(result);
    final position = Offset(crossAxisPosition, mainAxisPosition);
    // Top card first.
    for (var child = lastChild; child != null; child = childBefore(child)) {
      final card = child;
      final pose = _poseOf(card);
      if (pose.hidden) continue;
      final hit = box.addWithPaintTransform(
        transform: _transformOf(card, pose),
        position: position,
        hitTest: (result, position) => card.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }

  /// Fully covered cards are not announced.
  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    super.visitChildrenForSemantics((child) {
      if (_depthOf(child as RenderBox) < 1) visitor(child);
    });
  }
}
