import 'dart:convert';
import 'dart:io';

import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/library_store.dart';
import 'package:agah/features/daily/calendar.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const user = Profile(
    name: 'F',
    role: Role.teacher,
    language: Language.fa,
    detail: 'Math',
    grades: [10, 11],
  );
  const math = Lesson(
    id: 1,
    title: 'Math',
    group: '10 A',
    day: 1,
    start: 480,
    end: 540,
  );
  final mon = DateTime(2026, 12, 14, 8);
  const plan = Planner(profile: user, lessons: [math]);
  test(
    'Current and following lessons respect both boundaries and wrap the week',
    () {
      expect(plan.current(DateTime(2026, 12, 14, 7, 59)), isNull);
      expect(plan.current(mon), math);
      expect(plan.current(DateTime(2026, 12, 14, 9)), isNull);
      expect(plan.following(mon)!.start, DateTime(2026, 12, 21, 8));
      expect(plan.following(DateTime(2026, 12, 13, 23, 59))!.start, mon);
      const withSecond = Planner(
        lessons: [
          Lesson(day: 1, title: 'Science', start: 540, end: 615),
          math,
        ],
      );
      expect(withSecond.following(mon)!.lesson.title, 'Science');
      expect(const Planner().following(mon), isNull);
    },
  );
  test(
    'Lead, late cutoff, disabling and midnight all follow local wall time',
    () {
      expect(alertsDue(plan, DateTime(2026, 12, 14, 7, 49)), isEmpty);
      expect(
        alertsDue(plan, DateTime(2026, 12, 14, 7, 50)).single.title,
        'Math',
      );
      expect(alertsDue(plan, DateTime(2026, 12, 14, 8, 2)), isEmpty);
      expect(
        alertsDue(
          const Planner(lessons: [math], alerts: AlertPrefs(lead: -1)),
          mon,
        ),
        isEmpty,
      );
      const midnight = Planner(
        lessons: [Lesson(id: 6, title: 'New day', day: 5, start: 5, end: 40)],
      );
      final dayBefore = DateTime(2026, 12, 31, 23, 55);
      final next = DateTime(2027, 1, 1, 0, 5);
      expect(
        alertsDue(midnight, dayBefore).single.key,
        alertsDue(midnight, next).single.key,
      );
      expect(alertsDue(midnight, dayBefore).single.when, next);
      expect(
        alertsDue(midnight, DateTime(2027, 1, 8, 0, 5)).single.key,
        isNot(alertsDue(midnight, next).single.key),
      );
    },
  );
  test('Tasks are not lost after midnight, and untimed or completed items never ring', () {
    final d = DateTime(2026, 12, 14);
    final task = DayTask(id: 1, title: 'Timed', date: d, minute: 480);
    final tasks = [
      task,
      DayTask(id: 2, title: 'Untimed', date: d),
      DayTask(id: 3, title: 'Later', date: onDate(d, 0, 1)),
      task.withDone(true),
    ];
    final snapshot = Planner(tasks: tasks);
    expect(alertsDue(snapshot, mon).single.title, 'Timed');
    expect(
      alertsDue(
        Planner(tasks: tasks, alerts: const AlertPrefs(tasks: false)),
        mon,
      ),
      isEmpty,
    );
    expect(snapshot.taskList(TaskView.overdue, mon), isEmpty);
    expect(snapshot.taskList(TaskView.today, mon), hasLength(3));
    expect(snapshot.taskList(TaskView.later, mon), hasLength(1));
    expect(
      snapshot.taskList(TaskView.overdue, DateTime(2026, 12, 14, 23, 59)),
      [task],
    );
    expect(
      snapshot.taskList(TaskView.overdue, DateTime(2026, 12, 15)),
      hasLength(2),
    );
    expect(snapshot.taskList(TaskView.done, mon), hasLength(1));
    expect(alertsDue(snapshot, DateTime(2026, 12, 14, 8, 6)), isEmpty);
  });
  test('Calendar uses CRLF, escaped UTF-8, weekly sessions, future open tasks and alarms', () {
    final name = 'فزیک، ${'آگاه ' * 28}, نمونه;\\n\nیادداشت';
    final output = calendarFile(
      Planner(
        lessons: [math],
        tasks: [
          DayTask(id: 1, title: name, date: mon, minute: 600),
          DayTask(id: 2, title: 'All day', date: mon),
          DayTask(id: 3, title: 'Completed', date: mon, done: true),
          DayTask(id: 4, title: 'Old', date: mon, minute: 100),
        ],
      ),
      mon,
    )!;
    for (final line in output.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75));
    }
    final unfolded = output.replaceAll('\r\n ', '');
    expect(unfolded, contains(r'\, نمونه\;\\n\nیادداشت'));
    expect(
      output,
      contains('DTSTART:20261214T080000\r\nDTEND:20261214T090000'),
    );
    expect(output, contains('RRULE:FREQ=WEEKLY'));
    expect(output, contains('TRIGGER:-PT10M'));
    expect(output, contains('TRIGGER:PT0M'));
    expect(output, contains('DTSTART;VALUE=DATE:20261214'));
    expect(output, contains('DTEND;VALUE=DATE:20261215'));
    expect(output, isNot(contains('Old')));
    expect(output, isNot(contains('Completed')));
    expect(calendarFile(const Planner(), mon), isNull);
  });
  test('Version 2 database retains profile, lesson, PDF, page, note and teaching progress', () async {
    final dir = await Directory.systemTemp.createTemp('agah4');
    final file = File('${dir.path}/agah.sqlite');
    final prev = AgahDatabase(NativeDatabase(file));
    try {
      await prev.saveProfile(user);
      await prev.saveLesson(
        const Lesson(title: 'Math', day: 1, start: 480, end: 540),
      );
      final bytes = await File('assets/books/algebra-fa.pdf').readAsBytes();
      final (book, _) = await prev.library.add(
        title: 'Algebra',
        subject: 'Math',
        grade: 10,
        pages: 3,
        data: bytes,
      );
      await prev.library.remember(book.id, 2);
      await prev.library.annotate(book, 2, MarkType.note, text: 'فصل ۲');
      await prev.library.teach(book, '10 A', 2);
      for (final name in [
        'class_records',
        'learners',
        'study_groups',
        'daily_tasks',
        'alert_options',
        'delivered_alerts',
      ]) {
        await prev.customStatement('DROP TABLE $name');
      }
      await prev.customStatement('PRAGMA user_version=2');
    } finally {
      await prev.close();
    }
    final after = AgahDatabase(NativeDatabase(file));
    try {
      final stored = await after.read();
      expect(stored.profile!.grades, [10, 11]);
      expect(stored.totalMinutes, 60);
      expect(stored.tasks, isEmpty);
      expect(stored.alerts.lead, 10);
      final book = (await after.library.books()).single;
      expect(book.page, 2);
      expect(
        await after.library.load(book.id),
        await File('assets/books/algebra-fa.pdf').readAsBytes(),
      );
      expect((await after.library.marks(book.id)).single.body, 'فصل ۲');
      expect((await after.library.courses(book.id))['10 A'], 2);
      await after.saveTask(
        DayTask(
          title: '  Test  ',
          date: mon,
          minute: 505,
          subject: 'Math',
          priority: true,
        ),
      );
      await after.saveAlerts(
        const AlertPrefs(lead: 15, tasks: false, desktop: true),
      );
      final claims = await Future.wait([
        for (int i = 0; i < 3; i++) after.claimAlert('lesson/1', mon),
      ]);
      expect(claims.where((e) => e), hasLength(1));
    } finally {
      await after.close();
    }
    final db = AgahDatabase(NativeDatabase(file));
    try {
      final saved = await db.read();
      expect(saved.alerts.desktop, isTrue);
      expect(saved.alerts.tasks, isFalse);
      expect(saved.alerts.lead, 15);
      expect(await db.claimAlert('lesson/1', mon), isFalse);
      final item = saved.tasks.single;
      expect(item.title, 'Test');
      expect(item.minute, 505);
      expect(item.priority, isTrue);
      expect(dateKey(item.date), dateKey(mon));
      await db.setDone(item.id!, true);
      await db.saveTask(DayTask(id: item.id, title: 'Changed', date: mon));
      expect((await db.read()).tasks.single.done, isTrue);
      expect((await db.read()).tasks.single.minute, isNull);
      await db.setDone(item.id!, false);
      await db.removeTask(item.id!);
      expect((await db.read()).tasks, isEmpty);
      expect((await db.library.books()), hasLength(1));
      await db.saveTask(DayTask(title: 'Other', date: mon));
      await db.clear();
      final empty = await db.read();
      expect(empty.tasks, isEmpty);
      expect(empty.alerts.desktop, isFalse);
      expect(await db.library.books(), isEmpty);
      expect(
        await db.customSelect('SELECT * FROM delivered_alerts').get(),
        isEmpty,
      );
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });
  test('Invalid tasks and settings are rejected', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await expectLater(
      db.saveTask(DayTask(title: 'Missing profile', date: mon)),
      throwsStateError,
    );
    await db.saveProfile(user);
    await expectLater(
      db.saveTask(DayTask(title: '  ', date: mon)),
      throwsArgumentError,
    );
    await expectLater(
      db.saveTask(DayTask(title: 'X', date: mon, minute: 1440)),
      throwsArgumentError,
    );
    await expectLater(
      db.saveAlerts(const AlertPrefs(lead: -5)),
      throwsArgumentError,
    );
    await expectLater(db.setDone(999, true), throwsStateError);
  });
}
