import 'pin_fixture.dart';

import 'dart:convert';
import 'dart:io';

import 'package:agah/app/calendar_picker.dart';
import 'package:agah/core/localization/strings.dart';
import 'package:agah/core/models/calendar.dart';
import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/backup_store.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/features/daily/labels.dart';
import 'package:agah/features/records/attendance_csv.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'design_test.dart' show fixture, boot, k, press;
import 'widget_test.dart' show choose;

void main() {
  testWidgets(
    'Class of 200, partial roll warning and private CSV review on a phone layout',
    (tester) async {
      final db = await fixture(role: Role.teacher);
      await db.records.saveGroup(Role.teacher, '10 A', [
        for (int i = 1; i <= 200; i++) 'S${i.toString().padLeft(3, '0')}',
      ]);
      await boot(tester, db, width: 340, height: 950);
      await press(tester, 'open-attendance');
      await press(tester, 'new-record');
      await press(tester, 'status-1-absent');
      await press(tester, 'save-record');
      await press(tester, 'review-attendance');
      expect((await db.records.load(Role.teacher)).entries, isEmpty);
      expect(tester.widget<FilterChip>(k('unmarked-only')).selected, isTrue);
      await press(tester, 'present-all');
      await press(tester, 'save-record');
      final saved = (await db.records.load(Role.teacher)).entries.single;
      expect(saved.recorded, 200);
      expect(saved.values[1], Presence.absent.index);
      await press(tester, 'attendance-export');
      expect(find.text('۲۰۰ ردیف'), findsOneWidget);
      expect(k('save-csv'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('Known Afghan New Years and civil lunar dates', () {
    const fa = Strings(Language.fa);
    expect(fa.calendarDay(DateTime(2024, 3, 20)), '۱ حمل ۱۴۰۳');
    expect(fa.calendarDay(DateTime(2025, 3, 20)), '۳۰ حوت ۱۴۰۳');
    expect(fa.calendarDay(DateTime(2025, 3, 21)), '۱ حمل ۱۴۰۴');
    expect(fa.calendarDay(DateTime(2026, 12, 22)), '۱ جدی ۱۴۰۵');
    expect(
      fa.calendarDay(DateTime(2024, 3, 20), DaySystem.lunar),
      '۱۰ رمضان ۱۴۴۵',
    );
    expect(
      fa.calendarDay(DateTime(2024, 4, 10), DaySystem.lunar),
      '۱ شوال ۱۴۴۵',
    );
    expect(() => DaySystem.solar.date(1404, 12, 30), throwsArgumentError);
  });
  test('Daily conversion round trips across 1900–2200', () {
    for (final s in DaySystem.values) {
      for (
        var d = DateTime.utc(1900);
        d.year < 2201;
        d = d.add(const Duration(days: 1))
      ) {
        final p = s.parts(d);
        if (dateKey(s.date(p.year, p.month, p.day)) != dateKey(d)) {
          fail('$s $p $d');
        }
      }
    }
  });
  for (final role in [Role.principal, Role.custom]) {
    testWidgets(
      'Personalised ${role.name} and calendar settings on small display',
      (tester) async {
        final db = await fixture();
        await boot(tester, db, width: 340, height: 680);
        await choose(tester, Language.fa, role);
        await tester.enterText(k('name'), 'فرح');
        await tester.enterText(k('job-title'), 'مدیر');
        await tester.enterText(k('detail'), 'ادارهٔ نمونه');
        await fillProfilePin(tester);
        await press(tester, 'continue');
        final p = (await db.read()).profile!;
        expect(p.position, 'مدیر');
        expect(p.affiliation, 'ادارهٔ نمونه');
        expect(p.grades, isEmpty);
        await press(tester, 'calendar-settings');
        await press(tester, 'calendar-lunar');
        expect(await db.readCalendar(), 'lunar');
        expect(
          find.textContaining(
            const Strings(Language.fa)
                .calendarDay(DateTime.now(), DaySystem.lunar),
          ),
          findsWidgets,
        );
        await press(tester, 'about-agah');
        await tester.scrollUntilVisible(
          k('creator'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('محمدجواد فروغ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test(
    'A former principal profile preserves its school without inventing a title',
    () {
      const old = Profile(
        name: 'A',
        language: Language.fa,
        role: Role.principal,
        detail: 'My School',
      );
      expect(old.position, isEmpty);
      expect(old.affiliation, 'My School');
      final single = Profile(
        name: 'B',
        role: Role.custom,
        language: Language.ps,
        detail: Profile.workplace('Writer', '').trim(),
      );
      expect(single.position, 'Writer');
      expect(single.affiliation, isEmpty);
    },
  );

  for (final s in [DaySystem.solar, DaySystem.lunar]) {
    testWidgets('Pick non-Gregorian dates safely, ${s.name}', (tester) async {
      final db = await fixture(role: Role.teacher, language: Language.ps);
      await db.saveCalendar(s.name);
      await boot(tester, db, width: 320, height: 640);
      final d = DateTime(2024, 3, 21);
      final p = s.parts(d);
      final context = tester.element(k('calendar-settings'));
      final pick = choosePlannerDate(
        context: context,
        initialDate: DateTime(2024, 3, 20),
        firstDate: DateTime(1900),
        lastDate: d,
      );
      await tester.pumpAndSettle();
      await press(tester, 'day-${p.year}-${p.month}-${p.day}');
      await press(tester, 'date-ok');
      expect(await pick, d);
      expect(tester.takeException(), isNull);
    });
  }
  test('Export distinguishes blank, excused and absent, respects filters, neutralises formula cells', () {
    const t = Strings(Language.fa);
    final day = DateTime(2024, 3, 20);
    final data = RegisterData(
      group: const StudyGroup(6, 'A,"B"'),
      people: const [
        Learner(1, '=2+2', false),
        Learner(2, 'علی', true),
        Learner(3, 'الف', true),
      ],
      entries: [
        ClassRecord(
          id: 1,
          groupId: 6,
          exam: false,
          subject: '@cmd',
          date: day,
          minute: 500,
          values: const {1: null, 2: 3, 3: 1},
        ),
        ClassRecord(
          id: 2,
          groupId: 6,
          exam: true,
          subject: 'Test',
          date: day,
          values: const {1: 50},
        ),
      ],
    );
    final rows = attendanceRows(data, day, day);
    final text = utf8.decode(attendanceCsv(t, data, rows));
    expect(text, contains("'=2+2"));
    expect(text, contains("'@cmd"));
    expect(text, contains('A,""B""'));
    expect(text, contains('2024-03-20'));
    expect(text, contains('۱ حمل ۱۴۰۳'));
    expect(text, contains('unmarked'));
    expect(text, contains('excused'));
    expect(text, contains('absent'));
    expect(text, isNot(contains('Test')));
    expect(attendanceRows(data, day, day, subject: 'other'), isEmpty);
    expect(
      attendanceRows(data, DateTime(2024, 3, 21), DateTime(2024, 3, 21)),
      isEmpty,
    );
    expect(
      utf8.decode(attendanceCsv(t, data, rows, member: 2)),
      isNot(contains('=2+2')),
    );
  });
  test('200 learners × 180 school days: reopen SQLite, restore encrypted backup, export 36000 values', () async {
    const t = Strings(Language.fa);
    const role = Role.teacher;
    const password = 'Synthetic records backup demonstration';
    final dir = await Directory.systemTemp.createTemp('pilot-register');
    addTearDown(() => dir.delete(recursive: true));
    AgahDatabase open(String name) =>
        AgahDatabase(NativeDatabase(File('${dir.path}/$name.sqlite')));
    final first = open('school');
    await first.saveProfile(
      const Profile(
        name: 'Demo',
        language: Language.fa,
        role: role,
        detail: 'ریاضی',
        grades: [10],
      ),
    );
    await first.saveCalendar('lunar');
    final g = await first.records.saveGroup(role, '10A', [
      for (int i = 1; i <= 200; i++) 'S$i',
    ]);
    final ids = (await first.records.load(
      role,
      group: g,
    )).people.map((p) => p.id).toList();
    final start = DateTime(2025, 1, 1);
    for (int n = 0; n < 180; n++) {
      await first.records.save(
        role,
        ClassRecord(
          groupId: g,
          exam: false,
          subject: 'ریاضی',
          date: DateTime(2025, 1, 1 + n),
          minute: 505,
          values: {for (final id in ids) id: (id + n) % 4},
        ),
      );
    }
    await first.close();
    final db = open('school');
    expect(await db.readCalendar(), 'lunar');
    final source = await db.records.load(role, group: g);
    expect(source.entries.length, 180);
    final bytes = await BackupStore(db).export(password);
    await db.close();
    final target = open('restored');
    final service = BackupStore(target);
    await service.restore(await service.review(bytes, password));
    await target.close();
    final third = open('restored');
    addTearDown(third.close);
    final loaded = await third.records.load(role, group: g);
    expect(
      loaded.people.map((p) => p.label),
      source.people.map((p) => p.label),
    );
    expect(loaded.active.length, 200);
    final rows = attendanceRows(loaded, start, DateTime(2025, 6, 30));
    expect(rows, hasLength(180));
    for (int n = 0; n < 180; n++) {
      expect(rows[n].date, DateTime(2025, 1, 1 + n));
      expect(rows[n].values, {for (final id in ids) id: (id + n) % 4});
    }
    final report = utf8.decode(attendanceCsv(t, loaded, rows));
    expect(const LineSplitter().convert(report), hasLength(36001));
    expect(attendanceRows(loaded, start, DateTime(2025, 1, 31)), hasLength(31));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
