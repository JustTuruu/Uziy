import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/models/voucher.dart';

import '../support/voucher_fixtures.dart';

void main() {
  test('reads what the backend sends', () {
    final v = Voucher.fromJson(voucherJson());
    expect(v.code, '48271935');
    expect(v.title, '1 кофе үнэгүй');
    expect(v.terms, 'Дурын салбарт, нэг удаа');
    expect(v.companyName, 'Шинэ Кофе');
    expect(v.validUntil, DateTime(2027, 1, 31));
    expect(v.isActive, isTrue);
    expect(v.issuedAt.toUtc(), DateTime.utc(2026, 12, 26, 3));
    expect(v.usedAt, isNull);
  });

  test('a used voucher carries when it was used', () {
    final v = Voucher.fromJson(
        voucherJson(status: 'USED', usedAt: '2026-12-28T04:00:00Z'));
    expect(v.status, VoucherStatus.used);
    expect(v.usedAt!.toUtc(), DateTime.utc(2026, 12, 28, 4));
  });

  test('missing or blank terms read as none', () {
    expect(Voucher.fromJson(voucherJson(terms: null)).terms, isNull);
    expect(Voucher.fromJson(voucherJson(terms: '  ')).terms, isNull);
  });

  test('a state this version does not know is never shown as usable', () {
    expect(Voucher.fromJson(voucherJson(status: 'FROZEN')).isActive, isFalse);
  });
}
