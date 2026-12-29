import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/models/campaign.dart';
import 'package:viewer_app/models/reward.dart';
import 'package:viewer_app/models/view_history_item.dart';

void main() {
  test('money only, voucher only, both', () {
    expect(const Reward(700).label, '+700 ₮');
    expect(const Reward(0, voucherTitle: '1 кофе үнэгүй').label,
        '«1 кофе үнэгүй» тасалбар');
    expect(const Reward(700, voucherTitle: '1 кофе үнэгүй').label,
        '+700 ₮ ба «1 кофе үнэгүй» тасалбар');
  });

  test('only a voucher alone has no money', () {
    expect(const Reward(0).hasMoney, isTrue);
    expect(const Reward(0, voucherTitle: 'x').hasMoney, isFalse);
    expect(const Reward(double.nan, voucherTitle: 'x').hasMoney, isFalse);
    expect(const Reward(500, voucherTitle: 'x').hasMoney, isTrue);
  });

  test('a campaign and a history row carry the voucher title', () {
    Campaign campaign(Object? voucher) => Campaign.fromJson({
          'id': 1,
          'rewardPerUser': 0,
          'voucherTitle': voucher,
        });
    expect(campaign('1 кофе үнэгүй').reward.label, '«1 кофе үнэгүй» тасалбар');
    expect(campaign(null).reward.hasVoucher, isFalse);
    expect(campaign(' ').reward.hasVoucher, isFalse);

    final item = ViewHistoryItem.fromJson({
      'campaignId': 1,
      'rewardPaid': 700,
      'watchedAt': '2026-12-26T03:00:00Z',
      'voucherTitle': '1 кофе үнэгүй',
    });
    expect(item.reward.hasMoney && item.reward.hasVoucher, isTrue);
  });
}
