part of 'planner.dart';

enum RegisterPage { exams, scores, attendance }

enum Presence { present, absent, late, excused }

extension RegisterRole on Role {
  bool get managesGroup => teaches || this == Role.principal;
}

String recordKey(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک');

// Persist integer hundredths. Blank, 0, and an invalid score have distinct UI states.
const maxUnits = 1000000;
int? scoreUnits(String value) {
  var s = value.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var n = 0; n < 10; n++) {
    s = s.replaceAll('۰۱۲۳۴۵۶۷۸۹'[n], '$n').replaceAll('٠١٢٣٤٥٦٧٨٩'[n], '$n');
  }
  if (!RegExp(r'^\d{1,5}(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final units =
      int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
  return units > maxUnits ? null : units;
}

String points(int units) {
  final number = units ~/ 100;
  final rest = units % 100;
  if (rest == 0) return '$number';
  return '$number.${rest.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '')}';
}

class ExamTime {
  const ExamTime(this.id, this.groupId, this.label, this.date, this.minute);
  final int id, groupId;
  final String label;
  final DateTime date;
  final int? minute;
  DateTime get starts => onDate(date, minute ?? 1439);
  bool upcoming(DateTime now) => !starts.isBefore(onDate(now, minuteOf(now)));
}

class StudyGroup {
  const StudyGroup(this.id, this.title);
  final int id;
  final String title;
}

class Learner {
  const Learner(this.id, this.label, this.active);
  final int id;
  final String label;
  final bool active;
}

class ClassRecord {
  const ClassRecord({
    this.id,
    required this.groupId,
    required this.exam,
    required this.subject,
    required this.date,
    this.minute,
    this.title = '',
    this.maximum = 0,
    required this.values,
  });
  final int? id, minute;
  final int groupId, maximum;
  final bool exam;
  final String subject, title;
  final DateTime date;
  // An immutable class list per event. null means no mark was entered.
  final Map<int, int?> values;
  int get recorded => values.values.whereType<int>().length;
  DateTime get starts => onDate(date, minute ?? 1439);
  bool validAt(DateTime now) =>
      subject.trim().isNotEmpty &&
      subject.length <= 320 &&
      title.length <= 400 &&
      date.year >= 1900 &&
      date.year <= 2200 &&
      values.isNotEmpty &&
      (minute == null || minute! >= 0 && minute! < 1440) &&
      (exam
          ? title.trim().isNotEmpty && maximum > 0 && maximum <= maxUnits
          : title.isEmpty &&
                maximum == 0 &&
                recorded > 0 &&
                dateKey(date) <= dateKey(now)) &&
      values.values.every(
        (n) =>
            n == null ||
            n >= 0 && (exam ? n <= maximum : n < Presence.values.length),
      );
}

class RegisterData {
  const RegisterData({
    this.groups = const [],
    this.group,
    this.people = const [],
    this.entries = const [],
  });
  final List<StudyGroup> groups;
  final StudyGroup? group;
  final List<Learner> people;
  final List<ClassRecord> entries;
  List<Learner> get active => people.where((e) => e.active).toList();
  List<String> get subjects {
    final labels = <String, String>{
      for (final r in entries) recordKey(r.subject): r.subject,
    };
    return labels.values.toList()..sort();
  }

  List<ClassRecord> filter(String? subject, {int? member}) => [
    for (final r in entries)
      if ((subject == null || recordKey(subject) == recordKey(r.subject)) &&
          (member == null || r.values.containsKey(member)))
        r,
  ];
}

// Aggregate only recorded results. No institutional pass/fail rule is assumed.
class LearningTotals {
  int earned = 0, possible = 0, graded = 0, pending = 0, unmarked = 0;
  final counts = {for (final p in Presence.values) p: 0};
  LearningTotals(Iterable<ClassRecord> rows, {int? member}) {
    for (final r in rows) {
      if (member != null && !r.values.containsKey(member)) continue;
      final values = member == null ? r.values.values : [r.values[member]];
      for (final n in values) {
        if (r.exam) {
          if (n == null) {
            pending++;
          } else {
            earned += n;
            possible += r.maximum;
            graded++;
          }
        } else if (n == null) {
          unmarked++;
        } else {
          final p = Presence.values[n];
          counts[p] = counts[p]! + 1;
        }
      }
    }
  }
  int get attended => counts[Presence.present]! + counts[Presence.late]!;
  int get sessions => attended + counts[Presence.absent]!;
  double? get score => possible == 0 ? null : earned / possible;
  double? get attendance => sessions == 0 ? null : attended / sessions;
}

enum RecordProblem { duplicate, invalid, stale, noPeople }
