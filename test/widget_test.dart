import 'package:agah/core/storage/database.dart';
import 'package:drift/native.dart';

import 'pin_fixture.dart';

import 'package:agah/app/app.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class TestStore implements PlannerStore {
  late final locks = AgahDatabase(NativeDatabase.memory());
  TestStore() {
    addTearDown(locks.close);
  }
  Planner value = const Planner();
  bool readError = false, writeError = false;
  @override
  Future<Planner> read() async {
    if (readError) throw StateError('unable to read');
    return value;
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    if (writeError) throw StateError('unable to save');
    value = Planner(
      profile: profile,
      lessons: value.lessons,
      tasks: value.tasks,
      alerts: value.alerts,
    );
  }

  @override
  Future<void> saveLesson(Lesson l) async {
    final next = Lesson(
      id: l.id ?? value.lessons.length + 1,
      title: l.title,
      day: l.day,
      start: l.start,
      end: l.end,
      group: l.group,
    );
    value = Planner(
      profile: value.profile,
      tasks: value.tasks,
      alerts: value.alerts,
      lessons: [...value.lessons.where((s) => s.id != next.id), next],
    );
  }

  @override
  Future<void> removeLesson(int id) async {
    value = Planner(
      profile: value.profile,
      tasks: value.tasks,
      alerts: value.alerts,
      lessons: value.lessons.where((s) => s.id != id).toList(),
    );
  }

  int taskId = 0;
  final tokens = <String>{};
  void update(List<DayTask> tasks, [AlertPrefs? settings]) {
    if (writeError) throw StateError('unable to save');
    value = Planner(
      profile: value.profile,
      lessons: value.lessons,
      tasks: tasks,
      alerts: settings ?? value.alerts,
    );
  }

  @override
  Future<void> saveTask(DayTask t) async {
    update([
      ...value.tasks.where((x) => x.id != t.id),
      DayTask(
        id: t.id ?? (++taskId),
        title: t.title,
        subject: t.subject,
        date: t.date,
        minute: t.minute,
        priority: t.priority,
        done: t.done,
      ),
    ]);
  }

  @override
  Future<void> removeTask(int id) async =>
      update(value.tasks.where((t) => t.id != id).toList());
  @override
  Future<void> setDone(int id, bool done) async =>
      update([for (final t in value.tasks) t.id == id ? t.withDone(done) : t]);
  @override
  Future<void> saveAlerts(AlertPrefs prefs) async => update(value.tasks, prefs);
  @override
  Future<bool> claimAlert(String key, DateTime at) async => tokens.add(key);

  @override
  Future<void> clear() async {
    value = const Planner();
  }
}

Finder by(String key) => find.byKey(Key(key));

Future<void> tap(WidgetTester tester, String key) async {
  await tester.pumpAndSettle();
  final target = by(key);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> mount(WidgetTester tester, TestStore store) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        pinVaultProvider.overrideWithValue(testVault(store.locks)),
      ],
      child: const AgahApp(),
    ),
  );
  await tester.pumpAndSettle();
  await enterFixture(tester);
}

Future<void> choose(WidgetTester tester, Language l, Role r) async {
  await tap(tester, 'start');
  await tap(tester, 'lang-${l.name}');
  expect(
    Directionality.of(tester.element(by('continue'))),
    l == Language.en ? TextDirection.ltr : TextDirection.rtl,
  );
  await tap(tester, 'continue');
  expect(tester.widget<FilledButton>(by('continue')).onPressed, isNull);
  await tap(tester, 'role-${r.name}');
  await tap(tester, 'continue');
}

