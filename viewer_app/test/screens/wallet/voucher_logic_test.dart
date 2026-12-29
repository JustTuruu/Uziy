import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/models/view_history_item.dart';
import 'package:viewer_app/models/voucher.dart';
import 'package:viewer_app/screens/wallet/voucher_logic.dart';
import 'package:viewer_app/screens/wallet/wallet_logic.dart';

import '../../support/voucher_fixtures.dart';

void main() {
  test('usable vouchers first, the soonest to expire on top', () {
    final late = aVoucher(code: '1', validUntil: DateTime(2027, 5));
    final soon = aVoucher(code: '2', validUntil: DateTime(2027, 1));
    final usedOld = aVoucher(
        code: '3', status: VoucherStatus.used, issuedAt: DateTime(2026, 1));
    final expiredNew = aVoucher(
        code: '4', status: VoucherStatus.expired, issuedAt: DateTime(2026, 6));
    final input = [usedOld, late, expiredNew, soon];

    expect(sortVouchers(input).map((v) => v.code), ['2', '1', '4', '3']);
    expect(input.first, usedOld, reason: 'the input is not reordered');
  });

  test('folded: at most three usable ones, nothing finished', () {
    final vouchers = [
      for (var i = 0; i < 5; i++) aVoucher(code: '$i'),
      aVoucher(code: 'u', status: VoucherStatus.used),
    ];
    expect(foldedVouchers(vouchers).map((v) => v.code), ['0', '1', '2']);
    expect(foldedVouchers([vouchers.last]), isEmpty);
  });

  test('the number is grouped the way the shop reads it', () {
    expect(voucherNumber('48271935'), 'UZ 4827 1935');
    expect(voucherNumber('00000007'), 'UZ 0000 0007');
  });

  test('the date line says what the date means', () {
    expect(voucherDateLine(aVoucher()), '2027.01.31 хүртэл');
    expect(
      voucherDateLine(aVoucher(
          status: VoucherStatus.used, usedAt: DateTime(2026, 12, 28, 9))),
      'Ашигласан · 2026.12.28',
    );
    expect(voucherDateLine(aVoucher(status: VoucherStatus.expired)),
        'Хугацаа дууссан · 2027.01.31');
  });

  test('a voucher-only survey is not a money line in the wallet history', () {
    ViewHistoryItem item(double paid, String? voucher) => ViewHistoryItem(
          campaignId: 1,
          title: 't',
          companyName: 'c',
          rewardPaid: paid,
          watchedAt: DateTime(2026, 12, 26),
          voucherTitle: voucher,
        );
    final both = item(700, '1 кофе үнэгүй');
    final entries = buildWalletHistory([item(0, '1 кофе үнэгүй'), both], []);
    expect(entries.map((e) => (e as RewardEntry).reward), [both]);
  });
}
