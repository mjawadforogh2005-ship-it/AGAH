import 'dart:typed_data';

import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/pin_vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// In widget tests only, replace expensive key derivation for fake time.
// The production deriver is exercised independently against file-backed SQLite.
PinVault testVault(AgahDatabase db, {DateTime Function()? now}) => PinVault(
  db,
  now: now,
  derive: (code, salt) async =>
      Uint8List.fromList([...salt, ...code.codeUnits]),
);

Finder field(String name) => find.byKey(Key(name));
Future<void> input(WidgetTester tester, String name, String code) async {
  await tester.ensureVisible(field(name));
  await tester.pumpAndSettle();
  await tester.enterText(field(name), code);
  await tester.pumpAndSettle();
}

Future<void> fillProfilePin(WidgetTester tester) async {
  await input(tester, 'profile-pin', '۲۴۶۸');
  await input(tester, 'profile-confirm', '2468');
}

Future<void> submitPin(WidgetTester tester) async {
  await tester.ensureVisible(field('pin-submit'));
  await tester.pumpAndSettle();
  await tester.tap(field('pin-submit'));
  await tester.pumpAndSettle();
}

Future<void> enterFixture(WidgetTester tester) async {
  if (field('set-code').evaluate().isNotEmpty) {
    await input(tester, 'set-code', '۲۴۶۸');
    await input(tester, 'repeat-code', '2468');
    await submitPin(tester);
  } else if (field('entry-code').evaluate().isNotEmpty) {
    await input(tester, 'entry-code', '٢٤٦٨');
    await submitPin(tester);
  }
}
