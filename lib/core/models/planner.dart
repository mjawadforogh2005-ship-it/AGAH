part 'daily.dart';
part 'records.dart';

enum Language { fa, ps, en }

enum Role { pupil, teacher, principal, student, lecturer, custom }

extension RoleFeatures on Role {
  bool get flexible => this == Role.principal || this == Role.custom;
  bool get teaches => this == Role.teacher || this == Role.lecturer;
}

const schoolWeek = [6, 7, 1, 2, 3, 4, 5];

class Profile {
  const Profile({
    required this.name,
    required this.language,
    required this.role,
    this.detail = '',
    this.grades = const [],
  });
  final String name;
  final Language language;
  final Role role;
  // First subject, school or department depending on the selected role.
  final String detail;

  // Old administrators stored only their organisation. A newline cannot
  // occur in these single-line inputs. Keep both in the same backup field.
  static String workplace(String position, String organisation) {
    final title = position.trim();
    return title.isEmpty
        ? organisation.trim()
        : '$title\n·${organisation.trim()}';
  }

  int get _divider => role.flexible ? detail.indexOf('\n·') : -1;
  String get position => _divider < 0 ? '' : detail.substring(0, _divider);
  String get affiliation =>
      _divider < 0 ? detail : detail.substring(_divider + 2);

  final List<int> grades;
  bool get valid =>
      name.trim().isNotEmpty &&
      name.length <= 160 &&
      grades.every((g) => g >= 1 && g <= 12) &&
      grades.toSet().length == grades.length &&
      switch (role) {
        Role.pupil => grades.length == 1,
        Role.teacher => grades.isNotEmpty && detail.trim().isNotEmpty,
        _ => grades.isEmpty,
      };
}

class Lesson {
  const Lesson({
    this.id,
    required this.title,
    required this.day,
    required this.start,
    required this.end,
    this.group = '',
  });
  final int? id;
  final String title, group;
  // ISO weekday (1 Monday, 7 Sunday), local wall-clock minutes.
  final int day, start, end;
  int get minutes => end - start;
  bool get valid =>
      title.trim().isNotEmpty &&
      schoolWeek.contains(day) &&
      start >= 0 &&
      end <= 1440 &&
      start < end;
  bool collidesWith(Lesson other) =>
      (id == null || id != other.id) &&
      day == other.day &&
      start < other.end &&
      other.start < end;
  bool ongoing(DateTime now) =>
      day == now.weekday &&
      now.hour * 60 + now.minute >= start &&
      now.hour * 60 + now.minute < end;
}

class Planner {
  const Planner({
    this.profile,
    this.lessons = const [],
    this.tasks = const [],
    this.exams = const [],
    this.alerts = const AlertPrefs(),
  });
  final Profile? profile;
  final List<Lesson> lessons;
  final List<DayTask> tasks;
  final List<ExamTime> exams;
  final AlertPrefs alerts;
  List<Lesson> onDay(int day) =>
      lessons.where((s) => s.day == day).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  int get totalMinutes => lessons.fold(0, (sum, s) => sum + s.minutes);
  Lesson? conflict(Lesson draft) {
    for (final item in lessons) {
      if (draft.collidesWith(item)) return item;
    }
    return null;
  }
}

String clock(int n) =>
    '${(n ~/ 60).toString().padLeft(2, "0")}:${(n % 60).toString().padLeft(2, "0")}';

int? parseClock(String text, {bool allowEndOfDay = false}) {
  var normalized = text.trim();
  for (var i = 0; i < 10; i++) {
    normalized = normalized
        .replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i')
        .replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
  }
  final match = RegExp(r'^([0-9]{1,2}):?([0-9]{2})$').firstMatch(normalized);
  if (match == null) return null;
  final h = int.parse(match[1]!);
  final m = int.parse(match[2]!);
  if (allowEndOfDay && h == 24 && m == 0) return 1440;
  return h >= 24 || m >= 60 ? null : h * 60 + m;
}

class Overlap implements Exception {
  const Overlap(this.other);
  final Lesson other;
}

abstract interface class PlannerStore {
  Future<Planner> read();
  Future<void> saveProfile(Profile profile);
  Future<void> saveLesson(Lesson lesson);
  Future<void> removeLesson(int id);
  Future<void> saveTask(DayTask task);
  Future<void> setDone(int id, bool value);
  Future<void> removeTask(int id);
  Future<void> saveAlerts(AlertPrefs prefs);
  Future<bool> claimAlert(String key, DateTime at);
  Future<void> clear();
}
