import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/theme/app_theme.dart';
import 'package:viewer_app/widgets/app_nav_bar.dart';
import 'package:viewer_app/widgets/liquid_tab_bar.dart';
import 'package:viewer_app/widgets/nav_glyphs.dart';

const _items = [
  AppNavItem(glyph: NavGlyphKind.home, label: 'Нүүр'),
  AppNavItem(glyph: NavGlyphKind.wallet, label: 'Хэтэвч'),
  AppNavItem(
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    label: 'Профайл',
  ),
];

/// Stands in for ios/Runner/LiquidTabBar.swift: records what the app sends
/// and plays the taps back.
class _FakeNativeBar {
  _FakeNativeBar(this.tester) {
    _messenger.setMockMethodCallHandler(SystemChannels.platform_views,
        (call) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        id = args['id'] as int;
        viewType = args['viewType'] as String;
        final bytes = args['params'] as Uint8List;
        params = const StandardMessageCodec()
            .decodeMessage(ByteData.sublistView(bytes)) as Map;
        _messenger.setMockMethodCallHandler(_channel, (call) async {
          updates.add((call.method, call.arguments as Map));
          return null;
        });
      }
      return null;
    });
  }

  final WidgetTester tester;
  int? id;
  String? viewType;
  late Map<Object?, Object?> params;
  final updates = <(String, Map<Object?, Object?>)>[];

  TestDefaultBinaryMessenger get _messenger =>
      tester.binding.defaultBinaryMessenger;
  MethodChannel get _channel => MethodChannel('${LiquidTabBar.viewType}/$id');

  Future<void> tap(int index) => _messenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(MethodCall('select', index)),
        null,
      );
}

Future<void> _pump(
  WidgetTester tester, {
  int index = 0,
  bool dark = false,
  ValueChanged<int>? onTap,
  VoidCallback? onPageTap,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    themeAnimationDuration: Duration.zero,
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(390, 844),
        padding: EdgeInsets.only(bottom: 34),
      ),
      child: Scaffold(
        extendBody: true,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPageTap,
          child: const SizedBox.expand(),
        ),
        bottomNavigationBar: LiquidTabBar(
          currentIndex: index,
          onTap: onTap ?? (_) {},
          items: _items,
        ),
      ),
    ),
  ));
  // The glyphs are rasterised off the fake clock.
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump();
  await tester.pump();
}

Future<Uint8List> _rgba(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List();
}

void main() {
  group('isLiquidGlassOs', () {
    test('iOS 26 and later only', () {
      expect(
          isLiquidGlassOs(
              isIOS: true, osVersion: 'Version 26.6.1 (Build 23G83)'),
          isTrue);
      expect(
          isLiquidGlassOs(isIOS: true, osVersion: 'Version 27.0 (Build 24A1)'),
          isTrue);
      expect(
          isLiquidGlassOs(isIOS: true, osVersion: 'Version 18.7 (Build 22H20)'),
          isFalse);
    });

    test('never on another platform or an unreadable version', () {
      expect(
          isLiquidGlassOs(isIOS: false, osVersion: 'Version 26.6.2'), isFalse);
      expect(isLiquidGlassOs(isIOS: true, osVersion: ''), isFalse);
    });
  });

  group('LiquidTabBar', () {
    final onIos = TargetPlatformVariant.only(TargetPlatform.iOS);

    testWidgets('hands the system bar its labels, glyphs, tint and selection',
        (tester) async {
      final native = _FakeNativeBar(tester);
      await _pump(tester, index: 1);

      expect(native.viewType, LiquidTabBar.viewType);
      expect(native.params['labels'], ['Нүүр', 'Хэтэвч', 'Профайл']);
      expect(native.params['icons'], hasLength(3));
      expect(native.params['selected'], 1);
      expect(native.params['dark'], isFalse);
      expect(native.params['tint'], const AppPalette(false).primary.toARGB32());
    }, variant: onIos);

    testWidgets('a tap in the system bar opens that tab, with one haptic',
        (tester) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final taps = <int>[];
      final native = _FakeNativeBar(tester);
      await _pump(tester, onTap: taps.add);

      await native.tap(2);
      await native.tap(2); // reselect: reported, but nothing changed
      expect(taps, [2, 2]);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    }, variant: onIos);

    testWidgets('a route or theme change reaches the system bar',
        (tester) async {
      final native = _FakeNativeBar(tester);
      await _pump(tester);
      native.updates.clear();

      await _pump(tester, index: 2);
      expect(native.updates.last.$1, 'update');
      expect(native.updates.last.$2['selected'], 2);

      await _pump(tester, index: 2, dark: true);
      expect(native.updates.last.$2['dark'], isTrue);
      expect(native.updates.last.$2['tint'],
          const AppPalette(true).primary.toARGB32());
    }, variant: onIos);

    testWidgets(
        'only the capsule takes touches: beside and above it they reach the '
        'page', (tester) async {
      _FakeNativeBar(tester);
      var pageTaps = 0;
      await _pump(tester, onPageTap: () => pageTaps++);
      final bar = tester.getRect(find.byType(LiquidTabBar));

      await tester.tapAt(Offset(bar.left + 10, bar.top + 25));
      await tester.tapAt(Offset(bar.right - 10, bar.top + 25));
      await tester.tapAt(Offset(bar.center.dx, bar.top - 10));
      expect(pageTaps, 3);

      await tester.tapAt(Offset(bar.center.dx, bar.top + 25));
      await tester.tapAt(Offset(bar.center.dx - 130, bar.top + 25));
      await tester.pump();
      expect(pageTaps, 3);
    }, variant: onIos);

    testWidgets('the system view is taller than the bar, for its shadow',
        (tester) async {
      final native = _FakeNativeBar(tester);
      await _pump(tester);
      final bar = tester.getRect(find.byType(LiquidTabBar));
      final view = tester.getRect(find.byType(UiKitView));
      expect(view.top, bar.top - LiquidTabBar.headroom);
      expect(view.bottom, bar.bottom);
      expect(native.params['headroom'], LiquidTabBar.headroom);
    }, variant: onIos);

    testWidgets('takes its height plus the home indicator', (tester) async {
      _FakeNativeBar(tester);
      await _pump(tester);
      expect(tester.getSize(find.byType(LiquidTabBar)).height,
          LiquidTabBar.contentHeight + 34);
    }, variant: onIos);
  });

  testWidgets('tabIconPng draws every tab as opaque ink on nothing',
      (tester) async {
    await tester.runAsync(() async {
      for (final item in _items) {
        const scale = 3.0;
        final png = await tabIconPng(item, scale: scale);
        final pixels = await _rgba(png);
        final side = (LiquidTabBar.iconSize * scale).round();
        expect(pixels, hasLength(side * side * 4), reason: item.label);
        final alphas = [for (var i = 3; i < pixels.length; i += 4) pixels[i]];
        expect(alphas.first, 0, reason: '${item.label}: clear corner');
        expect(alphas.where((a) => a == 255).length, greaterThan(side),
            reason: '${item.label}: has a solid shape');
      }
    });
  });
}
