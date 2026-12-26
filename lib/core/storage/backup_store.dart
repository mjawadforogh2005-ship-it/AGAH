import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models/planner.dart';
import 'backup_cipher.dart';
import 'database.dart';
import 'library_store.dart';

part 'backup_validation.dart';

// Only these columns may cross the file boundary. PDF bytes are stored
// contiguously after the metadata, never encoded as base64 or executed as SQL.
const _columns = {
  'profiles': 'id,name,language,role,detail,grades',
  'lessons': 'id,title,label,weekday,starts,ends',
  'daily_tasks': 'id,title,subject,due_day,minute,priority,done',
  'alert_options': 'id,lead,tasks,desktop',
  'delivered_alerts': 'token,stamp',
  'study_groups': 'id,role,title,name_key',
  'learners': 'id,cohort,label,active',
  'class_records': 'id,cohort,exam,subject,title,subject_key,title_key,day,minute,maximum,marks',
  'library_books':
      'id,title,subject,grade,pages,current_page,size,opened,digest',
  'library_marks': 'id,book,page,kind,body,shade,boxes',
  'library_courses': 'book,section,taught',
};
const _metadataLimit = 16 * 1024 * 1024;

typedef _Row = Map<String, dynamic>;
typedef _Tables = Map<String, List<_Row>>;

class BackupSummary {
  BackupSummary._(_Tables tables)
    : name = tables['profiles']!.firstOrNull?['name'],
      role = tables['profiles']!.isEmpty
          ? null
          : Role.values.byName(tables['profiles']!.single['role']),
      lessons = tables['lessons']!.length,
      tasks = tables['daily_tasks']!.length,
      exams = tables['class_records']!.where((r) => r['exam'] == 1).length,
      attendance = tables['class_records']!.where((r) => r['exam'] == 0).length,
      groups = tables['study_groups']!.where((r) => r['title'] != '').length,
      learners = tables['learners']!.where((r) => r['label'] != '').length,
      books = tables['library_books']!.length,
      annotations = tables['library_marks']!.length,
      pdfBytes = tables['library_books']!.fold<int>(
        0,
        (n, r) => n + (r['size'] as int),
      );
  final String? name;
  final Role? role;
  final int lessons,
      tasks,
      exams,
      attendance,
      groups,
      learners,
      books,
      annotations,
      pdfBytes;
}

class BackupReview {
  BackupReview._(this._plan, _Tables current)
    : incoming = BackupSummary._(_plan.rows),
      local = BackupSummary._(current),
      _original = _fingerprint(current);
  final _Snapshot _plan;
  final String _original;
  final BackupSummary local, incoming;
  DateTime get created => _plan.created;
  bool get withBooks => _plan.withBooks;
}

// A new reminder can fire between review and confirmation. Ignore only
// its short-lived delivery log when checking for concurrent edits.
String _fingerprint(_Tables rows) => sha256
    .convert(utf8.encode(jsonEncode({...rows}..remove('delivered_alerts'))))
    .toString();

class _Snapshot {
  _Snapshot(this.created, this.withBooks, this.rows, this.pdfs);
  final DateTime created;
  final bool withBooks;
  final _Tables rows;
  final Map<int, Uint8List> pdfs;
}

class BackupStore {
  const BackupStore(this.db);
  final AgahDatabase db;

  Future<_Tables> _read({bool withBooks = true}) async {
    final result = <String, List<_Row>>{};
    for (final e in _columns.entries) {
      final table = e.key;
      if (!withBooks && table.startsWith('library_')) {
        result[table] = [];
        continue;
      }
      final order = table == 'library_courses'
          ? 'book,section'
          : e.value.split(',').first;
      final values = await db
          .customSelect('SELECT ${e.value} FROM $table ORDER BY $order')
          .get();
      result[table] = [for (final r in values) r.data];
    }
    return result;
  }

  Future<BackupSummary> summary() =>
      db.transaction(() async => BackupSummary._(await _read()));

