import 'dart:convert';
import 'dart:typed_data';

import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import '../daily/labels.dart';
import 'labels.dart';

// Escape quoted fields and prevent spreadsheet formulas in user-entered text.
final _formula = RegExp(
  r'^[\s\u0000-\u001f\ufeff\u200b-\u200f\u202a-\u202e\u2066-\u2069]*[=+@\-＝＋＠－]',
);
String _field(Object value) {
  var s = value.toString();
  if (_formula.hasMatch(s) ||
      s.startsWith('\t') ||
      s.startsWith('\r') ||
      s.startsWith('\n')) {
    s = "'$s";
  }
  return '"${s.replaceAll('"', '""')}"';
}

List<ClassRecord> attendanceRows(
  RegisterData data,
  DateTime from,
  DateTime to, {
  int? member,
  String? subject,
}) =>
    data
        .filter(subject, member: member)
        .where(
          (r) =>
              !r.exam &&
              dateKey(r.date) >= dateKey(from) &&
              dateKey(r.date) <= dateKey(to),
        )
        .toList()
      ..sort((a, b) => a.starts.compareTo(b.starts));

Uint8List attendanceCsv(
  Strings t,
  RegisterData data,
  List<ClassRecord> rows, {
  int? member,
}) {
  final names = {for (final p in data.people) p.id: p.label};
  final body = StringBuffer(
    '\ufeffrecord_id,group_id,group,date_iso,calendar,display_date,time_local,subject,learner_id,learner,status,status_label\r\n',
  );
  final group = data.group!;
  final statuses = {
    for (final p in Presence.values) p.index: (p.name, t.presence(p)),
  };
  for (final r in rows) {
    if (r.exam || r.groupId != group.id || r.id == null) {
      throw ArgumentError('Incorrect attendance data');
    }
    final prefix = [
      r.id!,
      group.id,
      group.title,
      r.date.toIso8601String().split('T').first,
      t.calendar.name,
      t.calendarDay(r.date),
      r.minute == null ? '' : clock(r.minute!),
      r.subject,
    ].map(_field).join(',');
    for (final entry in r.values.entries) {
      if (member != null && member != entry.key) continue;
      final (code, label) = entry.value == null
          ? ('unmarked', t.blank)
          : statuses[entry.value]!;
      final fields = [
        entry.key,
        names[entry.key]!,
        code,
        label,
      ].map(_field).join(',');
      body.write('$prefix,$fields\r\n');
    }
  }
  return utf8.encode(body.toString());
}
