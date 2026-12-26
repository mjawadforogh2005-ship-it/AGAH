import 'pin_fixture.dart';

import 'package:agah/app/app.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/features/assistant/advisor.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder by(String key) => find.byKey(Key(key));
Future<void> tap(WidgetTester tester, String key) async {
  await tester.pumpAndSettle();
  expect(by(key), findsOneWidget, reason: key);
  await tester.ensureVisible(by(key));
  await tester.pumpAndSettle();
  await tester.tap(by(key));
  await tester.pumpAndSettle();
}

void main() {
  for (final (role, lang) in [
    (Role.pupil, Language.ps),
    (Role.teacher, Language.fa),
    (Role.student, Language.en),
    (Role.lecturer, Language.ps),
    (Role.principal, Language.fa),
  ]) {
    testWidgets('Assistant flow ${role.name} in ${lang.name}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(role == Role.student ? 920 : 320, 690);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      if (role == Role.pupil) {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final t = Strings(lang);
      await db.saveProfile(
        Profile(
          name: 'Test',
          language: lang,
          role: role,
          detail: 'Algebra',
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
      await tap(tester, 'assistant');
      expect(by('ask-agenda'), findsOneWidget);
      await tester.enterText(by('ask-text'), '۲x + ۳ = ۱۱');
      await tap(tester, 'send-question');
      expect(find.text(t.number('x = 4')), findsOneWidget);
      await tap(tester, 'quick-menu');
      await tap(tester, 'ask-practice');
      await tap(tester, 'quiz-algebra');
      for (int i = 0; i < 5; i++) {
        await tap(tester, 'answer-0');
        await tap(tester, 'next-puzzle');
      }
      expect(by('again'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(tester, 'clear-chat');
      await tap(tester, 'ask-plan');
      await tap(tester, 'take-0');
      expect((await db.read()).tasks, isEmpty);
      await tap(tester, 'save-task');
      expect((await db.read()).tasks.length, 1);
      expect(find.text(t.added), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(tester, 'assistant');
      expect(by('clear-chat'), findsNothing);
      expect(
        (await db.customSelect('SELECT * FROM class_records').get()),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
