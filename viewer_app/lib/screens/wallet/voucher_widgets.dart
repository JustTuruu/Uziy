import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../../models/voucher.dart';
import '../../widgets/ui.dart';
import 'voucher_logic.dart';

// The viewer's vouchers: ticket-shaped cards in the wallet and the full
// ticket with its barcode and number. Router-free, like wallet_widgets.dart.

/// A rounded sheet with a half circle bitten out of two opposite edges where
/// the ticket tears: across it ([Axis.vertical], [tear] measured from the
/// bottom) or beside a stub ([Axis.horizontal], [tear] from the left).
class TicketShape extends ShapeBorder {
  const TicketShape({
    required this.axis,
    required this.tear,
    this.radius = AppRadii.lg,
    this.notch = 9,
    this.side = BorderSide.none,
  });

  final Axis axis;
  final double tear;
  final double radius;
  final double notch;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final centers = axis == Axis.vertical
        ? [
            Offset(rect.left, rect.bottom - tear),
            Offset(rect.right, rect.bottom - tear),
          ]
        : [
            Offset(rect.left + tear, rect.top),
            Offset(rect.left + tear, rect.bottom),
          ];
    final bites = Path();
    for (final c in centers) {
      bites.addOval(Rect.fromCircle(center: c, radius: notch));
    }
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
      bites,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) => TicketShape(
        axis: axis,
        tear: tear * t,
        radius: radius * t,
        notch: notch * t,
        side: side.scale(t),
      );
}

/// The dashed tear line, along the longer side of its box.
class _TearLinePainter extends CustomPainter {
  const _TearLinePainter(this.color);

  final Color color;

  static const double _dash = 5;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final across = size.width >= size.height;
    final length = across ? size.width : size.height;
    for (var at = 0.0; at < length; at += _dash + _gap) {
      final end = (at + _dash).clamp(0.0, length);
      canvas.drawLine(
        across ? Offset(at, size.height / 2) : Offset(size.width / 2, at),
        across ? Offset(end, size.height / 2) : Offset(size.width / 2, end),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TearLinePainter old) => old.color != color;
}

/// One voucher as a small ticket: a stub with the ticket glyph, a tear line,
/// then what it gives, the company and its date. With [onTap] it opens.
class VoucherCard extends StatelessWidget {
  const VoucherCard({super.key, required this.voucher, this.onTap});

  final Voucher voucher;
  final VoidCallback? onTap;

  static const double stubWidth = 60;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = voucher.isActive;
    final ink = active ? colors.primary : colors.textTertiary;
    final card = DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: TicketShape(
          axis: Axis.horizontal,
          tear: stubWidth,
          side: BorderSide(color: colors.border),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: stubWidth - 1,
              child: Icon(AppIcons.voucher, size: 24, color: ink),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: CustomPaint(
                size: const Size(2, 0),
                painter: _TearLinePainter(colors.borderStrong),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      voucher.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodyStrong.copyWith(
                        color: active ? colors.textPrimary : ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${voucher.companyName} · ${voucherDateLine(voucher)}',
                      style: context.textStyles.caption,
                    ),
                  ],
                ),
              ),
            ),
            if (onTap != null)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Icon(AppIcons.chevron,
                    size: 16, color: colors.textTertiary),
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: card);
    return Pressable(
      onTap: onTap,
      scale: 0.985,
      haptic: true,
      semanticLabel:
          '${voucher.title}. ${voucher.companyName}. ${voucherDateLine(voucher)}',
      excludeSemantics: true,
      child: card,
    );
  }
}

/// The wallet's 'Тасалбар' section: the usable vouchers, the soonest to
/// expire on top; the rest, used and expired ones folds behind one link.
/// Shown only when the viewer has a voucher.
class VoucherSection extends StatefulWidget {
  const VoucherSection({
    super.key,
    required this.vouchers,
    required this.onOpen,
  });

  final List<Voucher> vouchers;
  final ValueChanged<Voucher> onOpen;

  @override
  State<VoucherSection> createState() => _VoucherSectionState();
}

class _VoucherSectionState extends State<VoucherSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final all = sortVouchers(widget.vouchers);
    final folded = foldedVouchers(all);
    final shown = _expanded ? all : folded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: kVouchersTitle),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          Text(kVouchersNoneActive, style: context.textStyles.bodySmall),
        for (final (index, voucher) in shown.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.md),
          VoucherCard(voucher: voucher, onTap: () => widget.onOpen(voucher)),
        ],
        if (folded.length < all.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                // Lined up with the cards above it.
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, AppLayout.minTapTarget),
                foregroundColor: context.colors.primary,
                textStyle: context.textStyles.label,
              ),
              child: Text(_expanded
                  ? kVouchersShowLess
                  : showAllVouchersLabel(all.length)),
            ),
          ),
      ],
    );
  }
}

