import 'dart:convert';

import '../../core/models/planner.dart';

// RFC 5545 floating times keep the same school hours in the device calendar.
String _stamp(DateTime d) =>
    '${dateKey(d)}T${clock(minuteOf(d)).replaceAll(':', '')}${d.second.toString().padLeft(2, '0')}';
String _value(String text) => text
    .replaceAll('\\', '\\\\')
    .replaceAll(RegExp(r'\r\n|\r|\n'), r'\n')
    .replaceAll(',', r'\,')
    .replaceAll(';', r'\;');
String _fold(String line) {
  int bytes = 0;
  final out = StringBuffer();
  for (final code in line.runes) {
    final symbol = String.fromCharCode(code);
    final length = utf8.encode(symbol).length;
    if (bytes + length > 75) {
      out.write('\r\n ');
      bytes = 1;
    }
    bytes += length;
    out.write(symbol);
  }
  return out.toString();
}

String? calendarFile(Planner plan, DateTime now) {
  final rows = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//AGAH//Offline Planner//EN',
    'CALSCALE:GREGORIAN',
  ];
  final stamp = _stamp(now.toUtc());
  int count = 0;
  void event(
    String id,
    String name,
    DateTime start,
    DateTime end,
    int lead, {
    bool weekly = false,
    bool allDay = false,
  }) {
    count++;
    rows.addAll([
      'BEGIN:VEVENT',
      'UID:$id@planner.agah.local',
      'DTSTAMP:${stamp}Z',
      if (allDay)
        'DTSTART;VALUE=DATE:${dateKey(start)}'
      else
        'DTSTART:${_stamp(start)}',
      if (allDay)
        'DTEND;VALUE=DATE:${dateKey(end)}'
      else
        'DTEND:${_stamp(end)}',
      if (weekly) 'RRULE:FREQ=WEEKLY',
      'SUMMARY:${_value(name)}',
      if (lead >= 0) ...[
        'BEGIN:VALARM',
        'TRIGGER:${lead == 0 ? "PT0M" : "-PT${lead}M"}',
        'ACTION:DISPLAY',
        'DESCRIPTION:${_value(name)}',
        'END:VALARM',
      ],
      'END:VEVENT',
    ]);
  }

  for (final l in plan.lessons) {
    final n = nextOccurrence(l, now, includeCurrent: true);
    event(
      'session-${l.id}',
      [l.title, if (l.group.isNotEmpty) l.group].join(' · '),
      n.start,
      n.end,
      plan.alerts.lead,
      weekly: true,
    );
  }
  for (final exam in plan.exams) {
    if (!exam.upcoming(now)) continue;
    final allDay = exam.minute == null;
    final start = onDate(exam.date, exam.minute ?? 0);
    event(
      'exam-${exam.id}',
      exam.label,
      start,
      allDay ? onDate(start, 0, 1) : start.add(const Duration(hours: 1)),
      allDay ? -1 : plan.alerts.lead,
      allDay: allDay,
    );
  }
  for (final t in plan.tasks) {
    if (t.done || t.late(now)) continue;
    final allDay = t.minute == null;
    final start = onDate(t.date, t.minute ?? 0);
    event(
      'task-${t.id}',
      [t.title, if (t.subject.isNotEmpty) t.subject].join(' · '),
      start,
      allDay ? onDate(t.date, 0, 1) : start.add(const Duration(minutes: 15)),
      !allDay && plan.alerts.tasks ? 0 : -1,
      allDay: allDay,
    );
  }
  if (count == 0) return null;
  rows.add('END:VCALENDAR');
  return '${rows.map(_fold).join("\r\n")}\r\n';
}
