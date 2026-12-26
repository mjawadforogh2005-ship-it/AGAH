import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/library_store.dart';
import 'package:agah/core/storage/backup_cipher.dart';
import 'package:agah/core/storage/backup_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const pass = 'زما پټه جمله ۱۴۰۵';
const profile = Profile(
  name: 'سمیرا',
  language: Language.fa,
  role: Role.teacher,
  detail: 'ریاضی',
  grades: [10, 11, 12],
);
const personal = Profile(
  name: 'Second',
  language: Language.ps,
  role: Role.student,
);
final pdf = File('assets/books/algebra-fa.pdf').readAsBytesSync();

Future<void> fill(AgahDatabase db) async {
  await db.saveProfile(personal);
  final self = await db.records.load(Role.student);
  await db.records.save(
    Role.student,
    ClassRecord(
      groupId: self.group!.id,
      exam: true,
      subject: 'CS',
      date: DateTime(2027, 5, 22),
      title: 'Exam',
      maximum: 10000,
      values: {self.people.single.id: 8100},
    ),
  );
  await db.saveProfile(profile);
  await db.saveLesson(
    const Lesson(title: 'الجبر', day: 1, start: 485, end: 525),
  );
  await db.saveTask(
    DayTask(
      title: 'الف',
      date: DateTime(2026, 12, 20),
      minute: 0,
      done: true,
      priority: true,
    ),
  );
  await db.saveAlerts(const AlertPrefs(lead: 15, tasks: false));
  await db.claimAlert('one', DateTime(2026, 1, 1));
  final (b, _) = await db.library.add(
    title: 'الجبر',
    subject: 'ریاضی',
    grade: 10,
    pages: 3,
    data: pdf,
  );
  await db.library.annotate(b, 2, MarkType.bookmark);
  await db.library.annotate(
    b,
    2,
    MarkType.highlight,
    shade: 1,
    boxes: [
      [.1, .2, .7, .5],
    ],
  );
  await db.library.annotate(b, 2, MarkType.note, text: 'این نمونه است');
  await db.library.teach(b, 'الف', 3);
  await db.library.remember(b.id, 2);
  final g = await db.records.saveGroup(Role.teacher, 'الف', [
    'S01',
    'S02',
    'S03',
  ]);
  final people = (await db.records.load(Role.teacher)).people;
  final ids = people.map((e) => e.id).toList();
  await db.records.save(
    Role.teacher,
    ClassRecord(
      groupId: g,
      exam: true,
      subject: 'ریاضی',
      title: 'امتحان',
      maximum: 2000,
      date: DateTime(2026, 2, 2),
      minute: 30,
      values: {ids[0]: 1850, ids[1]: 0, ids[2]: null},
    ),
  );
  await db.records.save(
    Role.teacher,
    ClassRecord(
      groupId: g,
      exam: false,
      subject: 'ریاضی',
      date: DateTime(2024, 2, 29),
      values: {ids[0]: 0, ids[1]: 1, ids[2]: 2},
    ),
  );
  await db.records.saveGroup(
    Role.teacher,
    'الف',
    [],
    id: g,
    existing: [...people.take(2), Learner(ids.last, 'S03', false)],
  );
}

