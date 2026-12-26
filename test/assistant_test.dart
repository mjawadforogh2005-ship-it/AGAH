import 'dart:io';
import 'dart:math';

import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/library_store.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/features/assistant/intent.dart';
import 'package:agah/features/assistant/advisor.dart';
import 'package:agah/features/assistant/tutor.dart';
import 'package:agah/features/assistant/quiz.dart';
import 'package:agah/features/assistant/planning.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 21, 7, 30);
  const t = Strings(Language.fa);
  const person = Profile(
    name: 'A',
    role: Role.teacher,
    language: Language.fa,
    detail: 'ریاضی',
    grades: [10, 11],
  );
  const l = Lesson(
    day: 1,
    title: 'ریاضی',
    start: 480,
    end: 525,
    group: '۱۰ الف',
  );
  test('Trilingual questions, specific weekdays, next-day followups and unknown input', () {
    for (final (sample, intent) in [
      ('دو شنبه چی درس دارم؟', Topic.agenda),
      ('فردا چه تدریس کنم؟', Topic.agenda),
      ('برنامه امروز', Topic.agenda),
      ('نمراتم چطور است؟', Topic.scores),
      ('فیصدی حاضری من', Topic.attendance),
      ('چه وقت مطالعه کنم؟', Topic.plan),
      ('امتحان بعدی‌ام چه زمانی است؟', Topic.exams),
      ('طرح درس کسرها', Topic.prepare),
      ('درسي پلان کسرونه', Topic.prepare),
      ('برنامهٔ تمرکز', Topic.plan),
      ('د تمرکز پلان', Topic.plan),
      ('Focus plan', Topic.plan),
      ('جستجو فزیک', Topic.books),
      ('درس بعدی', Topic.next),
      ('جلسه بعدی من چیست؟', Topic.next),
      ('homework today', Topic.tasks),
      ('when is my next class?', Topic.next),
      ('when is my next exam?', Topic.exams),
      ('help me revise', Topic.plan),
      ('study plan tomorrow', Topic.plan),
      ('English practice', Topic.practice),
      ('آیا می توانی برایم شعر بنویسی', Topic.help),
      ('zzzzzzz', Topic.help),
      ('سبا کوم درسونه لرم؟', Topic.agenda),
      ('پاتې دندې', Topic.tasks),
      ('حاضري', Topic.attendance),
      ('د مطالعې پلان', Topic.plan),
      ('۵۰ فیصد از ۸۰', Topic.math),
    ]) {
      expect(Question.parse(sample, now).topic, intent, reason: sample);
    }
    expect(
      Question.parse('و فردا؟', now, previous: Topic.exams).topic,
      Topic.exams,
    );
    expect(
      Question.parse('فردا چه درس دارم؟', now, previous: Topic.tasks).topic,
      Topic.agenda,
    );
    expect(Question.parse('پس فردا', now).offset, 2);
    expect(Question.parse('سه‌شنبه', now).offset, 1);
    expect(Question.parse('سه شنبه', now).offset, 1);
    expect(Question.parse('Sunday', now).offset, 6);
    expect(Question.parse('شنبه', now).offset, 5);
  });
  test('Worked maths respects precedence and exact fractions in all numeral systems', () {
    for (final e in {
      '2+3*4': '14',
      '1/2 + 1/3': '5/6',
      '(۲+۳)×۴': '20',
      '٢٫٥ ÷ ٥': '1/2',
      '۲x + ۳ = ۱۱': 'x = 4',
      '2(x+1) = x - 3': 'x = -5',
      '3x = 5': 'x = 5/3',
      '۲۵ فیصد از ۲۰۰': '50',
      '15% of 200': '30',
      '۱۵٪ × ۲۰۰': '30',
      '-2 × (-8)': '16',
      '1/2 - 3/4': '-1/4',
    }.entries) {
      final answer = solve(e.key, t);
      expect(answer.result, e.value, reason: e.key);
      expect(answer.steps, isNotEmpty);
    }
  });
  test('Explain common denominators and isolate x before dividing', () {
    final fraction = solve('1/2 + 1/3', t);
    expect(fraction.steps, contains('1/2 + 1/3 = 3/6 + 2/6'));
    expect(fraction.note, contains('مخرج مشترک'));
    final linear = solve('2x + 3 = 11', t);
    expect(linear.steps, [
      '2x + 3 = 11',
      '2x = 11 − 3',
      '2x = 8',
      'x = (8) ÷ (2)',
      'x = 4',
      '11 = 11',
    ]);
    expect(solve('2x - 4 = -x + 2', t).steps, contains('2x + x = 2 + 4'));
  });
  test(
    'Undefined, nonlinear, unsupported, very long and degenerate expressions',
    () {
      expect(solve('2/0', t).error, MathIssue.zero);
      expect(solve('x*x=1', t).error, MathIssue.complex);
      expect(solve('x=x', t).result, 'همیشه درست است');
      expect(solve('x=x+1', t).result, 'جواب ندارد');
      for (final bad in [
        '1234567890 + 4',
        '1 2 + 3',
        '()',
        '2+',
        '1/',
        '(180',
        'x+',
        '1/0',
        '1++(((',
        '3^2',
        '1+' * 100,
      ]) {
        expect(solve(bad, t).error, isNotNull, reason: bad);
      }
    },
  );
  test('Each generated practice question has exactly one correct choice and an explanation', () {
    for (final lang in Language.values) {
      for (final topic in Exercise.values) {
        for (var seed = 0; seed < 30; seed++) {
          final round = makeQuiz(topic, Strings(lang), Random(seed));
          expect(round.length, 5);
          for (final p in round) {
            expect(p.options.toSet().length, 4);
            expect(p.options, contains(p.key));
            expect(p.reason, isNotEmpty);
          }
        }
      }
    }
  });
  test('Today and tomorrow respect day boundaries, exam date and completion status', () async {
    final sat = DateTime(2027, 1, 2, 23, 58), sun = DateTime(2027, 1, 3);
    final a = Advisor(
      Planner(
        profile: person,
        lessons: const [
          Lesson(title: 'A', day: 7, start: 490, end: 550),
          l,
        ],
        tasks: [
          DayTask(title: 'Done', date: sun, done: true),
          DayTask(title: 'B', date: sun),
        ],
        exams: [ExamTime(1, 1, 'C', sun, 480)],
      ),
      sat,
    );
    final result = await a.reply(Question.parse('فردا', sat));
    expect(result.items.map((e) => e.title), ['C', 'A', 'B']);
    expect((await a.reply(const Question(Topic.next))).items.single.title, 'A');
    expect((await a.reply(const Question(Topic.agenda))).items, isEmpty);
  });
  test('Study sessions avoid class, a timed task and an exam and respect end of day', () {
    final p = Planner(
      profile: person,
      lessons: const [l],
      tasks: [
        DayTask(title: 'test', date: now, minute: 525),
        DayTask(title: 'Late', date: onDate(now, 0, -1)),
        DayTask(title: 'Important', date: now, priority: true),
        DayTask(title: 'Finished', date: now, done: true),
      ],
      exams: [ExamTime(3, 1, 'Exam', now, 560)],
    );
    final items = focusPlan(p, now, now, t);
    expect(items.first.start, 455);
    expect(items.first.draft.title, contains('Late'));
    expect(items.last.start, 620);
    for (final i in items) {
      expect(i.draft.valid, isTrue);
      expect(i.end <= 480 || i.start >= 620, isTrue);
      expect(i.draft.title, isNot(contains('Finished')));
    }
    expect(focusPlan(p, DateTime(2026, 12, 21, 20, 55), now, t), isEmpty);
  });
  test(
    'Study plan is only a suggestion, no repeated focus tasks, no past slots',
    () {
      final first = focusPlan(
        const Planner(profile: person),
        now,
        now,
        t,
      ).single;
      expect(first.start, greaterThan(minuteOf(now)));
      expect(
        focusPlan(Planner(profile: person, tasks: [first.draft]), now, now, t),
        isEmpty,
      );
      expect(
        focusPlan(const Planner(profile: person), now, onDate(now, 0, -1), t),
        isEmpty,
      );
    },
  );
  test(
    'Records are role-scoped, aggregated and distinguish pending vs zero',
    () async {
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.saveProfile(person);
      final id = await db.records.saveGroup(Role.teacher, 'صنف دهم', [
        'S01',
        'S02',
        'S03',
      ]);
      await db.records.save(
        Role.teacher,
        ClassRecord(
          groupId: id,
          exam: true,
          subject: 'ریاضی',
          title: 'Test',
          date: now,
          maximum: 2000,
          values: {1: 1850, 2: 0, 3: null},
        ),
      );
      await db.records.save(
        Role.teacher,
        ClassRecord(
          groupId: id,
          exam: false,
          subject: 'ریاضی',
          date: DateTime(2020, 2, 1),
          values: {1: 1, 2: 2, 3: 3},
        ),
      );
      final a = Advisor(await db.read(), now, db: db);
      final report = await a.reply(const Question(Topic.scores));
      expect(report.items.single.title, contains('۴۶.۳%'));
      expect(report.items.single.detail, isNot(contains('S01')));
      expect(
        (await a.reply(const Question(Topic.attendance))).items.single.title,
        contains('۵۰%'),
      );
      await db.saveProfile(
        const Profile(name: 'B', role: Role.student, language: Language.en),
      );
      final b = Advisor(await db.read(), now, db: db);
      expect((await b.reply(const Question(Topic.scores))).items, isEmpty);
      expect(
        (await db.customSelect('SELECT * FROM study_groups').get()).length,
        1,
      );
    },
  );
  test('Offline note search keeps the book and correct page, without changing progress', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.saveProfile(person);
    final (book, _) = await db.library.add(
      title: 'A',
      subject: 'B',
      grade: 10,
      pages: 3,
      data: File('assets/books/algebra-fa.pdf').readAsBytesSync(),
    );
    await db.library.annotate(book, 2, MarkType.note, text: 'مرور الجبر');
    final a = Advisor(await db.read(), now, db: db);
    final r = await a.reply(Question.parse('جستجو الجبر', now));
    expect(r.items.single.page!.page, 2);
    expect((await db.library.books()).single.page, 1);
  });
  test(
    'Teaching outline uses the real next lesson or requested topic',
    () async {
      final a = Advisor(const Planner(profile: person, lessons: [l]), now);
      expect(
        (await a.reply(const Question(Topic.prepare))).title,
        contains('ریاضی'),
      );
      final fractions = await a.reply(Question.parse('طرح درس کسرها', now));
      expect(fractions.items.length, 4);
      expect(fractions.items.last.title, contains('۴۵'));
      expect(fractions.items.first.detail, contains('دایره'));
    },
  );
}
