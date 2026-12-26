part of 'records.dart';

class _ExportAttendance extends StatefulWidget {
  const _ExportAttendance(this.data, this.member, this.subject);
  final RegisterData data;
  final int? member;
  final String? subject;
  @override
  State<_ExportAttendance> createState() => _ExportAttendanceState();
}

class _ExportAttendanceState extends State<_ExportAttendance> {
  late final history =
      widget.data
          .filter(widget.subject, member: widget.member)
          .where((r) => !r.exam)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
  late DateTime from = history.first.date, to = history.last.date;
  bool busy = false, failed = false;

  Future<void> pick(bool start) async {
    final date = await choosePlannerDate(
      context: context,
      initialDate: start ? from : to,
      firstDate: start ? history.first.date : from,
      lastDate: start ? to : history.last.date,
    );
    if (date != null && mounted) {
      setState(() {
        if (start) {
          from = date;
        } else {
          to = date;
        }
      });
    }
  }

  Future<void> save(List<ClassRecord> rows) async {
    final t = context.t;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final bytes = attendanceCsv(t, widget.data, rows, member: widget.member);
      final filename =
          'Agah-Attendance-${widget.data.group!.id}-${dateKey(from)}-${dateKey(to)}.csv';
      final saved = await const BackupFiles().save(filename, bytes);
      if (saved && mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final rows = attendanceRows(
      widget.data,
      from,
      to,
      member: widget.member,
      subject: widget.subject,
    );
    final count = rows.fold<int>(
      0,
      (n, r) => n + (widget.member == null ? r.values.length : 1),
    );
    final who = widget.member == null
        ? t.everyone
        : widget.data.people.firstWhere((p) => p.id == widget.member).label;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      scrollable: true,
      title: Text(t.say('Attendance CSV', 'خروجی حاضری CSV', 'د حاضرۍ CSV')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [
              widget.data.group!.title,
              who,
              widget.subject ?? t.allCourses,
            ].join(' · '),
          ),
          const SizedBox(height: 12),
          for (final start in [true, false])
            OutlinedButton.icon(
              onPressed: busy ? null : () => pick(start),
              icon: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(
                '${start ? t.from : t.to} · ${t.calendarDay(start ? from : to)}',
              ),
            ),
          const SizedBox(height: 10),
          Text(
            t.say(
              '$count rows',
              '${t.number(count)} ردیف',
              '${t.number(count)} کرښې',
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            t.say(
              'This file contains names or codes and is not encrypted. Save it privately. Keep a separate .agah backup.',
              'این فایل شامل نام یا کد افراد است و رمزگذاری نمی‌شود. آن را در جای امن نگه دار و پشتیبان جداگانهٔ .agah بساز.',
              'دا فایل نومونه یا کوډونه لري او رمز شوی نه دی. خوندي یې وساتئ او جلا .agah شاتړ جوړ کړئ.',
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (failed)
            Text(
              t.fail,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const Key('save-csv'),
          onPressed: busy || count == 0 ? null : () => save(rows),
          child: Text(t.save),
        ),
      ],
    );
  }
}
