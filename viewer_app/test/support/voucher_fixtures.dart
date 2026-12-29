import 'package:viewer_app/models/voucher.dart';

/// Pattern: Builder — a usable '1 кофе үнэгүй' voucher; override what the
/// test is about.
Voucher aVoucher({
  String code = '48271935',
  String title = '1 кофе үнэгүй',
  String? terms = 'Дурын салбарт, нэг удаа',
  VoucherStatus status = VoucherStatus.active,
  DateTime? validUntil,
  DateTime? issuedAt,
  DateTime? usedAt,
}) =>
    Voucher(
      code: code,
      title: title,
      terms: terms,
      companyName: 'Шинэ Кофе',
      validUntil: validUntil ?? DateTime(2027, 1, 31),
      status: status,
      issuedAt: issuedAt ?? DateTime(2026, 12, 26, 10),
      usedAt: usedAt,
    );

/// The same voucher as the backend sends it.
Map<String, Object?> voucherJson({
  String status = 'ACTIVE',
  String? usedAt,
  String? terms = 'Дурын салбарт, нэг удаа',
}) =>
    {
      'code': '48271935',
      'title': '1 кофе үнэгүй',
      'terms': terms,
      'companyName': 'Шинэ Кофе',
      'validUntil': '2027-01-31',
      'status': status,
      'issuedAt': '2026-12-26T03:00:00Z',
      'usedAt': usedAt,
    };
