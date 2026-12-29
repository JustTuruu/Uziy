import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'fill_width.dart';
import 'pressable.dart';

enum AppButtonVariant { primary, tonal, secondary, ghost, danger }

enum AppButtonSize { normal, small }

/// The app's CTA button.
///
/// * primary — flat deep green, white label (no gradient, no glow: the plain
///   fill reads cleaner and more hand-made).
/// * tonal — the action colour as a soft wash with its own ink and a hairline:
///   still the screen's action, but quiet next to a big action-coloured
///   surface (the payout button under the green wallet card, 2026-10-21).
/// * secondary — elevated surface with hairline border.
/// * ghost — no background, gold label (text-link style).
/// * danger — translucent red, light-red label (AA).
///
/// Disabled (`onPressed == null`) looks clearly muted: surfaceElevated
/// background, textSecondary label. The disabled <-> enabled change
/// animates (nice for gates such as "watch the full video first").
/// While [loading] the variant look is kept, a spinner replaces the label and
/// taps are ignored.
///
/// Height 54 (small: 44, still a full 44pt tap target), radius 16 (small:
/// 14). With [expand] (default) it fills the available width when the width
/// is bounded. Where the width is unbounded (a Row child without Expanded, a
/// horizontal list) it hugs its label and does not throw. Inside a Row, wrap
/// it in Expanded to share the width.
class AppButton extends StatelessWidget {
  static const double _trailingIconSize = 20;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expand = true,
    this.size = AppButtonSize.normal,
    this.haptic = false,
    this.semanticLabel,
    this.trailingIcon,
    this.raised = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;
  final AppButtonSize size;

  /// Selection-click haptic on tap.
  final bool haptic;

  /// Overrides the screen-reader label (defaults to [label]).
  final String? semanticLabel;

  /// An icon pinned to the button's right edge while the label stays
  /// centred (e.g. the arrow on 'Нэвтрэх'). Hidden while [loading].
  final IconData? trailingIcon;

  /// A soft shadow in the fill's own colour, offset downwards, for the one
  /// main action of a page. Off by default: most buttons stay flat.
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final small = size == AppButtonSize.small;
    final height = small ? AppLayout.minTapTarget : 54.0;
    final radius = BorderRadius.circular(small ? 14 : AppRadii.md);

    final Color fill;
    final Color fg;
    Border? border;

    if (disabled) {
      final ghost = variant == AppButtonVariant.ghost;
      fill = ghost ? Colors.transparent : context.colors.surfaceElevated;
      fg = ghost ? context.colors.textTertiary : context.colors.textSecondary;
      border = ghost ? null : Border.all(color: context.colors.border);
    } else {
      switch (variant) {
        case AppButtonVariant.primary:
          fill = context.colors.actionFill;
          fg = context.colors.onActionFill;
        case AppButtonVariant.tonal:
          fill = context.colors.actionWash;
          fg = context.colors.primary;
          border = Border.all(color: context.colors.actionLine);
        case AppButtonVariant.secondary:
          fill = context.colors.surfaceElevated;
          fg = context.colors.textPrimary;
          border = Border.all(color: context.colors.borderStrong);
        case AppButtonVariant.ghost:
          fill = Colors.transparent;
          fg = context.colors.primary;
        case AppButtonVariant.danger:
          fill = context.colors.danger.withValues(alpha: 0.12);
          fg = context.colors.dangerLight; // AA on the red tint
          border =
              Border.all(color: context.colors.danger.withValues(alpha: 0.35));
      }
    }

    final textStyle =
        (small ? context.textStyles.label : context.textStyles.button)
            .copyWith(color: fg, fontWeight: FontWeight.w700);

    final Widget content = loading
        ? SizedBox(
            key: const ValueKey('app-button-loading'),
            width: small ? 18 : 22,
            height: small ? 18 : 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor: AlwaysStoppedAnimation(fg),
            ),
          )
        : Row(
            key: const ValueKey('app-button-label'),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: small ? 18 : 20, color: fg),
                SizedBox(width: small ? 6 : 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textStyle,
                ),
              ),
            ],
          );

    final trailing = trailingIcon;
    final Widget body = trailing == null || loading
        ? content
        : Row(
            children: [
              // Same width as the icon on the right, so the label is
              // centred on the button, not on the space left of the icon.
              const SizedBox(width: _trailingIconSize),
              Expanded(child: Center(child: content)),
              Icon(trailing, size: _trailingIconSize, color: fg),
            ],
          );

    final box = AnimatedContainer(
      duration: AppMotion.duration(context, AppDurations.normal),
      curve: AppMotion.standard,
      height: height,
      constraints: BoxConstraints(minWidth: height),
      padding: EdgeInsets.symmetric(horizontal: small ? 16 : 22),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: border,
        boxShadow: raised && !disabled
            ? [
                BoxShadow(
                  color: fill.withValues(alpha: 0.18),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Center(
        widthFactor: expand ? null : 1.0,
        child: AnimatedSwitcher(
          duration: AppMotion.duration(context, AppDurations.fast),
          child: body,
        ),
      ),
    );

    return Pressable(
      onTap: (disabled || loading) ? null : onPressed,
      haptic: haptic,
      scale: small ? 0.96 : 0.97,
      semanticLabel: semanticLabel ?? label,
      excludeSemantics: true,
      // FillWidth, not `width: double.infinity`, so a stray AppButton in a
      // Row hugs its content instead of crashing layout.
      child: expand ? FillWidth(child: box) : box,
    );
  }
}

enum AppIconButtonVariant {
  /// Elevated surface circle with hairline border.
  surface,

  /// Translucent black circle — for use over video / imagery.
  glass,

  /// Icon only, no background.
  plain,
}

/// Circular icon-only button with a guaranteed 44pt tap target and a
/// required screen-reader label.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.variant = AppIconButtonVariant.surface,
    this.size = 44,
    this.iconSize = 20,
    this.color,
    this.haptic = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final AppIconButtonVariant variant;

  /// Visual diameter. The tap target is never smaller than 44.
  final double size;
  final double iconSize;

  /// Icon color override (defaults to textPrimary / white on glass).
  final Color? color;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final Color bg;
    final Border? border;
    switch (variant) {
      case AppIconButtonVariant.surface:
        bg = context.colors.surfaceElevated;
        border = Border.all(color: context.colors.border);
      case AppIconButtonVariant.glass:
        bg = Colors.black.withValues(alpha: 0.45);
        border = Border.all(color: Colors.white.withValues(alpha: 0.12));
      case AppIconButtonVariant.plain:
        bg = Colors.transparent;
        border = null;
    }
    final fg = disabled
        ? context.colors.textTertiary
        : (color ??
            (variant == AppIconButtonVariant.glass
                ? Colors.white
                : context.colors.textPrimary));
    final target =
        size < AppLayout.minTapTarget ? AppLayout.minTapTarget : size;

    return Pressable(
      onTap: onPressed,
      haptic: haptic,
      scale: 0.92,
      semanticLabel: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: target,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: border,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: iconSize, color: fg),
          ),
        ),
      ),
    );
  }
}
