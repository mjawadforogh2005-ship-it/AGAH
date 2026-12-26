import 'dart:io';

import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/features/daily/calendar.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const teacher = Profile(
  name: 'A',
  language: Language.fa,
  role: Role.teacher,
  detail: 'ریاضی',
  grades: [10],
);
const student = Profile(name: 'B', language: Language.ps, role: Role.student);
final day = DateTime(2025, 12, 15);
ClassRecord row(
  int group,
  Map<int, int?> values, {
  bool exam = true,
  int? id,
  int? time = 480,
  int max = 10000,
  String name = 'Math',
  DateTime? date,
  String title = 'Test',
}) => ClassRecord(
  id: id,
  groupId: group,
  values: values,
  exam: exam,
  subject: name,
  title: exam ? title : '',
  maximum: exam ? max : 0,
  minute: time,
  date: date ?? day,
);

void main() {
  test('Decimal points in Dari, Arabic and English, including zero', () {
    expect(scoreUnits('۸۹٫۵'), 8950);
    expect(scoreUnits('١٧.٠٥'), 1705);
    expect(scoreUnits('0'), 0);
    expect(points(0), '0');
    expect(points(1780), '17.8');
    for (final bad in ['', '-4', '1.234', '1e3', '10001', '12.', 'NaN']) {
      expect(scoreUnits(bad), isNull);
    }
  });

  test('Weighted totals ignore blanks but count a recorded zero and do not round early', () {
    final rows = [
      row(1, {1: 1800, 2: 0}, max: 2000),
      row(1, {1: 6200, 2: null}, max: 8000),
      row(1, {1: null, 2: null}),
    ];
    expect(LearningTotals(rows, member: 1).score, .8);
    expect(LearningTotals(rows, member: 2).score, 0);
    expect(LearningTotals(rows).score, closeTo(80 / 120, 1e-10));
    expect(LearningTotals(rows).pending, 3);
    expect(LearningTotals(rows, member: 4).score, isNull);
  });
  test(
    'Late counts as present, excused and unmarked do not enter the denominator',
    () {
      final rows = [
        row(1, {1: 0, 2: 1, 3: 2, 4: 3, 5: null}, exam: false),
      ];
      expect(LearningTotals(rows).attendance, closeTo(2 / 3, 1e-8));
      expect(LearningTotals(rows, member: 2).attendance, 0);
      expect(LearningTotals(rows, member: 4).attendance, isNull);
      expect(LearningTotals(rows).unmarked, 1);
    },
  );
  test('Migration from phase four retains tasks, schedule, prefs and complete records on reopen', () async {
    final dir = await Directory.systemTemp.createTemp('phase5');
    final file = File('${dir.path}/local.db');
    final before = AgahDatabase(NativeDatabase(file));
    try {
      await before.saveProfile(teacher);
      await before.saveLesson(
        const Lesson(title: 'Math', day: 1, start: 480, end: 540),
      );
      await before.saveAlerts(const AlertPrefs(lead: 15));
      await before.saveTask(DayTask(title: 'old task', date: day));
      for (final table in ['class_records', 'learners', 'study_groups']) {
        await before.customStatement('DROP TABLE $table');
      }
      await before.customStatement('PRAGMA user_version=3');
    } finally {
      await before.close();
    }
    final db = AgahDatabase(NativeDatabase(file));
    try {
      final plan = await db.read();
      expect(plan.tasks.single.title, 'old task');
      expect(plan.alerts.lead, 15);
      expect(plan.totalMinutes, 60);
      final group = await db.records.saveGroup(Role.teacher, '10 A', [
        'A',
        'B',
      ]);
      await db.records.save(
        Role.teacher,
        row(group, {1: 1725, 2: 0}, max: 2000),
      );
      await db.records.save(
        Role.teacher,
        row(group, {1: 2, 2: null}, exam: false),
      );
    } finally {
      await db.close();
    }
    final after = AgahDatabase(NativeDatabase(file));
    try {
      final data = await after.records.load(Role.teacher);
      expect(data.entries.length, 2);
      expect(data.people.map((p) => p.label), ['A', 'B']);
      expect(data.entries.firstWhere((e) => e.exam).values, {1: 1725, 2: 0});
      expect(LearningTotals(data.entries, member: 1).attendance, 1);
      expect((await after.read()).exams.single.label, contains('10 A'));
      await after.clear();
      for (final table in ['class_records', 'learners', 'study_groups']) {
        expect(await after.customSelect('SELECT * FROM $table').get(), isEmpty);
      }
    } finally {
      await after.close();
      await dir.delete(recursive: true);
    }
  });
  test('Old rosters stay attached, new members can join a scheduled exam and status changes persist', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.saveProfile(teacher);
    const r = Role.teacher;
    final records = db.records;
    final g = await records.saveGroup(r, '10 A', ['S1', 'S2']);
    final id = await records.save(r, row(g, {1: 0, 2: 1}, exam: false));
    await records.saveGroup(
      r,
      '10 A',
      ['S3'],
      id: g,
      existing: const [Learner(1, 'S1', false), Learner(2, 'S2a', true)],
    );
    final after = await records.load(r);
    expect(after.active.map((p) => p.id), [2, 3]);
    expect(after.entries.single.values, {1: 0, 2: 1});
    await records.save(r, row(g, {1: 3, 2: 0}, id: id, exam: false));
    await records.save(r, row(g, {2: 7000, 3: 7300}));
    await expectLater(
      records.save(r, row(g, {1: 2222, 2: 3333}, time: 610)),
      throwsA(RecordProblem.stale),
    );
    await records.remove(r, id);
    expect((await records.load(r)).entries.single.exam, isTrue);
    await records.removeGroup(r, g);
    expect((await records.load(r)).groups, isEmpty);
    expect((await db.read()).exams, isEmpty);
  });
  test('No invalid grades, duplicate records, future attendance or cross-class writes', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.saveProfile(teacher);
    const r = Role.teacher;
    final store = db.records;
    final a = await store.saveGroup(r, 'A', ['x']);
    final b = await store.saveGroup(r, 'B', ['y']);
    await expectLater(
      store.saveGroup(r, 'C', ['X', ' x ']),
      throwsA(RecordProblem.duplicate),
    );
    await expectLater(
      store.saveGroup(r, ' a ', ['M']),
      throwsA(RecordProblem.duplicate),
    );
    await expectLater(
      store.save(r, row(a, {1: 10001})),
      throwsA(RecordProblem.invalid),
    );
    await expectLater(
      store.save(r, row(a, {1: -1})),
      throwsA(RecordProblem.invalid),
    );
    await expectLater(
      store.save(r, row(a, {1: 0}, max: 0)),
      throwsA(RecordProblem.invalid),
    );
    await expectLater(
      store.save(
        r,
        row(a, {1: 0}, exam: false, date: onDate(DateTime.now(), 0, 1)),
      ),
      throwsA(RecordProblem.invalid),
    );
    await expectLater(
      store.save(r, row(a, {1: null}, exam: false)),
      throwsA(RecordProblem.invalid),
    );
    await expectLater(
      store.save(r, row(b, {1: 0})),
      throwsA(RecordProblem.stale),
    );
    final id = await store.save(r, row(a, {1: null}, name: 'ریاضی'));
    await expectLater(
      store.save(r, row(a, {1: 500}, name: 'رياضي ')),
      throwsA(RecordProblem.duplicate),
    );
    await store.save(r, row(a, {1: 4000}, name: 'ریاضی', id: id));
    expect((await store.load(r)).entries.single.values[1], 4000);
    expect((await store.load(r, group: b)).entries, isEmpty);
  });
  test(
    'Personal roles need no class and do not leak teacher scores or reminders',
    () async {
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.saveProfile(teacher);
      final g = await db.records.saveGroup(Role.teacher, 'Class', ['x']);
      await db.records.save(Role.teacher, row(g, {1: 8000}));
      await db.saveProfile(student);
      final self = await db.records.load(Role.student);
      expect(self.entries, isEmpty);
      expect((await db.read()).exams, isEmpty);
      expect(self.people.length, 1);
      final member = self.people.single.id;
      await db.records.save(Role.student, row(self.group!.id, {member: 7720}));
      await expectLater(
        db.records.load(Role.teacher),
        throwsA(RecordProblem.stale),
      );
      await db.saveProfile(teacher);
      expect(
        (await db.records.load(Role.teacher)).entries.single.values[1],
        8000,
      );
      await db.saveProfile(student);
      expect(
        (await db.records.load(Role.student)).entries.single.values[member],
        7720,
      );
    },
  );
  test('Exam lead and calendar are single occurrences, untimed exams are all-day without alarms', () {
    final plan = Planner(
      exams: [ExamTime(1, 1, 'A', day, 480), ExamTime(2, 1, 'B', day, null)],
    );
    final time = onDate(day, 470);
    final item = alertsDue(plan, time).single;
    expect(item.exam, isTrue);
    expect(item.title, 'A');
    expect(alertsDue(plan, onDate(day, 469)), isEmpty);
    expect(
      alertsDue(
        Planner(exams: plan.exams, alerts: const AlertPrefs(lead: -1)),
        time,
      ),
      isEmpty,
    );
    final output = calendarFile(plan, time)!;
    expect(output, contains('TRIGGER:-PT10M'));
    expect(output, contains('DTSTART;VALUE=DATE:20251215'));
    expect(output, isNot(contains('RRULE')));
    expect('BEGIN:VALARM'.allMatches(output).length, 1);
    expect(calendarFile(plan, onDate(day, 0, 1)), isNull);
  });
}
