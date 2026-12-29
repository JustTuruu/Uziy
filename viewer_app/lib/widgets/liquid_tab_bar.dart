import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'app_nav_bar.dart';
import 'nav_glyphs.dart';

/// The first iOS whose tab bar is Liquid Glass.
const int kLiquidGlassIosVersion = 26;

/// Whether the phone itself can draw a Liquid Glass tab bar.
final bool phoneHasLiquidGlass = isLiquidGlassOs(
  isIOS: !kIsWeb && Platform.isIOS,
  osVersion: kIsWeb ? '' : Platform.operatingSystemVersion,
);

/// [osVersion] is what iOS reports: 'Version 26.0.1 (Build 23A355)'.
bool isLiquidGlassOs({required bool isIOS, required String osVersion}) {
  if (!isIOS) return false;
  final major = RegExp(r'\d+').firstMatch(osVersion)?.group(0);
  return major != null && int.parse(major) >= kLiquidGlassIosVersion;
}

/// The system's own tab bar on iOS 26+ (owner, 2026-12-26: like Apple
/// Music): a floating capsule of real Liquid Glass with a lens that follows
/// the finger. Flutter cannot refract like that, so the bar is a `UITabBar`
/// (ios/Runner/LiquidTabBar.swift) showing the app's glyphs, labels and
/// action colour.
///
/// Pattern: Adapter — [AppNavBar]'s contract over a platform view.
class LiquidTabBar extends StatefulWidget {
  const LiquidTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavItem> items;

  static const String viewType = 'uziy/liquid_tab_bar';

  /// Glyph size inside the bar, in points.
  static const double iconSize = 26;

  /// Height of the bar's own content, above the home indicator.
  static const double contentHeight = 49;

  /// Extra room above the bar for the glass's shadow and the swelling lens.
  /// It takes no space in the layout and no touches.
  static const double headroom = 32;

  /// Width of touchable bar per tab: the system's capsule (about 91pt a tab)
  /// and a little more. Beside it, touches reach the page underneath.
  static const double touchWidthPerTab = 100;

  @override
  State<LiquidTabBar> createState() => _LiquidTabBarState();
}

class _LiquidTabBarState extends State<LiquidTabBar> {
  MethodChannel? _channel;
  List<Uint8List>? _icons;
  double? _iconScale;

  /// What the native bar shows as selected; a tap moves it before the route
  /// changes.
  late int _shown = widget.currentIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iconScale == null) {
      _iconScale = MediaQuery.devicePixelRatioOf(context);
      _drawIcons(_iconScale!);
    }
    _update();
  }

  @override
  void didUpdateWidget(LiquidTabBar old) {
    super.didUpdateWidget(old);
    _update();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _drawIcons(double scale) async {
    final icons = await Future.wait([
      for (final item in widget.items) tabIconPng(item, scale: scale),
    ]);
    if (mounted) setState(() => _icons = icons);
  }

  Map<String, Object> _look() => {
        'selected': widget.currentIndex,
        'tint': context.colors.primary.toARGB32(),
        'dark': context.colors.isDark,
      };

  void _update() {
    _shown = widget.currentIndex;
    _channel?.invokeMethod<void>('update', _look());
  }

  void _onCreated(int id) {
    _channel = MethodChannel('${LiquidTabBar.viewType}/$id')
      ..setMethodCallHandler((call) async {
        if (call.method == 'select') _onSelect(call.arguments as int);
      });
    // The route or theme may have changed while the view was being made.
    _update();
  }

  void _onSelect(int index) {
    if (index != _shown) HapticFeedback.selectionClick();
    _shown = index;
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final icons = _icons;
    return SizedBox(
      height: LiquidTabBar.contentHeight + MediaQuery.paddingOf(context).bottom,
      child: icons == null
          ? null
          : _CapsuleTouches(
              width: LiquidTabBar.touchWidthPerTab * widget.items.length,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: -LiquidTabBar.headroom,
                    child: _systemBar(icons),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _systemBar(List<Uint8List> icons) => UiKitView(
        viewType: LiquidTabBar.viewType,
        creationParams: {
          ..._look(),
          'labels': [for (final item in widget.items) item.label],
          'icons': icons,
          'scale': _iconScale,
          'headroom': LiquidTabBar.headroom,
        },
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onCreated,
        // Every touch on the bar is the bar's: the lens is dragged.
        gestureRecognizers: const {
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
      );
}

/// Lets only the middle [width] of [child] be touched; the rest of the row
/// belongs to whatever is underneath.
class _CapsuleTouches extends SingleChildRenderObjectWidget {
  const _CapsuleTouches({required this.width, required super.child});

  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCapsuleTouches(width);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCapsuleTouches renderObject,
  ) =>
      renderObject.width = width;
}

class _RenderCapsuleTouches extends RenderProxyBox {
  _RenderCapsuleTouches(this.width);

  double width;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      (position.dx - size.width / 2).abs() <= width / 2 &&
      super.hitTest(result, position: position);
}

/// [item]'s filled glyph as a PNG in solid black, [LiquidTabBar.iconSize]
/// points at [scale]. The system tints it.
Future<Uint8List> tabIconPng(AppNavItem item, {required double scale}) async {
  const box = Size.square(LiquidTabBar.iconSize);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  if (item.glyph case final glyph?) {
    NavGlyphPainter(kind: glyph, color: Colors.black, filled: true)
        .paint(canvas, box);
  } else {
    final icon = item.selectedIcon!;
    TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: box.width,
          height: 1,
          color: Colors.black,
        ),
      ),
    )
      ..layout()
      ..paint(canvas, Offset.zero);
  }
  final side = (box.width * scale).round();
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return png!.buffer.asUint8List();
}
