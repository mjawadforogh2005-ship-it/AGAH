part of 'planner.dart';

// Dates and minutes follow the device's civil clock, even after a zone change.
int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
DateTime dateFromKey(int key) =>
    DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);
int minuteOf(DateTime t) => t.hour * 60 + t.minute;
DateTime onDate(DateTime date, [int minutes = 0, int offset = 0]) => DateTime(
  date.year,
  date.month,
  date.day + offset,
  minutes ~/ 60,
  minutes % 60,
);

enum TaskView { open, today, later, overdue, done }

class DayTask {
  const DayTask({
    this.id,
    required this.title,
    required this.date,
    this.subject = '',
    this.minute,
    this.priority = false,
    this.done = false,
  });
  final int? id;
  final String title, subject;
  final DateTime date;
  final int? minute;
  final bool priority, done;

  bool get valid =>
      title.trim().isNotEmpty &&
      title.length <= 480 &&
      subject.length <= 320 &&
      date.year >= 1900 &&
      date.year <= 2200 &&
      (minute == null || (minute! >= 0 && minute! < 1440));
  DateTime get due => onDate(date, minute ?? 1439);
  bool dueToday(DateTime now) => dateKey(date) == dateKey(now);
  bool late(DateTime now) => !done && due.isBefore(onDate(now, minuteOf(now)));
  bool visible(TaskView filter, DateTime now) => switch (filter) {
    TaskView.open => !done,
    TaskView.today => dueToday(now),
    TaskView.later => !done && dateKey(date) > dateKey(now),
    TaskView.overdue => late(now),
    TaskView.done => done,
  };
  DayTask withDone(bool value) => DayTask(
    id: id,
    title: title,
    subject: subject,
    date: date,
    minute: minute,
    priority: priority,
    done: value,
  );
}

List<DayTask> orderedTasks(Iterable<DayTask> items, DateTime now) {
  return items.toList()..sort((a, b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    if (a.late(now) != b.late(now)) return a.late(now) ? -1 : 1;
    final d = dateKey(a.date).compareTo(dateKey(b.date));
    if (d != 0) return d;
    if (a.priority != b.priority) return a.priority ? -1 : 1;
    final time = (a.minute ?? 1440).compareTo(b.minute ?? 1440);
    return time == 0 ? (a.id ?? 0).compareTo(b.id ?? 0) : time;
  });
}

const leadChoices = [-1, 0, 5, 10, 15, 30];

class AlertPrefs {
  const AlertPrefs({this.lead = 10, this.tasks = true, this.desktop = false});
  final int lead;
  final bool tasks, desktop;
}

class Occurrence {
  const Occurrence(this.lesson, this.start);
  final Lesson lesson;
  final DateTime start;
  DateTime get end => onDate(start, lesson.end);
}

// Find the next occurrence, including next week and the day after a rest day.
Occurrence nextOccurrence(
  Lesson l,
  DateTime now, {
  bool includeCurrent = false,
}) {
  final delta = (l.day - now.weekday) % 7;
  final after = includeCurrent
      ? minuteOf(now) >= l.end
      : minuteOf(now) >= l.start;
  return Occurrence(l, onDate(now, l.start, delta == 0 && after ? 7 : delta));
}

extension Agenda on Planner {
  Lesson? current(DateTime now) =>
      lessons.where((l) => l.ongoing(now)).firstOrNull;
  Occurrence? following(DateTime now) {
    Occurrence? best;
    for (final l in lessons) {
      final candidate = nextOccurrence(l, now);
      if (best == null || candidate.start.isBefore(best.start)) {
        best = candidate;
      }
    }
    return best;
  }

  List<DayTask> taskList(TaskView view, DateTime now) =>
      orderedTasks(tasks.where((e) => e.visible(view, now)), now);
}

class AlertItem {
  const AlertItem(
    this.key,
    this.title,
    this.context,
    this.when, {
    this.task = false,
    this.exam = false,
  });
  final String key, title, context;
  final DateTime when;
  final bool task, exam;
}

// A late tab may catch up briefly. Old sessions stay visible on the timetable
// without flooding the reader with obsolete alerts when the app is reopened.
List<AlertItem> alertsDue(Planner plan, DateTime time) {
  final now = onDate(time, minuteOf(time));
  final result = <AlertItem>[];
  final lead = plan.alerts.lead;
  if (lead >= 0) {
    for (final exam in plan.exams) {
      if (exam.minute == null) continue;
      final diff = exam.starts.difference(now).inMinutes;
      if (diff < -1 || diff > lead) continue;
      result.add(
        AlertItem(
          'exam/${exam.id}/${dateKey(exam.date)}/${exam.minute}',
          exam.label,
          '',
          exam.starts,
          exam: true,
        ),
      );
    }
    for (final l in plan.lessons) {
      final occurrence = nextOccurrence(l, now, includeCurrent: true);
      final remaining = occurrence.start.difference(now).inMinutes;
      if (remaining > lead || remaining < -1) continue;
      final key = 'lesson/${l.id}/${dateKey(occurrence.start)}/${l.start}';
      result.add(AlertItem(key, l.title, l.group, occurrence.start));
    }
  }
  if (plan.alerts.tasks) {
    for (final t in plan.tasks) {
      if (t.done || t.minute == null) continue;
      final elapsed = now.difference(t.due).inMinutes;
      if (elapsed < 0 || elapsed > 5) continue;
      final key = 'task/${t.id}/${dateKey(t.date)}/${t.minute}';
      result.add(AlertItem(key, t.title, t.subject, t.due, task: true));
    }
  }
  return result..sort((a, b) => a.when.compareTo(b.when));
}
