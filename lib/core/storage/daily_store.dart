part of 'database.dart';

mixin DailyStorage on GeneratedDatabase {
  Future<void> installDaily() async {
    await customStatement('''CREATE TABLE daily_tasks(
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      subject TEXT NOT NULL, due_day INTEGER NOT NULL,
      minute INTEGER NOT NULL CHECK(minute BETWEEN -1 AND 1439),
      priority INTEGER NOT NULL CHECK(priority IN (0,1)),
      done INTEGER NOT NULL CHECK(done IN (0,1)))''');
    await customStatement('''CREATE TABLE alert_options(
      id INTEGER PRIMARY KEY CHECK(id=1), lead INTEGER NOT NULL,
      tasks INTEGER NOT NULL, desktop INTEGER NOT NULL)''');
    await customStatement('''CREATE TABLE delivered_alerts(
      token TEXT PRIMARY KEY, stamp INTEGER NOT NULL)''');
  }

  Future<List<DayTask>> readTasks() async {
    final rows = await customSelect('SELECT * FROM daily_tasks ORDER BY id')
        .get();
    return [
      for (final r in rows)
        DayTask(
          id: r.read('id'),
          title: r.read('title'),
          subject: r.read('subject'),
          date: dateFromKey(r.read('due_day')),
          minute: r.read<int>('minute') == -1 ? null : r.read<int>('minute'),
          priority: r.read<int>('priority') == 1,
          done: r.read<int>('done') == 1,
        ),
    ];
  }

  Future<AlertPrefs> readAlerts() async {
    final r = await customSelect('SELECT * FROM alert_options WHERE id=1')
        .getSingleOrNull();
    if (r == null) return const AlertPrefs();
    return AlertPrefs(
      lead: r.read('lead'),
      tasks: r.read<int>('tasks') == 1,
      desktop: r.read<int>('desktop') == 1,
    );
  }

  Future<void> saveTask(DayTask task) => transaction(() async {
    if (!task.valid) throw ArgumentError('Invalid task');
    final args = [
      task.title.trim(),
      task.subject.trim(),
      dateKey(task.date),
      task.minute ?? -1,
      task.priority ? 1 : 0,
    ];
    if (task.id == null) {
      final profile = await customSelect('SELECT id FROM profiles WHERE id=1')
          .getSingleOrNull();
      if (profile == null) throw StateError('Profile required');
      await customStatement(
        '''INSERT INTO daily_tasks
         (title,subject,due_day,minute,priority,done) VALUES (?,?,?,?,?,?)''',
        [...args, task.done ? 1 : 0],
      );
    } else {
      await customStatement(
        '''UPDATE daily_tasks SET title=?,subject=?,due_day=?,
        minute=?,priority=? WHERE id=?''',
        [...args, task.id],
      );
      await _checkTask();
    }
  });

  Future<void> _checkTask() async {
    if ((await customSelect(
          'SELECT changes() AS n',
        ).getSingle()).read<int>('n') !=
        1) {
      throw StateError('Task no longer exists');
    }
  }

  Future<void> setDone(int id, bool value) => transaction(() async {
    await customStatement('UPDATE daily_tasks SET done=? WHERE id=?', [
      value ? 1 : 0,
      id,
    ]);
    await _checkTask();
  });
  Future<void> removeTask(int id) =>
      customStatement('DELETE FROM daily_tasks WHERE id=?', [id]);
  Future<void> saveAlerts(AlertPrefs prefs) async {
    if (!leadChoices.contains(prefs.lead)) {
      throw ArgumentError('Invalid reminder');
    }
    await customStatement(
      '''INSERT INTO alert_options(id,lead,tasks,desktop) VALUES(1,?,?,?)
        ON CONFLICT(id) DO UPDATE SET lead=excluded.lead,tasks=excluded.tasks,desktop=excluded.desktop''',
      [prefs.lead, prefs.tasks ? 1 : 0, prefs.desktop ? 1 : 0],
    );
  }

  // A unique occurrence is delivered once across restarts or competing tabs.
  Future<bool> claimAlert(String key, DateTime at) => transaction(() async {
    await customStatement('DELETE FROM delivered_alerts WHERE stamp < ?', [
      at.subtract(const Duration(days: 8)).millisecondsSinceEpoch,
    ]);
    await customStatement(
      'INSERT OR IGNORE INTO delivered_alerts VALUES(?,?)',
      [key, at.millisecondsSinceEpoch],
    );
    return (await customSelect(
          'SELECT changes() AS n',
        ).getSingle()).read<int>('n') ==
        1;
  });

  Future<void> clearDaily() async {
    await customStatement('DELETE FROM delivered_alerts');
    await customStatement('DELETE FROM alert_options');
    await customStatement('DELETE FROM daily_tasks');
  }
}
