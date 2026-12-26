import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

/// Kept apart from the timetable so opening the dashboard never reads PDF bytes.
class Book {
  const Book(
    this.id,
    this.title,
    this.subject,
    this.grade,
    this.pages,
    this.page,
    this.size,
    this.opened,
  );
  factory Book.row(QueryRow r) => Book(
    r.read('id'),
    r.read('title'),
    r.read('subject'),
    r.read('grade'),
    r.read('pages'),
    r.read('current_page'),
    r.read('size'),
    r.read('opened'),
  );
  final int id, grade, pages, page, size, opened;
  final String title, subject;
}

enum MarkType { bookmark, note, highlight }

class BookMark {
  const BookMark(
    this.id,
    this.page,
    this.type,
    this.body,
    this.shade,
    this.boxes,
  );
  final int id, page, shade;
  final MarkType type;
  final String body;
  final List<List<double>> boxes;
  factory BookMark.row(QueryRow row) {
    final data = jsonDecode(row.read<String>('boxes')) as List;
    return BookMark(
      row.read('id'),
      row.read('page'),
      MarkType.values.byName(row.read('kind')),
      row.read('body'),
      row.read('shade'),
      [
        for (final rect in data)
          (rect as List).map((n) => (n as num).toDouble()).toList(),
      ],
    );
  }
}

class LibraryStore {
  LibraryStore(this.db);
  final GeneratedDatabase db;

  Future<void> install() async {
    for (final statement in [
      '''CREATE TABLE library_books(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL, subject TEXT NOT NULL,
    grade INTEGER NOT NULL CHECK(grade BETWEEN 0 AND 12),
    pages INTEGER NOT NULL CHECK(pages>0),
    current_page INTEGER NOT NULL DEFAULT 1 CHECK(current_page BETWEEN 1 AND pages),
    size INTEGER NOT NULL, opened INTEGER NOT NULL DEFAULT 0,
    digest TEXT UNIQUE NOT NULL)''',
      '''CREATE TABLE library_files(book INTEGER PRIMARY KEY REFERENCES library_books(id) ON DELETE CASCADE, content BLOB NOT NULL)''',
      '''CREATE TABLE library_marks(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    book INTEGER NOT NULL REFERENCES library_books(id) ON DELETE CASCADE,
    page INTEGER NOT NULL, kind TEXT NOT NULL, body TEXT NOT NULL,
    shade INTEGER NOT NULL, boxes TEXT NOT NULL)''',
      "CREATE UNIQUE INDEX single_bookmark ON library_marks(book,page) WHERE kind='bookmark'",
      'CREATE INDEX by_page ON library_marks(book,page)',
      '''CREATE TABLE library_courses(
    book INTEGER NOT NULL REFERENCES library_books(id) ON DELETE CASCADE,
    section TEXT NOT NULL, taught INTEGER NOT NULL, PRIMARY KEY(book,section))''',
    ]) {
      await db.customStatement(statement);
    }
  }

  Future<List<Book>> books() async =>
      (await db
              .customSelect(
                'SELECT * FROM library_books ORDER BY opened DESC,id DESC',
              )
              .get())
          .map(Book.row)
          .toList();

  Future<Uint8List> load(int id) async =>
      (await db
              .customSelect(
                'SELECT content FROM library_files WHERE book=?',
                variables: [Variable.withInt(id)],
              )
              .getSingle())
          .read<Uint8List>('content');

  Future<(Book, bool)> add({
    required String title,
    required String subject,
    required int grade,
    required int pages,
    required Uint8List data,
  }) async {
    if (title.trim().isEmpty ||
        subject.trim().isEmpty ||
        grade < 0 ||
        grade > 12 ||
        pages < 1 ||
        data.isEmpty) {
      throw ArgumentError('Invalid book');
    }
    final signature = sha256.convert(data).toString();
    return db.transaction(() async {
      final inserted = await db.customUpdate(
        'INSERT INTO library_books(title,subject,grade,pages,size,digest) VALUES(?,?,?,?,?,?) ON CONFLICT(digest) DO NOTHING',
        variables: [
          Variable.withString(title.trim()),
          Variable.withString(subject.trim()),
          Variable.withInt(grade),
          Variable.withInt(pages),
          Variable.withInt(data.length),
          Variable.withString(signature),
        ],
      );
      final row = await db
          .customSelect(
            'SELECT * FROM library_books WHERE digest=?',
            variables: [Variable.withString(signature)],
          )
          .getSingle();
      final item = Book.row(row);
      if (inserted != 0) {
        await db.customStatement(
          'INSERT INTO library_files(book,content) VALUES(?,?)',
          [item.id, data],
        );
      }
      return (item, inserted != 0);
    });
  }

