import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/planner.dart';

class RecordsStore {
  RecordsStore(this.db);
  final GeneratedDatabase db;

  Future<void> install() async {
    await db.customStatement('''CREATE TABLE study_groups(
      id INTEGER PRIMARY KEY AUTOINCREMENT, role TEXT NOT NULL,
      title TEXT NOT NULL, name_key TEXT NOT NULL, UNIQUE(role,name_key))''');
    await db.customStatement('''CREATE TABLE learners(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cohort INTEGER NOT NULL REFERENCES study_groups(id) ON DELETE CASCADE,
      label TEXT NOT NULL, active INTEGER NOT NULL CHECK(active IN(0,1)))''');
    await db.customStatement('CREATE INDEX roster ON learners(cohort,id)');
    await db.customStatement('''CREATE TABLE class_records(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cohort INTEGER NOT NULL REFERENCES study_groups(id) ON DELETE CASCADE,
      exam INTEGER NOT NULL CHECK(exam IN(0,1)), subject TEXT NOT NULL,
      title TEXT NOT NULL, subject_key TEXT NOT NULL, title_key TEXT NOT NULL,
      day INTEGER NOT NULL, minute INTEGER NOT NULL CHECK(minute BETWEEN -1 AND 1439),
      maximum INTEGER NOT NULL, marks TEXT NOT NULL,
      UNIQUE(cohort,exam,subject_key,title_key,day,minute))''');
    await db.customStatement(
      'CREATE INDEX exam_dates ON class_records(exam,day,minute)',
    );
  }

  Future<void> clear() => db.customStatement('DELETE FROM study_groups');
  Future<int> _id() async =>
      (await db.customSelect('SELECT last_insert_rowid() AS n').getSingle())
          .read<int>('n');

  Future<void> _checkRole(Role role) async {
    final owner = await db
        .customSelect('SELECT role FROM profiles WHERE id=1')
        .getSingleOrNull();
    if (owner == null || owner.read<String>('role') != role.name) {
      throw RecordProblem.stale;
    }
  }

  Future<List<StudyGroup>> _groups(Role role) async {
    final rows = await db
        .customSelect(
          'SELECT id,title FROM study_groups WHERE role=? ORDER BY id',
          variables: [Variable.withString(role.name)],
        )
        .get();
    return [for (final r in rows) StudyGroup(r.read('id'), r.read('title'))];
  }

