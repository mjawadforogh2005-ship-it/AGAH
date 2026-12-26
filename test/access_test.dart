import 'dart:io';

import 'package:agah/app/app.dart';
import 'package:agah/core/storage/backup_store.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/pin_vault.dart';
import 'package:agah/core/models/planner.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'pin_fixture.dart';
import 'widget_test.dart' show choose;
import 'design_test.dart' show press, k, fixture;

Future<void> start(WidgetTester tester, AgahDatabase db) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(345, 719);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        pinVaultProvider.overrideWithValue(testVault(db)),
      ],
      child: const AgahApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> background(WidgetTester t) async {
  for (final l in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(l);
    await t.pump();
  }
  await t.pumpAndSettle();
}

void main() {
  test('Four digits required with all three numeral sets', () {
    expect(asciiPin('۳4٥۰'), '3450');
    for (final bad in ['', '123', '34567', '5㊀٥7', '۳۵۶a', '1234\n']) {
      expect(validPin(bad), isFalse);
    }
  });
  testWidgets(
    'Mandatory PIN on last step, confirmation, role, change, wrong and correct code',
    (tester) async {
      final db = await fixture();
      await start(tester, db);
      await choose(tester, Language.fa, Role.principal);
      await tester.enterText(k('name'), 'تست');
      await tester.pumpAndSettle();
      await tester.ensureVisible(k('profile-confirm'));
      await tester.pumpAndSettle();
      await press(tester, 'continue');
      expect((await db.read()).profile, isNull);
      expect(find.text('چهار رقم وارد کن.'), findsNWidgets(2));
      await input(tester, 'profile-pin', '۰۴۵۲');
      await input(tester, 'profile-confirm', '۰۴۵۳');
      await press(tester, 'continue');
      expect(find.text('دو کد یکسان نیستند.'), findsOneWidget);
      expect((await db.read()).profile, isNull);
      await input(tester, 'profile-confirm', '0452');
      await press(tester, 'continue');
      expect(k('greeting'), findsOneWidget);
      await press(tester, 'change-pin');
      await input(tester, 'entry-code', '9999');
      await input(tester, 'set-code', '8627');
      await input(tester, 'repeat-code', '8627');
      await submitPin(tester);
      expect(k('entry-code'), findsOneWidget);
      await input(tester, 'entry-code', '٠٤٥٢');
      await submitPin(tester);
      await press(tester, 'lock-now');
      expect(k('greeting'), findsNothing);
      await input(tester, 'entry-code', '0452');
      await submitPin(tester);
      expect(k('entry-code'), findsOneWidget);
      await input(tester, 'entry-code', '۸۶۲۷');
      await submitPin(tester);
      expect(k('greeting'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Cold start and opt-in locking protect nested routes, Home keeps a warm session',
    (tester) async {
      final db = await fixture(role: Role.teacher, language: Language.ps);
      await start(tester, db);
      expect(k('greeting'), findsNothing);
      expect(k('set-code'), findsOneWidget);
      await enterFixture(tester);
      await tester.pumpWidget(const SizedBox());
      await start(tester, db);
      expect(k('entry-code'), findsOneWidget);
      expect(find.textContaining('Farah'), findsNothing);
      await enterFixture(tester);
      await press(tester, 'open-attendance');
      expect(k('create-group'), findsOneWidget);
      await background(tester);
      expect(k('create-group'), findsOneWidget);
      expect(k('entry-code'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await press(tester, 'time-lock');
      await press(tester, 'lock-on-leave');
      await press(tester, 'time-done');
      expect((await db.readOptions())['lockOnLeave'], true);
      await press(tester, 'open-attendance');
      await background(tester);
      expect(k('create-group'), findsNothing);
      expect(k('entry-code'), findsOneWidget);
      await enterFixture(tester);
      expect(k('create-group'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('Real device verifier, no clear PIN column, retry delay across restart and backup isolation', () async {
    final temp = await Directory.systemTemp.createTemp('agah-access-');
    addTearDown(() => temp.delete(recursive: true));
    AgahDatabase open() =>
        AgahDatabase(NativeDatabase(File('${temp.path}/data.sqlite')));
    final db = open();
    final real = PinVault(db);
    await real.enroll(
      '۹۳۰۷',
      saveProfile: () => db.saveProfile(
        const Profile(name: 'Demo', language: Language.fa, role: Role.custom),
      ),
    );
    final row =
        (await db.customSelect('SELECT * FROM local_pin_v1').getSingle()).data;
    expect(row.keys.toSet(), {
      'id',
      'salt',
      'verifier',
      'attempts',
      'until_ms',
    });
    expect(row['verifier'], isNot('9307'));
    await db.close();
    final reopened = open();
    expect(await PinVault(reopened).verify('9307'), isTrue);
    final mock = testVault(reopened);
    for (int i = 0; i < 5; i++) {
      expect(await mock.verify('9000'), isFalse);
    }
    await reopened.close();
    final fresh = open();
    var closed = false;
    addTearDown(() async {
      if (!closed) await fresh.close();
    });
    final time = DateTime.now();
    final vault = testVault(fresh, now: () => time);
    expect(await vault.remaining(), inInclusiveRange(27, 30));
    expect(await vault.verify('9307'), isFalse);
    await expectLater(vault.enroll('1357'), throwsA(anything));
    const pass = 'fixture protected backup';
    final encrypted = await BackupStore(fresh).export(pass);
    await fresh.close();
    closed = true;
    final destination = AgahDatabase(NativeDatabase.memory());
    addTearDown(destination.close);
    final service = BackupStore(destination);
    await service.restore(await service.review(encrypted, pass));
    expect((await destination.read()).profile!.name, 'Demo');
    expect(await testVault(destination).exists(), isFalse);
    await testVault(destination).enroll('0246');
    await service.restore(await service.review(encrypted, pass));
    expect(await testVault(destination).verify('0246'), isTrue);
    await destination.clear();
    expect(await testVault(destination).exists(), isFalse);
  }, timeout: const Timeout(Duration(minutes: 3)));
  test(
    'Five bad attempts, expiry, reset counter, no removal of local records',
    () async {
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var now = DateTime(2026, 12, 22);
      final vault = testVault(db, now: () => now);
      await vault.enroll(
        '0678',
        saveProfile: () => db.saveProfile(
          const Profile(name: 'S', language: Language.ps, role: Role.student),
        ),
      );
      for (int i = 0; i < 5; i++) {
        expect(await vault.verify('2457'), isFalse);
      }
      expect(await vault.remaining(), 30);
      expect(await vault.verify('0678'), isFalse);
      now = now.add(const Duration(seconds: 31));
      expect(await vault.verify('0678'), isTrue);
      expect(await vault.verify('0000'), isFalse);
      expect(await vault.remaining(), 0);
      expect((await db.read()).profile!.name, 'S');
    },
  );
}