void main() {
  for (final (role, l) in [
    (Role.pupil, Language.ps),
    (Role.teacher, Language.fa),
    (Role.lecturer, Language.en),
    (Role.student, Language.fa),
    (Role.principal, Language.ps),
  ]) {
    testWidgets('Onboarding on a phone for ${role.name} in ${l.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = TestStore();
      await mount(tester, store);
      expect(find.text('Get Started'), findsOneWidget);
      await choose(tester, l, role);
      await tester.enterText(by('name'), '  Noor  ');
      if (role == Role.teacher) {
        await tester.enterText(by('detail'), 'ریاضی');
        for (final n in [12, 10, 11]) {
          await tap(tester, 'grade-$n');
        }
      }
      if (role == Role.pupil) {
        await tap(tester, 'grade-10');
        await tap(tester, 'grade-11');
      }
      await fillProfilePin(tester);
      await tap(tester, 'continue');
      expect(store.value.profile!.name, 'Noor');
      expect(store.value.profile!.language, l);
      expect(store.value.profile!.role, role);
      if (role == Role.teacher) {
        expect(store.value.profile!.grades, [10, 11, 12]);
      }
      if (role == Role.pupil) {
        expect(store.value.profile!.grades, [11]);
      }
      expect(find.text(Strings(l).greeting('Noor')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await mount(tester, store);
      expect(by('greeting'), findsOneWidget);
      expect(by('start'), findsNothing);
    });
  }
  testWidgets('Missing fields, save failure, back navigation and retry', (
    tester,
  ) async {
    final store = TestStore()..writeError = true;
    await mount(tester, store);
    await choose(tester, Language.en, Role.teacher);
    await tap(tester, 'continue');
    expect(find.text('Please fill in this field.'), findsNWidgets(2));
    expect(find.text('Select a grade to continue.'), findsOneWidget);
    await tester.enterText(by('name'), 'Noor');
    await tester.enterText(by('detail'), 'Math');
    await tap(tester, 'grade-10');
    await tap(tester, 'back');
    await tap(tester, 'continue');
    await fillProfilePin(tester);
    await tap(tester, 'continue');
    expect(find.textContaining('Could not save'), findsOneWidget);
    store.writeError = false;
    await tap(tester, 'continue');
    expect(store.value.profile!.name, 'Noor');
    expect(store.value.profile!.grades, [10]);
  });
  testWidgets('A failed read is retried, never treated as an empty profile', (
    tester,
  ) async {
    final store = TestStore()..readError = true;
    await mount(tester, store);
    expect(by('start'), findsNothing);
    store.readError = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(by('start'), findsOneWidget);
  });
  testWidgets(
    'Teacher can add, edit and delete a session and change language',
    (tester) async {
      final store = TestStore();
      await store.saveProfile(
        const Profile(
          name: 'A',
          role: Role.teacher,
          language: Language.fa,
          grades: [10, 11, 12],
          detail: 'ریاضی',
        ),
      );
      await mount(tester, store);
      await tap(tester, 'day-1');
      await tap(tester, 'add-lesson');
      await tester.enterText(by('from'), '۰۸:۰۰');
      await tester.enterText(by('to'), '۰۹:۰۰');
      await tester.enterText(by('group'), '10A');
      await tap(tester, 'save-lesson');
      expect(store.value.lessons.single.day, 1);
      expect(store.value.lessons.single.title, 'ریاضی');
      await tap(tester, 'add-lesson');
      await tester.enterText(by('from'), '08:30');
      await tester.enterText(by('to'), '09:45');
      await tap(tester, 'save-lesson');
      expect(find.textContaining('تداخل'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(tester, 'edit-profile');
      await tap(tester, 'lang-en');
      await tap(tester, 'continue');
      await tap(tester, 'continue');
      await tester.enterText(by('name'), 'Amina');
      await tap(tester, 'continue');
      expect(find.text('Hi, Amina'), findsOneWidget);
      expect(store.value.lessons.single.group, '10A');
      await tap(tester, 'day-1');
      await tap(tester, 'lesson-1');
      await tester.enterText(by('to'), '10:00');
      await tap(tester, 'save-lesson');
      expect(store.value.totalMinutes, 120);
      await tap(tester, 'lesson-1');
      await tap(tester, 'remove-lesson');
      await tap(tester, 'confirm-delete');
      expect(store.value.lessons, isEmpty);
      await tap(tester, 'reset');
      await tap(tester, 'confirm-delete');
      expect(by('start'), findsOneWidget);
    },
  );

  testWidgets(
    'Small screen in dark mode, cancelled edit keeps profile and direction',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final store = TestStore();
      await store.saveProfile(
        const Profile(
          name: 'امین',
          role: Role.pupil,
          language: Language.fa,
          grades: [8],
        ),
      );
      await mount(tester, store);
      expect(
        Theme.of(tester.element(by('greeting'))).brightness,
        Brightness.dark,
      );
      await tap(tester, 'edit-profile');
      await tap(tester, 'lang-en');
      await tap(tester, 'cancel-edit');
      expect(
        Directionality.of(tester.element(by('greeting'))),
        TextDirection.rtl,
      );
      expect(store.value.profile!.language, Language.fa);
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in Language.values) {
    testWidgets(
      'Tasks, calendar picker and reminders on small screens in ${language.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 660);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = TestStore();
        await store.saveProfile(
          Profile(
            name: 'Farah',
            language: language,
            role: Role.teacher,
            grades: [10, 11],
            detail: 'ریاضی',
          ),
        );
        await mount(tester, store);
        await tap(tester, 'add-task');
        await tap(tester, 'save-task');
        expect(store.value.tasks, isEmpty);
        await tester.enterText(by('task-title'), 'تمرین در خانه');
        await tester.enterText(by('task-time'), '۲۵:۰۱');
        await tap(tester, 'save-task');
        expect(store.value.tasks, isEmpty);
        expect(find.text(Strings(language).checkTime), findsOneWidget);
        await tester.enterText(by('task-time'), '۱۶:۴۵');
        await tap(tester, 'priority');
        await tap(tester, 'pick-date');
        // Dari and Pashto start on the Afghan solar calendar.
        final picker = language == Language.en
            ? find.byType(DatePickerDialog)
            : by('date-ok');
        expect(picker, findsOneWidget);
        if (language != Language.en) {
          expect(by('month'), findsOneWidget);
          expect(by('year'), findsOneWidget);
        }
        Navigator.of(tester.element(picker)).pop();
        await tester.pumpAndSettle();
        await tap(tester, 'due-tomorrow');
        await tap(tester, 'save-task');
        expect(store.value.tasks.single.priority, isTrue);
        expect(store.value.tasks.single.minute, 1005);
        await tap(tester, 'all-tasks');
        await tap(tester, 'filter-later');
        await tap(tester, 'task-1');
        await tap(tester, 'due-today');
        await tester.ensureVisible(by('task-time-clear'));
        await tester.pumpAndSettle();
        await tester.tap(by('task-time-clear'));
        await tester.pumpAndSettle();
        await tap(tester, 'save-task');
        await tap(tester, 'filter-today');
        await tap(tester, 'done-1');
        expect(store.value.tasks.single.done, isTrue);
        await tap(tester, 'filter-done');
        await tap(tester, 'done-1');
        expect(store.value.tasks.single.done, isFalse);
        await tap(tester, 'filter-open');
        await tap(tester, 'task-1');
        await tap(tester, 'remove-task');
        await tap(tester, 'confirm-task-delete');
        expect(store.value.tasks, isEmpty);
        await tap(tester, 'tasks-back');
        await tap(tester, 'reminders');
        await tap(tester, 'task-alerts');
        await tap(tester, 'save-alerts');
        expect(store.value.alerts.tasks, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('A timed task creates one dismissible in-app notice', (
    tester,
  ) async {
    final store = TestStore();
    await store.saveProfile(
      const Profile(name: 'A', language: Language.fa, role: Role.student),
    );
    final now = DateTime.now();
    await store.saveTask(
      DayTask(title: 'Demo', date: now, minute: minuteOf(now)),
    );
    await mount(tester, store);
    expect(by('dismiss-alert'), findsOneWidget);
    await tap(tester, 'dismiss-alert');
    await tester.pumpWidget(const SizedBox());
    await mount(tester, store);
    expect(by('dismiss-alert'), findsNothing);
  });
}
