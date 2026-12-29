/// Pure helpers for the viewer's vouchers. No Flutter widgets, so they are
/// unit-testable in isolation.
library;

import '../../models/voucher.dart';

const String kVouchersTitle = 'Тасалбар';
const String kVoucherValidUntil = 'Хүчинтэй хугацаа';
const String kVoucherShowNote = 'Үйлчлүүлэхдээ энэ дугаарыг үзүүлнэ үү';
const String kVouchersNoneActive = 'Одоогоор ашиглах тасалбар алга';
const String kVouchersShowLess = 'Хураах';
const String kVoucherClose = 'Хаах';

/// Vouchers listed before the rest folds away, so the wallet history below
/// stays within reach.
const int kVouchersShownFirst = 3;

/// [vouchers] in the order they matter: usable ones first, the soonest to
/// expire on top; then used and expired ones, newest first.
List<Voucher> sortVouchers(List<Voucher> vouchers) => [
      ...vouchers.where((v) => v.isActive).toList()
        ..sort((a, b) => a.validUntil.compareTo(b.validUntil)),
      ...vouchers.where((v) => !v.isActive).toList()
        ..sort((a, b) => b.issuedAt.compareTo(a.issuedAt)),
    ];

/// The part of [sorted] shown while the list is folded: the first usable
/// ones. Used and expired vouchers wait behind 'Бүгдийг харах'.
List<Voucher> foldedVouchers(List<Voucher> sorted) =>
    sorted.where((v) => v.isActive).take(kVouchersShownFirst).toList();

/// 'Бүгдийг харах (5)'.
String showAllVouchersLabel(int count) => 'Бүгдийг харах ($count)';

/// '48271935' → 'UZ 4827 1935', as the shop reads it. The company console
/// accepts it with or without the letters and spaces.
String voucherNumber(String code) => code.length == 8
    ? 'UZ ${code.substring(0, 4)} ${code.substring(4)}'
    : 'UZ $code';

/// '2027.01.31'.
String voucherDay(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year}.${two(day.month)}.${two(day.day)}';
}

/// 'Идэвхтэй' / 'Ашигласан' / 'Хугацаа дууссан'.
String voucherStatusLabel(VoucherStatus status) => switch (status) {
      VoucherStatus.active => 'Идэвхтэй',
      VoucherStatus.used => 'Ашигласан',
      VoucherStatus.expired => 'Хугацаа дууссан',
    };

/// The date line of a voucher: until when it works, when it was used, or
/// when it ran out.
String voucherDateLine(Voucher v) => switch (v.status) {
      VoucherStatus.active => '${voucherDay(v.validUntil)} хүртэл',
      VoucherStatus.used => v.usedAt == null
          ? voucherStatusLabel(v.status)
          : '${voucherStatusLabel(v.status)} · ${voucherDay(v.usedAt!)}',
      VoucherStatus.expired =>
        '${voucherStatusLabel(v.status)} · ${voucherDay(v.validUntil)}',
    };
