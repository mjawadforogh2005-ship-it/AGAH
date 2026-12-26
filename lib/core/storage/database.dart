import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/planner.dart';
import 'library_store.dart';
import 'records_store.dart';
part 'database.g.dart';
part 'daily_store.dart';

@DataClassName('ProfileRow')
class Profiles extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get language => text()();
  TextColumn get role => text()();
  TextColumn get detail => text()();
  TextColumn get grades => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LessonRow')
class Lessons extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get label => text()();
  IntColumn get weekday => integer()();
  IntColumn get starts => integer()();
  IntColumn get ends => integer()();
}

@DriftDatabase(tables: [Profiles, Lessons])
class AgahDatabase extends _$AgahDatabase
    with DailyStorage
    implements PlannerStore {
  AgahDatabase(super.e);
  AgahDatabase.local()
    : super(
        driftDatabase(
          name: 'agah_planner',
          web: DriftWebOptions(
            sqlite3Wasm: Uri.parse('sqlite3.wasm'),
            driftWorker: Uri.parse('drift_worker.js'),
          ),
        ),
      );

  @override
  int get schemaVersion => 4;

  // Display settings stay on the current device across backup restores.
  Future<void> _displayOptions() => customStatement(
    'CREATE TABLE IF NOT EXISTS local_display(id INTEGER PRIMARY KEY CHECK(id=1), mode TEXT NOT NULL)',
  );
  Future<String?> readAppearance() async {
    await _displayOptions();
    return (await customSelect(
      'SELECT mode FROM local_display WHERE id=1',
    ).getSingleOrNull())?.read<String>('mode');
  }

  Future<void> saveAppearance(String mode) async {
    if (!const {'system', 'light', 'dark'}.contains(mode)) {
      throw ArgumentError.value(mode);
    }
    await _displayOptions();
    await customStatement(
      'INSERT OR REPLACE INTO local_display (id,mode) VALUES (1,?)',
      [mode],
    );
  }

  Future<void> _dates() => customStatement(
    'CREATE TABLE IF NOT EXISTS local_calendar(id INTEGER PRIMARY KEY CHECK(id=1), kind TEXT NOT NULL)',
  );
  Future<String?> readCalendar() async {
    await _dates();
    return (await customSelect(
      'SELECT kind FROM local_calendar WHERE id=1',
    ).getSingleOrNull())?.read<String>('kind');
  }

  Future<void> saveCalendar(String kind) async {
    if (!const {'solar', 'gregorian', 'lunar'}.contains(kind)) {
      throw ArgumentError.value(kind);
    }
    await _dates();
    await customStatement(
      'INSERT OR REPLACE INTO local_calendar(id,kind) VALUES(1,?)',
      [kind],
    );
  }

  Future<void> _options() => customStatement(
    'CREATE TABLE IF NOT EXISTS local_options(option_name TEXT PRIMARY KEY, enabled INTEGER NOT NULL CHECK(enabled IN (0,1)))',
  );
  Future<Map<String, bool>> readOptions() async {
    await _options();
    final rows = await customSelect(
      'SELECT option_name, enabled FROM local_options',
    ).get();
    return {
      for (final row in rows)
        row.read<String>('option_name'): row.read<int>('enabled') == 1,
    };
  }

  Future<void> saveOption(String key, bool value) async {
    if (!const {'twelve', 'lockOnLeave'}.contains(key)) {
      throw ArgumentError.value(key);
    }
    await _options();
    await customStatement(
      'INSERT OR REPLACE INTO local_options(option_name,enabled) VALUES(?,?)',
      [key, value ? 1 : 0],
    );
  }

  late final records = RecordsStore(this);
  late final library = LibraryStore(this);
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await library.install();
      await installDaily();
      await records.install();
    },
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) await library.install();
      if (from < 3) await installDaily();
      if (from < 4) await records.install();
    }),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  @override
  Future<Planner> read() => transaction(() async {
    final row = await select(profiles).getSingleOrNull();
    final items = await select(lessons).get();
    final profile = row == null
        ? null
        : Profile(
            name: row.name,
            language: Language.values.byName(row.language),
            role: Role.values.byName(row.role),
            detail: row.detail,
            grades: row.grades.isEmpty
                ? const []
                : row.grades.split(',').map(int.parse).toList(),
          );
    return Planner(
      profile: profile,
      tasks: await readTasks(),
      exams: profile == null ? const [] : await records.times(profile.role),
      alerts: await readAlerts(),
      lessons: [
        for (final item in items)
          Lesson(
            id: item.id,
            title: item.title,
            group: item.label,
            day: item.weekday,
            start: item.starts,
            end: item.ends,
          ),
      ],
    );
  });

  @override
  Future<void> saveProfile(Profile profile) async {
    if (!profile.valid) throw ArgumentError('Invalid profile');
    await into(profiles).insertOnConflictUpdate(
      ProfileRow(
        id: 1,
        name: profile.name.trim(),
        language: profile.language.name,
        role: profile.role.name,
        detail: profile.detail.trim(),
        grades: profile.grades.join(','),
      ),
    );
  }

  @override
  Future<void> saveLesson(Lesson lesson) => transaction(() async {
    if (!lesson.valid) throw ArgumentError('Invalid lesson');
    final snapshot = await read();
    if (snapshot.profile == null) throw StateError('Profile required');
    final conflict = snapshot.conflict(lesson);
    if (conflict != null) throw Overlap(conflict);
    final row = LessonsCompanion.insert(
      title: lesson.title.trim(),
      label: lesson.group.trim(),
      weekday: lesson.day,
      starts: lesson.start,
      ends: lesson.end,
    );
    final id = lesson.id;
    if (id == null) {
      await into(lessons).insert(row);
    } else {
      final count = await (update(
        lessons,
      )..where((t) => t.id.equals(id))).write(row);
      if (count != 1) throw StateError('Lesson no longer exists');
    }
  });

  @override
  Future<void> removeLesson(int id) async {
    await (delete(lessons)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> clear() => transaction(() async {
    await records.clear();
    await clearDaily();
    await library.clear();
    await delete(lessons).go();
    await delete(profiles).go();
    await customStatement("DROP TABLE IF EXISTS local_pin_v1");
  });
}