  Future<List<Learner>> _people(int group) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM learners WHERE cohort=? ORDER BY id',
          variables: [Variable.withInt(group)],
        )
        .get();
    return [
      for (final r in rows)
        Learner(r.read('id'), r.read('label'), r.read<int>('active') == 1),
    ];
  }

  Map<int, int?> _marks(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return map.map((k, v) => MapEntry(int.parse(k), v as int?));
  }

  Future<RegisterData> load(Role role, {int? group}) => db.transaction(
    () async {
      await _checkRole(role);
      var groups = await _groups(role);
      if (!role.managesGroup && groups.isEmpty) {
        await db.customStatement(
          "INSERT INTO study_groups(role,title,name_key) VALUES(?,'','')",
          [role.name],
        );
        final id = await _id();
        await db.customStatement(
          "INSERT INTO learners(cohort,label,active) VALUES(?,'',1)",
          [id],
        );
        groups = [StudyGroup(id, '')];
      }
      if (groups.isEmpty) return const RegisterData();
      final selected = groups.firstWhere(
        (e) => e.id == group,
        orElse: () => groups.first,
      );
      final people = await _people(selected.id);
      final rows = await db
          .customSelect(
            'SELECT * FROM class_records WHERE cohort=? ORDER BY day DESC,minute DESC,id DESC',
            variables: [Variable.withInt(selected.id)],
          )
          .get();
      return RegisterData(
        groups: groups,
        group: selected,
        people: people,
        entries: [
          for (final r in rows)
            ClassRecord(
              id: r.read('id'),
              groupId: selected.id,
              exam: r.read<int>('exam') == 1,
              subject: r.read('subject'),
              title: r.read('title'),
              date: dateFromKey(r.read('day')),
              minute: r.read<int>('minute') < 0 ? null : r.read<int>('minute'),
              maximum: r.read('maximum'),
              values: _marks(r.read('marks')),
            ),
        ],
      );
    },
  );

  // Read-only, role-scoped summary. Do not load names or create a class
  // as a side effect of a question.
  Future<List<({String group, String subject, LearningTotals totals})>>
  subjectTotals(Role role) => db.transaction(() async {
    await _checkRole(role);
    final rows = await db
        .customSelect(
          '''SELECT g.title AS section,r.cohort,r.exam,r.subject,r.subject_key,r.day,r.maximum,r.marks
     FROM class_records r JOIN study_groups g ON g.id=r.cohort
     WHERE g.role=? ORDER BY g.id,r.subject_key,r.id''',
          variables: [Variable.withString(role.name)],
        )
        .get();
    final entries = <(String, String), List<ClassRecord>>{};
    for (final row in rows) {
      final k = (row.read<String>('section'), row.read<String>('subject_key'));
      (entries[k] ??= []).add(
        ClassRecord(
          groupId: row.read('cohort'),
          exam: row.read<int>('exam') == 1,
          subject: row.read('subject'),
          date: dateFromKey(row.read('day')),
          maximum: row.read('maximum'),
          values: _marks(row.read('marks')),
        ),
      );
    }
    return [
      for (final entry in entries.entries)
        (
          group: entry.key.$1,
          subject: entry.value.last.subject,
          totals: LearningTotals(entry.value),
        ),
    ];
  });

  // The planner only needs exam times, never the class list or individual scores.
  Future<List<ExamTime>> times(Role role) async {
    final rows = await db
        .customSelect(
          '''SELECT r.id,r.cohort,r.title,r.subject,r.day,r.minute,g.title AS section
      FROM class_records r JOIN study_groups g ON g.id=r.cohort
      WHERE r.exam=1 AND g.role=? ORDER BY r.day,CASE WHEN r.minute<0 THEN 1440 ELSE r.minute END,r.id''',
          variables: [Variable.withString(role.name)],
        )
        .get();
    return [
      for (final r in rows)
        ExamTime(
          r.read('id'),
          r.read('cohort'),
          [
            r.read<String>('subject'),
            r.read<String>('title'),
            if (role.managesGroup) r.read<String>('section'),
          ].join(' · '),
          dateFromKey(r.read('day')),
          r.read<int>('minute') < 0 ? null : r.read<int>('minute'),
        ),
    ];
  }

  Future<int> saveGroup(
    Role role,
    String name,
    List<String> additions, {
    int? id,
    List<Learner> existing = const [],
  }) => db.transaction(() async {
    await _checkRole(role);
    if (!role.managesGroup || name.trim().isEmpty || name.length > 320) {
      throw RecordProblem.invalid;
    }
    final names = [for (final p in existing) p.label, ...additions];
    if (names.any((s) => s.trim().isEmpty || s.length > 320)) {
      throw RecordProblem.invalid;
    }
    if (!existing.any((e) => e.active) && additions.isEmpty) {
      throw RecordProblem.noPeople;
    }
    final groups = await _groups(role);
    if (groups.any(
          (g) => g.id != id && recordKey(g.title) == recordKey(name),
        ) ||
        names.map(recordKey).toSet().length != names.length) {
      throw RecordProblem.duplicate;
    }
    int target;
    if (id == null) {
      if (existing.isNotEmpty) throw RecordProblem.invalid;
      await db.customStatement(
        'INSERT INTO study_groups(role,title,name_key) VALUES(?,?,?)',
        [role.name, name.trim(), recordKey(name)],
      );
      target = await _id();
    } else {
      target = id;
      if (!groups.any((g) => g.id == target)) throw RecordProblem.stale;
      final previous = await _people(target);
      final original = {for (final p in previous) p.id: p};
      if (existing.map((p) => p.id).toSet().length != existing.length ||
          existing.length != previous.length ||
          existing.any((p) => !original.containsKey(p.id))) {
        throw RecordProblem.stale;
      }
      await db.customStatement(
        'UPDATE study_groups SET title=?,name_key=? WHERE id=?',
        [name.trim(), recordKey(name), target],
      );
      for (final p in existing) {
        final before = original[p.id]!;
        if (before.label == p.label.trim() && before.active == p.active) {
          continue;
        }
        await db.customStatement(
          'UPDATE learners SET label=?,active=? WHERE id=? AND cohort=?',
          [p.label.trim(), p.active ? 1 : 0, p.id, target],
        );
      }
    }
    for (final label in additions) {
      await db.customStatement(
        'INSERT INTO learners(cohort,label,active) VALUES(?,?,1)',
        [target, label.trim()],
      );
    }
    return target;
  });

  Future<void> removeGroup(Role role, int id) => db.transaction(() async {
    await _checkRole(role);
    if (!role.managesGroup) throw RecordProblem.invalid;
    await db.customStatement('DELETE FROM study_groups WHERE role=? AND id=?', [
      role.name,
      id,
    ]);
  });

  Future<int> save(Role role, ClassRecord r) => db.transaction(() async {
    await _checkRole(role);
    if (!r.validAt(DateTime.now())) throw RecordProblem.invalid;
    if (!(await _groups(role)).any((g) => g.id == r.groupId)) {
      throw RecordProblem.stale;
    }
    final people = await _people(r.groupId);
    final active = {
      for (final p in people)
        if (p.active) p.id,
    };
    final previous = <int>{};
    if (r.id != null) {
      final row = await db
          .customSelect(
            'SELECT exam,marks FROM class_records WHERE id=? AND cohort=?',
            variables: [Variable.withInt(r.id!), Variable.withInt(r.groupId)],
          )
          .getSingleOrNull();
      if (row == null || (row.read<int>('exam') == 1) != r.exam) {
        throw RecordProblem.stale;
      }
      previous.addAll(_marks(row.read('marks')).keys);
    }
    final entered = r.values.keys.toSet();
    if (!entered.containsAll(r.id == null ? active : previous) ||
        !active.union(previous).containsAll(entered)) {
      throw RecordProblem.stale;
    }
    final duplicate = await db
        .customSelect(
          '''SELECT id FROM class_records WHERE cohort=? AND exam=?
       AND subject_key=? AND title_key=? AND day=? AND minute=? AND id<>?''',
          variables: [
            Variable.withInt(r.groupId),
            Variable.withInt(r.exam ? 1 : 0),
            Variable.withString(recordKey(r.subject)),
            Variable.withString(recordKey(r.title)),
            Variable.withInt(dateKey(r.date)),
            Variable.withInt(r.minute ?? -1),
            Variable.withInt(r.id ?? -1),
          ],
        )
        .get();
    if (duplicate.isNotEmpty) throw RecordProblem.duplicate;
    final args = [
      r.subject.trim(),
      r.title.trim(),
      recordKey(r.subject),
      recordKey(r.title),
      dateKey(r.date),
      r.minute ?? -1,
      r.maximum,
      jsonEncode(r.values.map((k, v) => MapEntry('$k', v))),
    ];
    if (r.id != null) {
      await db.customStatement(
        '''UPDATE class_records SET subject=?,title=?,subject_key=?,title_key=?,
        day=?,minute=?,maximum=?,marks=? WHERE id=? AND cohort=?''',
        [...args, r.id, r.groupId],
      );
      return r.id!;
    }
    await db.customStatement(
      '''INSERT INTO class_records(cohort,exam,subject,title,subject_key,title_key,day,minute,maximum,marks)
      VALUES(?,?,?,?,?,?,?,?,?,?)''',
      [r.groupId, r.exam ? 1 : 0, ...args],
    );
    return _id();
  });

  Future<void> remove(Role role, int id) => db.transaction(() async {
    await _checkRole(role);
    await db.customStatement(
      'DELETE FROM class_records WHERE id=? AND cohort IN(SELECT id FROM study_groups WHERE role=?)',
      [id, role.name],
    );
  });
}
