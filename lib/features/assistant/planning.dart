import 'dart:math' as math;

import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';
import '../daily/labels.dart';

class FocusSlot {
  const FocusSlot(this.draft, this.reason);
  final DayTask draft;
  final String reason;
  int get start => draft.minute!;
  int get end => start + 25;
}

// Reserve lessons, timed exams and timed tasks. All calculations use
// the same device-local dates and clock minutes as the existing planner.
List<FocusSlot> focusPlan(Planner plan, DateTime now, DateTime day, Strings t) {
  final today = dateKey(day) == dateKey(now);
  if (dateKey(day) < dateKey(now)) return [];
  final role = plan.profile!.role;
  final occupied = <(int, int)>[
    for (final l in plan.onDay(day.weekday)) (l.start, l.end),
    for (final e in plan.exams.where(
      (e) => dateKey(e.date) == dateKey(day) && e.minute != null,
    ))
      (e.minute!, e.minute! + 60),
    for (final task in plan.tasks.where(
      (x) => !x.done && x.dueToday(day) && x.minute != null,
    ))
      (task.minute!, task.minute! + 25),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  final start = today
      ? math.max(7 * 60, ((minuteOf(now) + 9) ~/ 5) * 5)
      : 7 * 60;
  var cursor = start;
  final slots = <FocusSlot>[];
  final candidates =
      <({int rank, int deadline, String title, String category, String why})>[];
  final cutoff = onDate(day, 0, 8);
  final open = orderedTasks(
    plan.tasks.where((x) => !x.done && x.date.isBefore(cutoff)),
    now,
  );
  final prefix = t.say('Focus', 'تمرکز', 'تمرکز');
  for (final task in open) {
    if (task.title.startsWith('[$prefix]') ||
        task.title.startsWith('[Focus]') ||
        task.title.startsWith('[تمرکز]')) {
      continue;
    }
    final due = task.due;
    final late = task.late(now);
    if (due.isBefore(onDate(day)) && !today) continue;
    candidates.add((
      rank: late
          ? 0
          : (task.dueToday(day)
                ? 1
                : task.priority
                ? 3
                : 5),
      deadline: late || !task.dueToday(day) ? 1440 : minuteOf(due),
      title: task.title,
      category: task.subject,
      why: late
          ? t.filter(TaskView.overdue)
          : '${task.priority ? "${t.priority} · " : ""}${t.shortDate(task.date, now)}${task.minute == null ? "" : " · ${t.time(task.minute!)}"}',
    ));
  }
  for (final exam in plan.exams.where(
    (x) =>
        x.upcoming(now) &&
        dateKey(x.date) >= dateKey(day) &&
        x.date.isBefore(cutoff),
  )) {
    final label = role.managesGroup
        ? t.say('Prepare exam', 'آماده‌سازی امتحان', 'ازموینه چمتو کول')
        : t.say('Review', 'مرور', 'بیاکتنه');
    candidates.add((
      rank: dateKey(day) == dateKey(exam.date) ? 1 : 2,
      deadline: dateKey(exam.date) == dateKey(day) ? exam.minute ?? 1440 : 1440,
      title: '$label · ${exam.label}',
      category: '',
      why:
          '${t.reminderExam} · ${t.shortDate(exam.date, now)}${exam.minute == null ? "" : " · ${t.time(exam.minute!)}"}',
    ));
  }
  final anchor = today ? now : onDate(day);
  final lessons = plan.lessons.map((l) => nextOccurrence(l, anchor)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  final prep = role.teaches
      ? t.say('Prepare', 'آمادگی', 'چمتووالی')
      : role.flexible
      ? t.say('Organise', 'هماهنگی', 'همغږي')
      : t.say('Preview', 'پیش‌خوانی', 'مخکې لوستل');
  for (final o in lessons) {
    final l = o.lesson;
    candidates.add((
      rank: 4,
      deadline: dateKey(o.start) == dateKey(day) ? l.start : 1440,
      title: '$prep · ${l.title}${l.group.isEmpty ? "" : " · ${l.group}"}',
      category: l.title,
      why: '${t.day(l.day)} · ${t.time(l.start)}',
    ));
  }
  if (candidates.isEmpty) {
    candidates.add((
      rank: 6,
      deadline: 1440,
      title: role.managesGroup
          ? t.say(
              'Review the class plan',
              'بررسی برنامهٔ صنف',
              'د ټولګي پلان کتل',
            )
          : t.say(
              'Review your last lesson',
              'مرور آخرین درس',
              'د وروستي درس بیاکتنه',
            ),
      category: '',
      why: t.say(
        'No upcoming deadlines',
        'موعدی نزدیک نیست',
        'نږدې وروستۍ نېټه نشته',
      ),
    ));
  }
  final order = candidates.indexed.toList()
    ..sort((a, b) {
      final cmp = a.$2.rank.compareTo(b.$2.rank);
      if (cmp != 0) return cmp;
      final diff = a.$2.deadline.compareTo(b.$2.deadline);
      return diff != 0 ? diff : a.$1.compareTo(b.$1);
    });
  final titles = {
    for (final x in plan.tasks.where((x) => x.dueToday(day))) x.title,
  };
  for (final (_, item) in order) {
    if (slots.length == 3) break;
    final title = String.fromCharCodes(
      '[$prefix] ${item.title}'.runes.take(120),
    );
    if (!titles.add(title)) continue;
    var free = cursor;
    for (final (lo, hi) in occupied) {
      if (free + 25 <= lo) break;
      if (free < hi) free = hi;
    }
    if (free + 25 > 21 * 60 || free + 25 > item.deadline) continue;
    slots.add(
      FocusSlot(
        DayTask(
          title: title,
          subject: String.fromCharCodes(item.category.runes.take(80)),
          date: onDate(day),
          minute: free,
          priority: item.rank < 3,
        ),
        item.why,
      ),
    );
    cursor = free + 30;
  }
  return slots;
}
