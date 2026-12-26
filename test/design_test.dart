import 'pin_fixture.dart';

import 'package:agah/app/app.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/features/assistant/intent.dart';
import 'package:agah/features/assistant/advisor.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Finder k(String key) => find.byKey(Key(key));
Future<void> press(WidgetTester tester, String key) async {
  final f = k(key);
  expect(f, findsOneWidget, reason: key);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> boot(
  WidgetTester tester,
  AgahDatabase db, {
  double width = 360,
  double height = 740,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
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

Future<AgahDatabase> fixture({
  Role? role,
  Language language = Language.fa,
}) async {
  final db = AgahDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  if (role != null) {
    await db.saveProfile(
      Profile(
        role: role,
        language: language,
        name: 'Farah',
        detail: 'Geometry',
        grades: role == Role.pupil
            ? [10]
            : role == Role.teacher
            ? [10, 11, 12]
            : [],
      ),
    );
    await db.saveLesson(
      Lesson(
        title: 'Mathematics',
        day: DateTime.now().weekday,
        start: 420,
        end: 470,
        group: '10 A',
      ),
    );
  }
  return db;
}

void main() {
  for (final (role, lang, topic) in [
    (Role.pupil, Language.ps, Topic.practice),
    (Role.teacher, Language.fa, Topic.prepare),
    (Role.principal, Language.en, Topic.attendance),
    (Role.student, Language.fa, Topic.plan),
    (Role.lecturer, Language.ps, Topic.scores),
  ]) {
    testWidgets('Personal shortcut and adaptive navigation for ${role.name}', (
      tester,
    ) async {
      final db = await fixture(role: role, language: lang);
      await boot(
        tester,
        db,
        width: role == Role.lecturer ? 1120 : 320,
        height: 638,
      );
      await press(tester, 'nav-week');
      expect(k('greeting'), findsNothing);
      expect(k('lesson-1'), findsOneWidget);
      await press(tester, 'nav-today');
      await press(tester, 'role-tool');
      expect(k('clear-chat'), findsOneWidget);
      expect(find.text(Strings(lang).label(topic)), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'nav-tasks');
      expect(k('tasks-back'), findsOneWidget);
      await press(tester, 'tasks-back');
      expect((await db.read()).tasks, isEmpty);
      expect((await db.read()).lessons.single.group, '10 A');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Switch appearance, restart and return to device setting', (
    tester,
  ) async {
    final db = await fixture();
    await boot(tester, db);
    await press(tester, 'appearance');
    await press(tester, 'mode-dark');
    expect(await db.readAppearance(), 'dark');
    expect(Theme.of(tester.element(k('start'))).brightness, Brightness.dark);
    await tester.pumpWidget(const SizedBox());
    await boot(tester, db, width: 1120, height: 740);
    expect(Theme.of(tester.element(k('start'))).brightness, Brightness.dark);
    await press(tester, 'appearance');
    await press(tester, 'mode-light');
    expect(Theme.of(tester.element(k('start'))).brightness, Brightness.light);
    await press(tester, 'appearance');
    await press(tester, 'mode-system');
    expect(await db.readAppearance(), 'system');
    expect(tester.takeException(), isNull);
  });
  for (final lang in Language.values) {
    testWidgets('Welcome, RTL and a wider text scale in ${lang.name}', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.34;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await fixture();
      await boot(tester, db, width: 320, height: 580);
      await press(tester, 'welcome-${lang.name}');
      expect(
        Directionality.of(tester.element(k('start'))),
        lang == Language.en ? TextDirection.ltr : TextDirection.rtl,
      );
      await press(tester, 'start');
      expect(find.text(Strings(lang).language), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'Schedule survives rotation and open PDF library returns to dashboard',
    (tester) async {
      final db = await fixture(role: Role.teacher);
      await boot(tester, db, width: 1280, height: 810);
      await press(tester, 'nav-week');
      await press(tester, 'day-3');
      tester.view.physicalSize = const Size(340, 750);
      await tester.pumpAndSettle();
      await press(tester, 'add-lesson');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'nav-today');
      await press(tester, 'library');
      expect(k('import-file'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(k('greeting'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Week chart sums lesson minutes after tapping a day', (
    tester,
  ) async {
    final db = await fixture(role: Role.teacher);
    final day = DateTime.now().weekday;
    await db.saveLesson(
      Lesson(title: 'Reading', day: day, start: 600, end: 645),
    );
    await boot(tester, db, width: 320, height: 640);
    await press(tester, 'nav-week');
    expect(
      tester.widget<Text>(k('selected-duration')).data,
      contains(const Strings(Language.fa).duration(95)),
    );
    await press(tester, 'day-${day % 7 + 1}');
    expect(
      tester.widget<Text>(k('selected-duration')).data,
      contains(const Strings(Language.fa).duration(0)),
    );
    expect(k('lesson-2'), findsNothing);
    await press(tester, 'day-$day');
    expect(k('lesson-2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Only visible task rows built for a list of 500 entries', (
    tester,
  ) async {
    final db = await fixture(role: Role.teacher);
    await db.customStatement("""
       WITH RECURSIVE seq(n) AS (VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<500)
       INSERT INTO daily_tasks(id,title,subject,due_day,minute,priority,done)
         SELECT n,'Assignment '||n,'Geometry',20270201,-1,0,0 FROM seq""");
    await boot(tester, db, width: 375, height: 760);
    await press(tester, 'nav-tasks');
    expect((await db.read()).tasks.length, 500);
    expect(k('task-1'), findsOneWidget);
    expect(k('task-500'), findsNothing);
    expect(find.byType(Checkbox).evaluate().length, lessThan(35));
    await press(tester, 'done-1');
    expect(k('task-1'), findsNothing);
    await press(tester, 'filter-done');
    expect(k('task-1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Offline subject filter with Arabic and Dari spelling', (
    tester,
  ) async {
    final db = await fixture(role: Role.teacher);
    await boot(tester, db, width: 320, height: 710);
    await press(tester, 'library');
    await tester.tap(find.text('کتاب‌های معارف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 180));
    });
    await tester.pumpAndSettle();
    await tester.enterText(k('catalog-search'), 'رياضي');
    await tester.pumpAndSettle();
    expect(find.text('ریاضی'), findsOneWidget);
    expect(find.text('تاریخ'), findsNothing);
    await press(tester, 'catalog-clear');
    expect(find.text('تاریخ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
