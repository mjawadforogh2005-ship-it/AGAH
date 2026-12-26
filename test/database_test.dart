import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

void main() {
  const teacher = Profile(
    name: 'فرشته',
    language: Language.fa,
    role: Role.teacher,
    detail: 'ریاضی',
    grades: [10, 11, 12],
  );
  const lesson = Lesson(
    title: 'ریاضی',
    day: 1,
    start: 480,
    end: 525,
    group: '۱۰ الف',
  );
  test('Persian, Pashto and Latin clocks, including boundaries', () {
    expect(parseClock('۸:۳۰'), 510);
    expect(parseClock('٠٨٣٠'), 510);
    expect(parseClock('08:30'), 510);
    expect(parseClock('00:00'), 0);
    expect(parseClock('24:00', allowEndOfDay: true), 1440);
    for (final s in ['', '09:61', '-1:20', '24:00', '12000', '12:1', '۸:۹۹']) {
      expect(parseClock(s), isNull);
    }
    for (int i = 0; i < 1440; i++) {
      expect(parseClock(clock(i)), i);
    }
  });
  test('Only overlapping sessions on the same day conflict', () {
    expect(
      lesson.collidesWith(
        const Lesson(title: 'B', day: 1, start: 524, end: 600),
      ),
      isTrue,
    );
    expect(
      lesson.collidesWith(
        const Lesson(title: 'B', day: 1, start: 525, end: 600),
      ),
      isFalse,
    );
    expect(
      lesson.collidesWith(
        const Lesson(title: 'C', day: 2, start: 480, end: 525),
      ),
      isFalse,
    );
    expect(lesson.ongoing(DateTime(2026, 12, 14, 8)), isTrue);
    expect(lesson.ongoing(DateTime(2026, 12, 14, 8, 45)), isFalse);
  });
  test('A profile and its timetable survive closing the SQLite file', () async {
    final temp = await Directory.systemTemp.createTemp('agah-test');
    final file = File('${temp.path}/profile.sqlite');
    final db = AgahDatabase(NativeDatabase(file));
    try {
      await db.saveProfile(teacher);
      await db.saveLesson(lesson);
    } finally {
      await db.close();
    }
    final reopened = AgahDatabase(NativeDatabase(file));
    try {
      final plan = await reopened.read();
      expect(plan.profile!.grades, [10, 11, 12]);
      expect(plan.profile!.name, teacher.name);
      expect(plan.profile!.role, Role.teacher);
      expect(plan.profile!.language, Language.fa);
      expect(plan.onDay(1).single.group, lesson.group);
      expect(plan.totalMinutes, 45);
      await reopened.saveProfile(
        const Profile(name: 'F', language: Language.ps, role: Role.lecturer),
      );
      expect((await reopened.read()).lessons, hasLength(1));
      await reopened.clear();
      expect((await reopened.read()).profile, isNull);
      expect((await reopened.read()).lessons, isEmpty);
    } finally {
      await reopened.close();
      await temp.delete(recursive: true);
    }
  });
  test(
    'Invalid profiles, missing owners and invalid ranges are rejected',
    () async {
      final db = AgahDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await expectLater(db.saveLesson(lesson), throwsStateError);
      await expectLater(
        db.saveProfile(
          const Profile(name: ' ', role: Role.teacher, language: Language.fa),
        ),
        throwsArgumentError,
      );
      await db.saveProfile(teacher);
      await expectLater(
        db.saveLesson(
          const Lesson(title: 'Physics', day: 5, start: 700, end: 700),
        ),
        throwsArgumentError,
      );
      expect((await db.read()).lessons, isEmpty);
    },
  );
  test('Four Monday and three Tuesday sessions count separately', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.saveProfile(teacher);
    for (final d in [1, 2]) {
      for (int i = d == 1 ? 3 : 2; i >= 0; i--) {
        await db.saveLesson(
          Lesson(
            title: 'ریاضی',
            group: '${10 + i % 3}',
            day: d,
            start: 480 + i * 60,
            end: 540 + i * 60,
          ),
        );
      }
    }
    final p = await db.read();
    expect(p.onDay(1).length, 4);
    expect(p.onDay(2).length, 3);
    expect(p.totalMinutes, 420);
    expect(p.onDay(1).first.start, 480);
    expect(p.onDay(3), isEmpty);
    await expectLater(db.saveLesson(lesson), throwsA(isA<Overlap>()));
    final id = p.onDay(1).first.id!;
    await db.saveLesson(
      Lesson(id: id, title: 'Updated', day: 1, start: 480, end: 510),
    );
    expect((await db.read()).totalMinutes, 390);
    await db.removeLesson(id);
    expect((await db.read()).onDay(1).length, 3);
  });
}