void main() {
  late Uint8List full, small;
  setUpAll(() async {
    final source = AgahDatabase(NativeDatabase.memory());
    try {
      await fill(source);
      final service = BackupStore(source);
      full = await service.export(pass);
      small = await service.export(pass, withBooks: false);
    } finally {
      await source.close();
    }
  });
  AgahDatabase database() {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  test('Full encrypted transfer preserves all roles, history and PDFs on a fresh device', () async {
    expect(full.length, greaterThan(small.length + pdf.length));
    expect(utf8.decode(full, allowMalformed: true), isNot(contains('سمیرا')));
    final temp = await Directory.systemTemp.createTemp('restore');
    final file = File('${temp.path}/new.sqlite');
    addTearDown(() => temp.delete(recursive: true));
    final target = AgahDatabase(NativeDatabase(file));
    try {
      final service = BackupStore(target);
      final review = await service.review(full, pass);
      expect(review.local.name, isNull);
      expect(review.incoming.exams, 2);
      expect(review.incoming.annotations, 3);
      expect((await target.read()).profile, isNull);
      await service.restore(review);
    } finally {
      await target.close();
    }
    final db = AgahDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final p = await db.read();
    expect(p.profile!.grades, [10, 11, 12]);
    expect(p.profile!.name, profile.name);
    expect(p.lessons.single.start, 485);
    expect(p.tasks.single.done, isTrue);
    expect(p.tasks.single.minute, 0);
    expect(p.alerts.lead, 15);
    expect(await db.claimAlert('one', DateTime(2026, 1, 1)), isFalse);
    final b = (await db.library.books()).single;
    expect(b.page, 2);
    expect(await db.library.load(b.id), pdf);
    expect(await db.library.courses(b.id), {'الف': 3});
    final marks = await db.library.marks(b.id);
    expect(marks.last.body, 'این نمونه است');
    expect(marks[1].boxes.single, [.1, .2, .7, .5]);
    final group = await db.records.load(Role.teacher);
    expect(group.active.length, 2);
    expect(group.entries.first.values.values, [1850, 0, null]);
    expect(group.entries.last.values.values, [0, 1, 2]);
    await db.saveProfile(personal);
    expect(
      (await db.records.load(Role.student)).entries.single.values.values.single,
      8100,
    );
    await db.saveLesson(
      const Lesson(title: 'New', day: 3, start: 200, end: 280),
    );
    expect((await db.read()).lessons.length, 2);
  });
  test(
    'Study-only restore keeps the receiving library and replaces other data',
    () async {
      final db = database();
      await db.saveProfile(personal);
      await db.library.add(
        title: 'Keep',
        subject: 'CS',
        grade: 0,
        pages: 3,
        data: pdf,
      );
      await db.saveLesson(
        const Lesson(title: 'Old', day: 1, start: 20, end: 600),
      );
      final service = BackupStore(db);
      final check = await service.review(small, pass);
      expect(check.withBooks, isFalse);
      expect(check.local.books, 1);
      expect(check.incoming.books, 0);
      await service.restore(check);
      expect((await db.library.books()).single.title, 'Keep');
      expect((await db.read()).lessons.single.start, 485);
      expect((await db.read()).profile!.name, profile.name);
    },
  );
  test('Wrong password, tampering, unsupported version and truncation never change data', () async {
    final db = database();
    await db.saveProfile(personal);
    final service = BackupStore(db);
    await expectLater(
      service.review(small, 'the wrong pass'),
      throwsA(BackupProblem.locked),
    );
    final bad = Uint8List.fromList(full);
    bad[44] ^= 1;
    await expectLater(service.review(bad, pass), throwsA(BackupProblem.locked));
    bad[7]++;
    await expectLater(
      service.review(bad, pass),
      throwsA(BackupProblem.version),
    );
    await expectLater(
      service.review(bad.sublist(0, 18), pass),
      throwsA(BackupProblem.invalid),
    );
    expect((await db.read()).profile!.name, personal.name);
  });
  test(
    'Rollback restores old books, profile and timetable if a late insert fails',
    () async {
      final db = database();
      await db.saveProfile(personal);
      await db.library.add(
        title: 'Keep',
        subject: 'English',
        grade: 1,
        pages: 3,
        data: pdf,
      );
      await db.saveLesson(
        const Lesson(title: 'Original', day: 3, start: 120, end: 180),
      );
      final service = BackupStore(db);
      final check = await service.review(full, pass);
      await db.customStatement(
        "CREATE TRIGGER simulate_error BEFORE INSERT ON library_files BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      await expectLater(service.restore(check), throwsA(anything));
      expect((await db.read()).profile!.name, personal.name);
      expect((await db.read()).lessons.single.title, 'Original');
      expect((await db.library.books()).single.title, 'Keep');
      expect((await db.library.load(1)), pdf);
      await db.customStatement('DROP TRIGGER simulate_error');
      await service.restore(check);
      expect((await db.library.books()).single.title, 'الجبر');
    },
  );
  test('A stale review cannot overwrite changes made in another tab', () async {
    final db = database();
    final service = BackupStore(db);
    final check = await service.review(small, pass);
    await db.saveProfile(personal);
    await expectLater(service.restore(check), throwsA(BackupProblem.stale));
    expect((await db.read()).profile!.name, personal.name);
  });
  test('Authenticated but invalid mark referencing a learner in the wrong group is rejected', () async {
    final db = database();
    final plain = await unlockSnapshot(small, pass);
    final data = jsonDecode(utf8.decode(plain.sublist(4)));
    data['tables']['class_records'][1]['marks'] = '{"1":125}';
    final encoded = utf8.encode(jsonEncode(data));
    final out = Uint8List(encoded.length + 4)..setAll(4, encoded);
    ByteData.sublistView(out).setUint32(0, encoded.length);
    final invalid = await sealSnapshot(out, pass);
    await expectLater(
      BackupStore(db).review(invalid, pass),
      throwsA(BackupProblem.invalid),
    );
    expect((await db.read()).profile, isNull);
  }, timeout: const Timeout(Duration(minutes: 3)));
  test('Limits and password checks apply before writing a file', () async {
    final service = BackupStore(database());
    await expectLater(service.export('short'), throwsA(BackupProblem.password));
    await expectLater(service.export(pass), throwsA(BackupProblem.empty));
    expect(validPassphrase(' ' * 10), isFalse);
    expect(validPassphrase('a' * 129), isFalse);
    expect(validPassphrase(pass), isTrue);
  });
}
