import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/screens/auth/forgot_password_screen.dart';
import 'package:viewer_app/screens/auth/phone_verify_logic.dart';
import 'package:viewer_app/screens/home/guest_gate_sheet.dart';
import 'package:viewer_app/screens/wallet/add_name_sheet.dart';
import 'package:viewer_app/screens/wallet/wallet_logic.dart';
import 'package:viewer_app/screens/wallet/wallet_widgets.dart';

/// Text the viewer can read never mentions the platform's staff as "админ"
/// (owner, 2026-10-14): checks happen, but who does them is not the
/// viewer's concern. Comments may still say admin; string literals may not.
void main() {
  test('no "админ" in the viewer app copy', () {
    final word = RegExp('[Аа]дмин');
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].trimLeft();
        if (code.startsWith('//')) continue;
        if (word.hasMatch(code)) offenders.add('${file.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });

  /// Owner, 2026-12-29: too much text on the screens. A helper line says one
  /// thing, or two short ones; longer rules live on the help and privacy pages.
  test('helper lines stay short', () {
    const maxCharacters = 62;
    const lines = [
      kPayoutAmountHelper,
      kFirstPayoutNote,
      kOwnAccountNote,
      PayoutSuccessSheet.message,
      kAddNameNote,
      kGuestGateTitle,
      kForgotSubtitle,
      kPhoneVerifySubtitle,
      kResetVerifySubtitle,
      kSmsCostNote,
    ];
    for (final line in lines) {
      expect(line.length, lessThanOrEqualTo(maxCharacters), reason: line);
    }
  });
}