  Future<Uint8List> export(String password, {bool withBooks = true}) async {
    if (!validPassphrase(password)) throw BackupProblem.password;
    final bytes = await db.transaction(() async {
      final rows = await _read(withBooks: withBooks);
      if (rows['profiles']!.isEmpty) throw BackupProblem.empty;
      final meta = utf8.encode(
        jsonEncode({
          'schema': db.schemaVersion,
          'created': DateTime.now().toUtc().millisecondsSinceEpoch,
          'library': withBooks,
          'tables': rows,
        }),
      );
      final size = 4 + meta.length + BackupSummary._(rows).pdfBytes;
      if (size + backupOverhead > backupLimit || meta.length > _metadataLimit) {
        throw BackupProblem.limit;
      }
      final output = Uint8List(size);
      ByteData.sublistView(output).setUint32(0, meta.length);
      output.setAll(4, meta);
      var offset = 4 + meta.length;
      for (final row in rows['library_books']!) {
        final pdf = await db.library.load(row['id']);
        if (pdf.length != row['size'] ||
            sha256.convert(pdf).toString() != row['digest']) {
          throw BackupProblem.invalid;
        }
        output.setAll(offset, pdf);
        offset += pdf.length;
      }
      _validate(rows, withBooks);
      return output;
    });
    return sealSnapshot(bytes, password);
  }

  Future<BackupReview> review(Uint8List input, String password) async {
    final data = await unlockSnapshot(input, password);
    late _Snapshot snapshot;
    try {
      final len = ByteData.sublistView(data).getUint32(0);
      _require(len <= _metadataLimit && len + 4 <= data.length);
      final meta = jsonDecode(
        utf8.decode(Uint8List.sublistView(data, 4, 4 + len)),
      ) as _Row;
      if (meta['schema'] != db.schemaVersion) throw BackupProblem.version;
      final created = DateTime.fromMillisecondsSinceEpoch(
        meta['created'] as int,
        isUtc: true,
      );
      final full = meta['library'] as bool;
      final tables = meta['tables'] as _Row;
      _require(tables.length == _columns.length);
      final rows = <String, List<_Row>>{
        for (final name in _columns.keys)
          name: (tables[name] as List).cast<_Row>().toList(),
      };
      _validate(rows, full);
      var offset = 4 + len;
      final pdfs = <int, Uint8List>{};
      for (final row in rows['library_books']!) {
        final end = offset + (row['size'] as int);
        _require(end <= data.length);
        final bytes = Uint8List.sublistView(data, offset, end);
        _require(sha256.convert(bytes).toString() == row['digest']);
        pdfs[row['id']] = bytes;
        offset = end;
      }
      _require(offset == data.length);
      snapshot = _Snapshot(created, full, rows, pdfs);
    } on BackupProblem {
      rethrow;
    } catch (_) {
      throw BackupProblem.invalid;
    }
    return db.transaction(() async => BackupReview._(snapshot, await _read()));
  }

  // Called only after the preview and final confirmation. Every delete and
  // insert is in this same transaction, including large PDF blobs.
  Future<void> restore(BackupReview review) => db.transaction(() async {
    if (_fingerprint(await _read()) != review._original) {
      throw BackupProblem.stale;
    }
    final plan = review._plan;
    await db.records.clear();
    await db.clearDaily();
    if (plan.withBooks) await db.library.clear();
    await db.customStatement('DELETE FROM lessons');
    await db.customStatement('DELETE FROM profiles');
    await db.batch((batch) {
      for (final e in _columns.entries) {
        final names = e.value.split(',');
        final marks = List.filled(names.length, '?').join(',');
        final sql = 'INSERT INTO ${e.key} (${e.value}) VALUES ($marks)';
        for (final row in plan.rows[e.key]!) {
          batch.customStatement(sql, [for (final key in names) row[key]]);
        }
      }
    });
    for (final e in plan.pdfs.entries) {
      await db.customStatement(
        'INSERT INTO library_files(book,content) VALUES (?,?)',
        [e.key, e.value],
      );
    }
    _require((await db.customSelect('PRAGMA foreign_key_check').get()).isEmpty);
    _require((await db.read()).profile != null);
  });
}
