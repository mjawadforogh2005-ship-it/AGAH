import 'dart:convert';
import 'dart:io';

import 'package:agah/core/models/planner.dart';
import 'package:agah/core/storage/database.dart';
import 'package:agah/core/storage/library_store.dart';
import 'package:agah/features/library/library.dart';
import 'package:agah/features/library/labels.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

Future<(Book, bool)> sample(AgahDatabase db) async => db.library.add(
  title: 'Algebra',
  subject: 'Math',
  grade: 10,
  pages: 3,
  data: await File('assets/books/algebra-fa.pdf').readAsBytes(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Version 1 retains schedules, grades and name when the library is installed', () async {
    final db = AgahDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE profiles(id INTEGER PRIMARY KEY,name TEXT,language TEXT,role TEXT,detail TEXT,grades TEXT)',
          );
          raw.execute(
            'CREATE TABLE lessons(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT,label TEXT,weekday INTEGER,starts INTEGER,ends INTEGER)',
          );
          raw.execute(
            "INSERT INTO profiles VALUES(1,'فرشته','fa','teacher','ریاضی','10,11,12')",
          );
          raw.execute("INSERT INTO lessons VALUES(1,'ریاضی','10 A',1,480,540)");
          raw.execute('PRAGMA user_version=1');
        },
      ),
    );
    addTearDown(db.close);
    final plan = await db.read();
    expect(plan.profile!.name, 'فرشته');
    expect(plan.profile!.grades, [10, 11, 12]);
    expect(plan.onDay(1).single.group, '10 A');
    expect((await sample(db)).$2, isTrue);
    expect((await db.read()).totalMinutes, 60);
  });
  test('Document bytes, edits, page, markers and two classes persist independently', () async {
    final temp = await Directory.systemTemp.createTemp('agah-reading');
    final f = File('${temp.path}/book.sqlite');
    final db = AgahDatabase(NativeDatabase(f));
    try {
      final (b, added) = await sample(db);
      expect(added, isTrue);
      expect((await sample(db)).$2, isFalse);
      await db.library.updateBook(b.id, 'الجبر', 'ریاضی', 11);
      await db.library.remember(b.id, 2);
      for (int i = 0; i < 2; i++) {
        await db.library.annotate(b, 1, MarkType.bookmark);
      }
      await db.library.annotate(b, 2, MarkType.note, text: 'یادداشت');
      await db.library.annotate(
        b,
        3,
        MarkType.highlight,
        shade: 1,
        boxes: [
          [.1, .25, .75, .4],
        ],
      );
      await db.library.teach(b, '10 A', 1);
      await db.library.teach(b, '10 B', 2);
    } finally {
      await db.close();
    }
    final db2 = AgahDatabase(NativeDatabase(f));
    try {
      final lib = db2.library;
      final b = (await lib.books()).single;
      expect(b.grade, 11);
      expect(b.page, 2);
      expect(b.title, 'الجبر');
      expect(
        await lib.load(b.id),
        await File('assets/books/algebra-fa.pdf').readAsBytes(),
      );
      final marks = await lib.marks(b.id);
      expect(marks, hasLength(3));
      expect(marks.last.shade, 1);
      expect(marks.last.boxes.single, [.1, .25, .75, .4]);
      await lib.editNote(marks[1].id, 'اصلاح');
      await lib.unmark(marks.first.id);
      expect((await lib.marks(b.id)).first.body, 'اصلاح');
      expect(await lib.courses(b.id), {'10 A': 1, '10 B': 2});
      await lib.teach(b, '10 B', 3);
      expect((await lib.courses(b.id))['10 A'], 1);
      await lib.removeCourse(b.id, '10 A');
      expect(await lib.courses(b.id), {'10 B': 3});
      await lib.remove(b.id);
      expect(await lib.books(), isEmpty);
      expect(await lib.courses(b.id), isEmpty);
      expect(await lib.marks(b.id), isEmpty);
      expect(
        await db2.customSelect('SELECT * FROM library_files').get(),
        isEmpty,
      );
    } finally {
      await db2.close();
      await temp.delete(recursive: true);
    }
  });
  test('Invalid pages, notes and rectangles are rejected. Reset removes private data.', () async {
    final db = AgahDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final (b, _) = await sample(db);
    final lib = db.library;
    await expectLater(
      lib.annotate(b, 4, MarkType.note, text: 'x'),
      throwsArgumentError,
    );
    await expectLater(
      lib.annotate(b, 2, MarkType.note, text: '  '),
      throwsArgumentError,
    );
    await expectLater(
      lib.annotate(
        b,
        1,
        MarkType.highlight,
        boxes: [
          [0, 0, 1.5, .2],
        ],
      ),
      throwsArgumentError,
    );
    await expectLater(lib.teach(b, 'group', 0), throwsArgumentError);
    await lib.annotate(b, 1, MarkType.note, text: 'saved');
    await db.clear();
    expect(await lib.marks(b.id), isEmpty);
    expect(await lib.books(), isEmpty);
  });
  test(
    'A scanned page uses the selected rectangle, text is highlighted by line',
    () {
      const rect = Rect.fromLTRB(.1, .1, .9, .5);
      expect(highlightBoxes(rect, []), [
        [.1, .1, .9, .5],
      ]);
      final lines = highlightBoxes(rect, const [
        Rect.fromLTRB(.41, .2, .43, .23),
        Rect.fromLTRB(.39, .2, .41, .23),
        Rect.fromLTRB(.16, .4, .18, .44),
        Rect.fromLTRB(.2, .6, .3, .8),
      ]);
      expect(lines.length, 2);
      expect(lines.first.first, lessThan(.39));
      expect(lines.first.last, lessThan(.25));
      expect(lines.last.last, lessThan(.5));
    },
  );
  test(
    'Both catalog languages cover every grade and link only to the Ministry',
    () async {
      final records = (jsonDecode(
        await rootBundle.loadString('assets/books/catalog.json'),
      ) as List);
      expect(records, hasLength(287));
      for (final lang in ['ps', 'fa']) {
        for (int g = 1; g <= 12; g++) {
          final matches = records.where(
            (m) => m['grade'] == g && m['lang'] == lang,
          );
          expect(matches, isNotEmpty);
          for (final m in matches) {
            final link = Uri.parse(m['url']);
            expect(link.scheme, 'https');
            expect(link.host, 'moe.gov.af');
            expect(m['subject'], isNotEmpty);
            expect(
              link.pathSegments.last.toLowerCase().startsWith('g$g-'),
              isTrue,
            );
          }
        }
      }
      expect(normalized('رياضي'), normalized('ریاضی'));
    },
  );
  test('All three offline sample documents load, contain text and render every page', () async {
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    for (final lang in Language.values) {
      final data = await rootBundle.load(
        'assets/books/algebra-${lang.name}.pdf',
      );
      final pdf = await openLocalPdf(Uint8List.sublistView(data));
      try {
        expect(pdf.pages, hasLength(3));
        for (final page in pdf.pages) {
          expect((await page.loadText())!.charRects, isNotEmpty);
          final image = await page.render(fullWidth: 250, fullHeight: 390);
          expect(image, isNotNull);
          image!.dispose();
        }
      } finally {
        await pdf.dispose();
      }
    }
  });
}
