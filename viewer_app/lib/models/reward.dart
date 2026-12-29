import '../utils/format.dart';

/// What one survey gives: money, a voucher, or both.
///
/// Pattern: Value Object — every screen asks it what to show, so a
/// voucher-only survey never reads '0 ₮' anywhere.
class Reward {
  const Reward(this.money, {this.voucherTitle});

  final num money;

  /// '1 кофе үнэгүй'; null when no voucher comes with it.
  final String? voucherTitle;

  bool get hasVoucher => voucherTitle != null;

  /// False only for a voucher alone. An amount without a voucher is always
  /// shown, even a zero one.
  bool get hasMoney => !hasVoucher || (money.isFinite && money.round() > 0);

  /// '«1 кофе үнэгүй» тасалбар'; null without a voucher.
  String? get voucherLabel => hasVoucher ? '«$voucherTitle» тасалбар' : null;

  /// '+700 ₮', '«1 кофе үнэгүй» тасалбар' or both joined with 'ба'.
  String get label => [
        if (hasMoney) formatTugrik(money, withSign: true),
        if (voucherLabel case final voucher?) voucher,
      ].join(' ба ');

  /// [json]'s voucher title, blank read as none.
  static String? voucherTitleFrom(Object? json) {
    final title = (json as String?)?.trim();
    return title == null || title.isEmpty ? null : title;
  }
}
