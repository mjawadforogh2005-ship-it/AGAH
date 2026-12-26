import 'package:agah/app/theme.dart';
import 'package:agah/core/localization/pashto.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/features/dashboard/overview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show TestStore, mount, tap, by;

void main() {
  const key = Key('focus-session');
  for (final (language, role, title, label) in [
    (Language.fa, Role.teacher, 'تقسیم اوقات من', 'افزودن درس'),
    (Language.ps, Role.pupil, 'زما مهالوېش', 'درس زیاتول'),
    (Language.fa, Role.principal, 'تقسیم اوقات من', 'افزودن فعالیت'),
    (Language.en, Role.student, 'My timetable', 'Add lesson'),
    (Language.ps, Role.lecturer, 'زما مهالوېش', 'درس زیاتول'),
  ]) {
    testWidgets(
      'Empty schedule in ${language.name}, ${role.name} at 200% on small phone',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 800);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final calls = <Lesson?>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: agahTheme(Brightness.dark),
            locale: Locale(language.name),
            supportedLocales: const [Locale('fa'), Locale('ps'), Locale('en')],
            localizationsDelegates: const [
              PashtoControlsDelegate(),
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: TodayOverview(
                    plan: Planner(
                      profile: Profile(
                        role: role,
                        name: 'Noor',
                        language: language,
                      ),
                    ),
                    now: DateTime(2026, 12, 22, 8),
                    openLesson: calls.add,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text(title), findsOneWidget);
        expect(find.text(label), findsOneWidget);
        expect(tester.takeException(), isNull);
        final control = find.byKey(key);
        expect(tester.getSize(control).width, greaterThan(235));
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        await tester.tap(control);
        expect(calls, [null]);
      },
    );
  }
  const profile = Profile(
    role: Role.teacher,
    name: 'Noor',
    language: Language.fa,
    detail: 'ریاضی',
    grades: [10],
  );
  testWidgets('The mint button opens the add form in the real dashboard', (
    tester,
  ) async {
    final store = TestStore();
    await store.saveProfile(profile);
    await mount(tester, store);
    await tap(tester, 'focus-session');
    expect(by('save-lesson'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final hour in [7, 8, 9]) {
    testWidgets('Before, during and after a scheduled lesson at $hour', (
      tester,
    ) async {
      const lesson = Lesson(
        id: 7,
        title: 'ریاضی',
        group: 'صنف دهم',
        day: DateTime.tuesday,
        start: 480,
        end: 540,
      );
      final selected = <Lesson?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: agahTheme(Brightness.light),
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TodayOverview(
                plan: const Planner(profile: profile, lessons: [lesson]),
                now: DateTime(2026, 12, 22, hour, 30),
                openLesson: selected.add,
              ),
            ),
          ),
        ),
      );
      expect(find.text('ریاضی · صنف دهم'), findsOneWidget);
      expect(find.text('افزودن درس'), findsNothing);
      expect(
        find.byType(LinearProgressIndicator),
        hour == 8 ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.byKey(key));
      await tester.tap(find.text('ریاضی · صنف دهم'));
      expect(selected, [lesson, lesson]);
      expect(tester.takeException(), isNull);
    });
  }
}
