/// Whether a voucher can still be used; mirrors the backend's `VoucherStatus`.
enum VoucherStatus {
  active,
  used,
  expired;

  /// Only 'ACTIVE' reads as usable, so a state this version does not know
  /// never promises a discount the shop will refuse.
  static VoucherStatus fromWire(Object? value) => switch (value) {
        'ACTIVE' => VoucherStatus.active,
        'USED' => VoucherStatus.used,
        _ => VoucherStatus.expired,
      };
}

/// The viewer's own voucher, as `GET /viewer/vouchers` and the survey reply
/// send it (backend `VoucherDto`).
class Voucher {
  /// The eight digits the shop checks, without spaces.
  final String code;

  /// What it gives: '1 кофе үнэгүй'.
  final String title;

  /// Where and how it can be used; null when the company wrote nothing.
  final String? terms;
  final String companyName;

  /// The last day it can be used (a calendar day, no time zone).
  final DateTime validUntil;
  final VoucherStatus status;
  final DateTime issuedAt;
  final DateTime? usedAt;

  const Voucher({
    required this.code,
    required this.title,
    required this.companyName,
    required this.validUntil,
    required this.status,
    required this.issuedAt,
    this.terms,
    this.usedAt,
  });

  bool get isActive => status == VoucherStatus.active;

  factory Voucher.fromJson(Map<String, dynamic> json) {
    final terms = (json['terms'] as String?)?.trim();
    final usedAt = json['usedAt'] as String?;
    return Voucher(
      code: json['code'] as String,
      title: json['title'] as String,
      companyName: json['companyName'] as String,
      terms: terms == null || terms.isEmpty ? null : terms,
      validUntil: DateTime.parse(json['validUntil'] as String),
      status: VoucherStatus.fromWire(json['status']),
      issuedAt: DateTime.parse(json['issuedAt'] as String).toLocal(),
      usedAt: usedAt == null ? null : DateTime.parse(usedAt).toLocal(),
    );
  }
}
