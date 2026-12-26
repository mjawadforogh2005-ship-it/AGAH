import 'pin_fixture.dart';

import 'package:agah/app/app.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/backup_cipher.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/features/backup/labels.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder k(String id) => find.byKey(Key(id));
Future<void> tap(WidgetTester t, String id) async {
  await t.ensureVisible(k(id));
  await t.pumpAndSettle();
  await t.tap(k(id));
  await t.pumpAndSettle();
}

Future<void> mount(WidgetTester tester, AgahDatabase db) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 665);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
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
  await enterFixture(tester);
}

void main() {
  testWidgets(
    'Fresh install can choose the restore language without a new profile',
    (tester) async {
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await mount(tester, db);
      await tap(tester, 'welcome-restore');
      for (final l in Language.values) {
        await tap(tester, 'backup-${l.name}');
        expect(find.text(Strings(l).chooseBackup), findsOneWidget);
        expect(k('new-backup'), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect((await db.read()).profile, isNull);
      expect(k('start'), findsOneWidget);
    },
  );
  for (final language in Language.values) {
    testWidgets(
      'Backup language, selection, password validation and cancel ${language.name}',
      (tester) async {
        if (language == Language.ps) {
          tester.platformDispatcher.platformBrightnessTestValue =
              Brightness.dark;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
        }
        final db = AgahDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.saveProfile(
          Profile(name: 'A', language: language, role: Role.student),
        );
        await mount(tester, db);
        final t = Strings(language);
        await tap(tester, 'backups');
        expect(find.text(t.fullFile), findsOneWidget);
        await tap(tester, 'new-backup');
        await tap(tester, 'include-books');
        expect(find.text(t.lightFile), findsOneWidget);
        await tap(tester, 'export-backup');
        expect(find.text(t.issue(BackupProblem.password)), findsOneWidget);
        await tester.enterText(k('backup-password'), 'long password');
        await tester.enterText(k('repeat-password'), 'different password');
        await tap(tester, 'export-backup');
        expect(find.text(t.differentPass), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(k('new-backup'), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(k('backups'), findsOneWidget);
        expect((await db.read()).profile!.name, 'A');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