  Future<void> updateBook(
    int id,
    String title,
    String subject,
    int grade,
  ) async {
    if (title.trim().isEmpty ||
        subject.trim().isEmpty ||
        grade < 0 ||
        grade > 12) {
      throw ArgumentError('Invalid metadata');
    }
    await db.customStatement(
      'UPDATE library_books SET title=?,subject=?,grade=? WHERE id=?',
      [title.trim(), subject.trim(), grade, id],
    );
  }

  Future<void> remove(int id) =>
      db.customStatement('DELETE FROM library_books WHERE id=?', [id]);
  Future<void> clear() => db.customStatement('DELETE FROM library_books');

  Future<void> remember(int id, int page) => db.customStatement(
    'UPDATE library_books SET current_page=?,opened=? WHERE id=?',
    [page, DateTime.now().millisecondsSinceEpoch, id],
  );

  Future<List<BookMark>> marks(int id) async =>
      (await db
              .customSelect(
                'SELECT * FROM library_marks WHERE book=? ORDER BY page,id',
                variables: [Variable.withInt(id)],
              )
              .get())
          .map(BookMark.row)
          .toList();

  Future<void> annotate(
    Book book,
    int page,
    MarkType kind, {
    String text = '',
    int shade = 0,
    List<List<double>> boxes = const [],
  }) async {
    if (page < 1 ||
        page > book.pages ||
        shade < 0 ||
        shade > 2 ||
        (kind == MarkType.note && text.trim().isEmpty) ||
        (kind == MarkType.highlight && boxes.isEmpty) ||
        boxes.any(
          (b) =>
              b.length != 4 ||
              b.any((v) => !v.isFinite || v < 0 || v > 1) ||
              b[0] >= b[2] ||
              b[1] >= b[3],
        )) {
      throw ArgumentError('Invalid annotation');
    }
    await db.customStatement(
      'INSERT INTO library_marks(book,page,kind,body,shade,boxes) VALUES(?,?,?,?,?,?) ON CONFLICT DO NOTHING',
      [book.id, page, kind.name, text.trim(), shade, jsonEncode(boxes)],
    );
  }

  Future<void> editNote(int mark, String text) async {
    if (text.trim().isEmpty) throw ArgumentError('Empty note');
    await db.customStatement(
      "UPDATE library_marks SET body=? WHERE id=? AND kind='note'",
      [text.trim(), mark],
    );
  }

  Future<void> unmark(int id) =>
      db.customStatement('DELETE FROM library_marks WHERE id=?', [id]);
  Future<Map<String, int>> courses(int id) async {
    final rows = await db
        .customSelect(
          'SELECT section,taught FROM library_courses WHERE book=? ORDER BY section',
          variables: [Variable.withInt(id)],
        )
        .get();
    return {
      for (final r in rows) r.read<String>('section'): r.read<int>('taught'),
    };
  }

  Future<void> teach(Book book, String section, int page) async {
    if (section.trim().isEmpty || page < 1 || page > book.pages) {
      throw ArgumentError('Invalid progress');
    }
    await db.customStatement(
      'INSERT INTO library_courses(book,section,taught) VALUES(?,?,?) ON CONFLICT(book,section) DO UPDATE SET taught=excluded.taught',
      [book.id, section.trim(), page],
    );
  }

  Future<void> removeCourse(int id, String section) => db.customStatement(
    'DELETE FROM library_courses WHERE book=? AND section=?',
    [id, section],
  );
}