/// The whole ticket, shown at the counter. Fixed artwork — white paper and a
/// forest head in light and dark mode alike — because a scanner needs dark
/// bars on white. A used or expired one turns grey and shows its state where
/// the barcode was, so it can not be taken for a good one.
class VoucherTicket extends StatelessWidget {
  const VoucherTicket({super.key, required this.voucher});

  final Voucher voucher;

  static const double _barcodeHeight = 64;

  /// Height of the part under the tear line at 1.0x text.
  static const double _stubHeight = 168;

  /// The stub has a fixed height (the notches sit on its top edge), so its
  /// text stops growing here.
  static const double _maxStubTextScale = 1.3;

  static const Color _paper = Colors.white;
  static const Color _ink = AppColors.textPrimary;
  static const Color _quietInk = AppColors.textSecondary;

  @override
  Widget build(BuildContext context) {
    final head = voucher.isActive ? AppColors.primary : _quietInk;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxStubTextScale);
    final stubHeight =
        _stubHeight + (_stubHeight - _barcodeHeight) * (scaler.scale(1) - 1);
    final shape = TicketShape(axis: Axis.vertical, tear: stubHeight);
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: ColoredBox(
        color: _paper,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TicketHead(voucher: voucher, color: head),
            _ValidityRow(voucher: voucher),
            MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: SizedBox(
                height: stubHeight,
                child: _TicketStub(voucher: voucher),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketHead extends StatelessWidget {
  const _TicketHead({required this.voucher, required this.color});

  final Voucher voucher;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const ink = Colors.white;
    return Container(
      color: color,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  voucher.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.label.copyWith(color: ink),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  border: Border.all(color: ink.withValues(alpha: 0.5)),
                  borderRadius: AppRadii.brPill,
                ),
                child: Text(
                  voucherStatusLabel(voucher.status),
                  style: context.textStyles.caption
                      .copyWith(color: ink, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            voucher.title,
            style: context.textStyles.pageTitle.copyWith(color: ink),
          ),
          if (voucher.terms case final terms?) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(terms,
                style: context.textStyles.bodySmall.copyWith(color: ink)),
          ],
        ],
      ),
    );
  }
}

class _ValidityRow extends StatelessWidget {
  const _ValidityRow({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        // Wraps instead of squeezing when the text is large.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              kVoucherValidUntil,
              style: context.textStyles.bodySmall
                  .copyWith(color: VoucherTicket._quietInk),
            ),
            Text(
              '${voucherDay(voucher.validUntil)} хүртэл',
              style:
                  context.textStyles.label.copyWith(color: VoucherTicket._ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Under the tear line: the barcode (or the state of a finished voucher),
/// the number and what to do with it.
class _TicketStub extends StatelessWidget {
  const _TicketStub({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final active = voucher.isActive;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: CustomPaint(
            size: Size(double.infinity, 1),
            painter: _TearLinePainter(AppColors.borderStrong),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          height: VoucherTicket._barcodeHeight,
          child: active
              ? ExcludeSemantics(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl),
                    child: BarcodeWidget(
                      barcode: Barcode.code128(),
                      data: voucher.code,
                      drawText: false,
                      color: VoucherTicket._ink,
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    voucherDateLine(voucher),
                    textAlign: TextAlign.center,
                    style: context.textStyles.title
                        .copyWith(color: VoucherTicket._quietInk),
                  ),
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              voucherNumber(voucher.code),
              style: context.textStyles.headline.copyWith(
                color: active ? VoucherTicket._ink : VoucherTicket._quietInk,
                letterSpacing: 1,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ),
        ),
        if (active)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                kVoucherShowNote,
                style: context.textStyles.caption
                    .copyWith(color: VoucherTicket._quietInk),
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens [voucher]'s ticket over the tab bar; completes when it is closed.
Future<void> showVoucherSheet(BuildContext context, Voucher voucher) =>
    showAppSheet<void>(
      context,
      builder: (_) => VoucherSheet(voucher: voucher),
    );

class VoucherSheet extends StatelessWidget {
  const VoucherSheet({super.key, required this.voucher});

  final Voucher voucher;

  /// A ticket keeps its proportions on a tablet.
  static const double _maxWidth = 420;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.screenPadding,
        0,
        AppLayout.screenPadding,
        AppSpacing.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // The white ticket needs a tone behind it to be seen as one.
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: context.colors.surfaceHighlight,
                  borderRadius: AppRadii.brXl,
                ),
                child: VoucherTicket(voucher: voucher),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: kVoucherClose,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
