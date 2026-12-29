import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/models/voucher.dart';
import 'package:viewer_app/screens/wallet/voucher_logic.dart';
import 'package:viewer_app/screens/wallet/voucher_widgets.dart';
import 'package:viewer_app/widgets/ui.dart';

import '../../support/voucher_fixtures.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('VoucherTicket', () {
    testWidgets('a usable one shows what it gives, its barcode and number',
        (tester) async {
      await _pump(tester, VoucherTicket(voucher: aVoucher()));
      expect(find.text('Шинэ Кофе'), findsOneWidget);
      expect(find.text('1 кофе үнэгүй'), findsOneWidget);
      expect(find.text('Дурын салбарт, нэг удаа'), findsOneWidget);
      expect(find.text('Идэвхтэй'), findsOneWidget);
      expect(find.text('2027.01.31 хүртэл'), findsOneWidget);
      expect(find.text('UZ 4827 1935'), findsOneWidget);
      expect(find.text(kVoucherShowNote), findsOneWidget);
      final barcode = tester.widget<BarcodeWidget>(find.byType(BarcodeWidget));
      expect(barcode.data, '48271935'.codeUnits);
    });

    testWidgets('a used or expired one can not be scanned', (tester) async {
      for (final v in [
        aVoucher(status: VoucherStatus.used, usedAt: DateTime(2026, 12, 28)),
        aVoucher(status: VoucherStatus.expired),
      ]) {
        await _pump(tester, VoucherTicket(voucher: v));
        expect(find.byType(BarcodeWidget), findsNothing);
        expect(find.text(kVoucherShowNote), findsNothing);
        expect(find.text(voucherDateLine(v)), findsOneWidget);
      }
    });

    testWidgets('fits a small phone with large text, in both themes',
        (tester) async {
      final wordy = aVoucher(
        title: 'Бүх төрлийн халуун ундаа болон нарийн боовонд 50% хөнгөлөлт',
        terms: 'Улаанбаатар хотын бүх салбарт, ажлын өдрүүдэд 11–15 цагийн '
            'хооронд, нэг удаа ашиглана.',
      );
      for (final dark in [false, true]) {
        await _pump(
          tester,
          VoucherTicket(voucher: wordy),
          dark: dark,
          size: const Size(320, 568),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      }
    });
  });

  test('the ticket shape bites its edges at the tear line only', () {
    const rect = Rect.fromLTWH(0, 0, 200, 100);
    const across = TicketShape(axis: Axis.vertical, tear: 40, notch: 10);
    final path = across.getOuterPath(rect);
    expect(path.contains(const Offset(5, 60)), isFalse);
    expect(path.contains(const Offset(195, 60)), isFalse);
    expect(path.contains(const Offset(5, 40)), isTrue);
    expect(path.contains(const Offset(100, 60)), isTrue);

    const beside = TicketShape(axis: Axis.horizontal, tear: 40, notch: 10);
    final stub = beside.getOuterPath(rect);
    expect(stub.contains(const Offset(40, 5)), isFalse);
    expect(stub.contains(const Offset(40, 95)), isFalse);
    expect(stub.contains(const Offset(100, 5)), isTrue);
  });

  group('VoucherSection', () {
    testWidgets('finished vouchers wait behind the link', (tester) async {
      final used = aVoucher(
          code: '00000002',
          title: 'Ашигласан бэлэг',
          status: VoucherStatus.used);
      await _pump(
          tester, VoucherSection(vouchers: [used, aVoucher()], onOpen: (_) {}));
      expect(find.byType(VoucherCard), findsOneWidget);
      expect(find.text('1 кофе үнэгүй'), findsOneWidget);

      await tester.tap(find.text('Бүгдийг харах (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Ашигласан бэлэг'), findsOneWidget);

      await tester.tap(find.text(kVouchersShowLess));
      await tester.pumpAndSettle();
      expect(find.text('Ашигласан бэлэг'), findsNothing);
    });

    testWidgets('says so when none can be used', (tester) async {
      await _pump(
          tester,
          VoucherSection(
              vouchers: [aVoucher(status: VoucherStatus.expired)],
              onOpen: (_) {}));
      expect(find.text(kVouchersNoneActive), findsOneWidget);
      expect(find.byType(VoucherCard), findsNothing);
    });

    testWidgets('one usable voucher needs no link and opens on tap',
        (tester) async {
      final opened = <Voucher>[];
      final voucher = aVoucher();
      await _pump(
          tester, VoucherSection(vouchers: [voucher], onOpen: opened.add));
      expect(find.byType(TextButton), findsNothing);
      await tester.tap(find.byType(VoucherCard));
      expect(opened, [voucher]);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      await _pump(
        tester,
        VoucherSection(vouchers: [aVoucher(title: 'Ү' * 80)], onOpen: (_) {}),
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
