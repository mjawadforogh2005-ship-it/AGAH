part of 'backup_store.dart';

void _require(bool ok) {
  if (!ok) throw BackupProblem.invalid;
}

const _textFields = {
  'name',
  'language',
  'role',
  'detail',
  'grades',
  'title',
  'label',
  'subject',
  'token',
  'name_key',
  'subject_key',
  'title_key',
  'marks',
  'digest',
  'kind',
  'body',
  'boxes',
  'section',
};
bool _flag(dynamic i) => i == 0 || i == 1;
bool _hasText(String s) => s.trim().isNotEmpty;

DateTime _date(int day) {
  _require(day >= 19000101 && day <= 22001231);
  final d = dateFromKey(day);
  _require(dateKey(d) == day);
  return d;
}

void _validate(_Tables rows, bool full) {
  for (final entry in _columns.entries) {
    final columns = entry.value.split(',');
    final ids = <int>{};
    final items = rows[entry.key]!;
    _require(items.length <= 150000);
    if (!full && entry.key.startsWith('library_')) _require(items.isEmpty);
    for (final row in items) {
      _require(row.length == columns.length);
      for (final k in columns) {
        final v = row[k];
        if (_textFields.contains(k)) {
          _require(v is String && !v.contains('\x00'));
        } else {
          _require(v is int && v >= -1 && v <= 9007199254740991);
        }
      }
      if (row.containsKey('id')) {
        final id = row['id'] as int;
        _require(id > 0 && id < 9007199254740991 && ids.add(id));
      }
    }
  }
  final p = rows['profiles']!.single;
  final grades = p['grades'] as String;
  _require(
    p['id'] == 1 &&
        Profile(
          name: p['name'],
          language: Language.values.byName(p['language']),
          role: Role.values.byName(p['role']),
          detail: p['detail'],
          grades: grades.isEmpty
              ? const []
              : grades.split(',').map(int.parse).toList(),
        ).valid,
  );
  final lessons = <Lesson>[];
  for (final r in rows['lessons']!) {
    final l = Lesson(
      id: r['id'],
      title: r['title'],
      group: r['label'],
      day: r['weekday'],
      start: r['starts'],
      end: r['ends'],
    );
    _require(l.valid);
    lessons.add(l);
  }
  lessons.sort(
    (a, b) =>
        a.day == b.day ? a.start.compareTo(b.start) : a.day.compareTo(b.day),
  );
  for (var i = 1; i < lessons.length; i++) {
    _require(!lessons[i].collidesWith(lessons[i - 1]));
  }
  for (final r in rows['daily_tasks']!) {
    _require(
      _flag(r['priority']) &&
          _flag(r['done']) &&
          DayTask(
            title: r['title'],
            subject: r['subject'],
            date: _date(r['due_day']),
            minute: r['minute'] == -1 ? null : r['minute'],
          ).valid,
    );
  }
  for (final r in rows['alert_options']!) {
    _require(
      r['id'] == 1 &&
          leadChoices.contains(r['lead']) &&
          _flag(r['tasks']) &&
          _flag(r['desktop']),
    );
  }
  final tokens = <String>{};
  for (final r in rows['delivered_alerts']!) {
    _require(tokens.add(r['token']) && r['stamp'] >= 0);
  }
  _validateRegister(rows);
  _validateLibrary(rows);
}

void _validateRegister(_Tables rows) {
  final groups = <int, Role>{};
  final keys = <(Role, String)>{};
  final active = <int>{};
  for (final r in rows['study_groups']!) {
    final role = Role.values.byName(r['role']);
    final name = r['title'] as String;
    _require(
      (role.managesGroup ? _hasText(name) : name.isEmpty) &&
          name.length <= 320 &&
          recordKey(name) == r['name_key'] &&
          keys.add((role, recordKey(name))),
    );
    groups[r['id']] = role;
  }
  final roster = <int, int>{};
  final labels = <(int, String)>{};
  for (final r in rows['learners']!) {
    final g = r['cohort'] as int;
    final group = groups[g]!;
    final name = r['label'] as String;
    _require(
      (group.managesGroup ? _hasText(name) : name.isEmpty) &&
          name.length <= 320 &&
          labels.add((g, recordKey(name))) &&
          _flag(r['active']),
    );
    if (r['active'] == 1) active.add(g);
    roster[r['id']] = g;
  }
  _require(active.containsAll(groups.keys));
  final events = <(int, bool, String, String, int, int)>{};
  for (final r in rows['class_records']!) {
    final g = r['cohort'] as int;
    final values = <int, int?>{};
    for (final e in (jsonDecode(r['marks']) as _Row).entries) {
      final id = int.parse(e.key);
      _require(e.key == '$id' && roster[id] == g);
      values[id] = e.value as int?;
    }
    final event = ClassRecord(
      groupId: g,
      exam: r['exam'] == 1,
      subject: r['subject'],
      title: r['title'],
      maximum: r['maximum'],
      date: _date(r['day']),
      minute: r['minute'] == -1 ? null : r['minute'],
      values: values,
    );
    // Accept attendance previously recorded in another timezone.
    _require(
      _flag(r['exam']) &&
          event.validAt(event.date) &&
          recordKey(event.subject) == r['subject_key'] &&
          recordKey(event.title) == r['title_key'] &&
          events.add((
            g,
            event.exam,
            r['subject_key'] as String,
            r['title_key'] as String,
            r['day'] as int,
            r['minute'] as int,
          )),
    );
  }
}

void _validateLibrary(_Tables rows) {
  final pages = <int, int>{};
  final digests = <String>{};
  for (final r in rows['library_books']!) {
    _require(
      _hasText(r['title']) &&
          _hasText(r['subject']) &&
          r['grade'] >= 0 &&
          r['grade'] <= 12 &&
          r['pages'] > 0 &&
          r['current_page'] >= 1 &&
          r['current_page'] <= r['pages'] &&
          r['size'] > 0 &&
          r['size'] <= 64 * 1024 * 1024 &&
          digests.add(r['digest']),
    );
    pages[r['id']] = r['pages'];
  }
  final sections = <(int, String)>{};
  for (final r in rows['library_courses']!) {
    _require(
      _hasText(r['section']) &&
          r['taught'] > 0 &&
          r['taught'] <= pages[r['book']]! &&
          sections.add((r['book'] as int, r['section'] as String)),
    );
  }
  final bookmarks = <(int, int)>{};
  for (final r in rows['library_marks']!) {
    final kind = MarkType.values.byName(r['kind']);
    final boxes = jsonDecode(r['boxes']) as List;
    _require(
      r['page'] > 0 &&
          r['page'] <= pages[r['book']]! &&
          r['shade'] >= 0 &&
          r['shade'] <= 2,
    );
    if (kind == MarkType.note) _require(_hasText(r['body']));
    if (kind == MarkType.bookmark) {
      _require(bookmarks.add((r['book'] as int, r['page'] as int)));
    }
    if (kind == MarkType.highlight) _require(boxes.isNotEmpty);
    for (final b in boxes) {
      _require(
        b is List &&
            b.length == 4 &&
            b.every((v) => v is num && v.isFinite && v >= 0 && v <= 1) &&
            b[0] < b[2] &&
            b[1] < b[3],
      );
    }
  }
}
