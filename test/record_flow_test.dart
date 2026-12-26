import 'pin_fixture.dart';

import 'package:agah/app/app.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/features/records/labels.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder k(String name) => find.byKey(Key(name));
Future<void> touch(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  expect(k(name), findsOneWidget, reason: name);
  await tester.ensureVisible(k(name));
  await tester.pumpAndSettle();
  await tester.tap(k(name));
  await tester.pumpAndSettle();
}

void main() {
  for (final (role, lang) in [
    (Role.pupil, Language.fa),
    (Role.student, Language.en),
    (Role.teacher, Language.fa),
    (Role.principal, Language.ps),
    (Role.lecturer, Language.en),
  ]) {
    testWidgets('Academic records, ${role.name} in ${lang.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 1040);
      if (role == Role.principal) {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      }
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final db = AgahDatabase(NativeDatabase.memory());
      final t = Strings(lang);
      await db.saveProfile(
        Profile(
          name: 'A',
          role: role,
          language: lang,
          detail: 'Math',
          grades: role == Role.pupil || role == Role.teacher ? [10] : [],
        ),
      );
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
      await touch(tester, 'open-exams');
      if (role.managesGroup) {
        await touch(tester, 'create-group');
        await tester.enterText(k('group-title'), '10 A');
        await tester.enterText(k('group-names'), 'S01\nS02');
        await touch(tester, 'save-group');
        expect(find.text('10 A'), findsOneWidget);
      } else {
        expect(k('create-group'), findsNothing);
      }
      await touch(tester, 'new-record');
      await tester.enterText(k('record-subject'), 'Math');
      await tester.enterText(k('exam-title'), 'Midterm');
      await tester.enterText(k('max-score'), '۲۰');
      await tester.enterText(k('score-1'), '۲۱');
      await touch(tester, 'save-record');
      expect(find.textContaining(t.range), findsWidgets);
      await tester.enterText(k('score-1'), '۱۸٫۵');
      if (role.managesGroup) {
        await tester.ensureVisible(k('score-1'));
        await tester.pumpAndSettle();
        await tester.enterText(k('score-2'), '۰');
      }
      await touch(tester, 'save-record');
      expect(k('record-1'), findsOneWidget);
      await touch(tester, 'tab-scores');
      final percent = t.percent(role.managesGroup ? 0.4625 : 0.925);
      expect(find.text(percent), findsOneWidget);
      if (role.managesGroup) {
        await touch(tester, 'individual-report');
        await touch(tester, 'report-1');
        expect(find.text(t.percent(.925)), findsOneWidget);
      }
      await touch(tester, 'tab-attendance');
      await touch(tester, 'new-record');
      await tester.enterText(k('record-subject'), 'Math');
      await touch(tester, 'save-record');
      expect(find.text(t.noStatus), findsOneWidget);
      await touch(tester, 'status-1-absent');
      if (role.managesGroup) await touch(tester, 'present-all');
      await touch(tester, 'save-record');
      expect(k('record-2'), findsOneWidget);
      final data = await db.records.load(role);
      final roll = data.entries.firstWhere((e) => !e.exam);
      expect(roll.values[1], 1);
      if (role.managesGroup) expect(roll.values[2], 0);
      await touch(tester, 'record-2');
      await touch(tester, 'status-1-late');
      await touch(tester, 'save-record');
      expect(find.text(t.percent(1)), findsOneWidget);
      await touch(tester, 'tab-exams');
      await touch(tester, 'record-1');
      await touch(tester, 'delete-record');
      await touch(tester, 'confirm-record');
      expect(k('record-1'), findsNothing);
      expect((await db.read()).exams, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
  }
}
