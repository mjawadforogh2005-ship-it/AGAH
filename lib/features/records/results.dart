part of 'records.dart';

class _Results extends StatelessWidget {
  const _Results({
    required this.data,
    required this.page,
    required this.subject,
    required this.member,
    required this.group,
    required this.edit,
    required this.focus,
  });
  final RegisterData data;
  final RegisterPage page;
  final String? subject;
  final int? member;
  final bool group;
  final ValueChanged<ClassRecord> edit;
  final ValueChanged<int> focus;

  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final exams = page == RegisterPage.exams;
    final attendance = page == RegisterPage.attendance;
    final rows = data.filter(subject, member: member);
    final list = rows.where((r) => r.exam != attendance).toList();
    final totals = LearningTotals(rows, member: member);
    final now = DateTime.now();
    final today = onDate(now, minuteOf(now));
    final future = list.where((r) => !r.starts.isBefore(today)).toList()
      ..sort((a, b) => a.starts.compareTo(b.starts));
    final past = list.where((r) => r.starts.isBefore(today)).toList();
    final individual = group ? member : data.people.first.id;
    final value = attendance ? totals.attendance : totals.score;
    Widget tile(ClassRecord row) {
      final date = [
        t.calendarDay(row.date),
        if (row.minute != null) t.time(row.minute!),
      ].join(' · ');
      final mark = individual == null ? null : row.values[individual];
      final mini = LearningTotals([row], member: individual);
      String result;
      if (row.exam) {
        if (individual == null) {
          result = [
            t.recorded(row.recorded, row.values.length),
            if (mini.score != null) t.percent(mini.score),
          ].join(' · ');
        } else {
          result = mark == null
              ? t.pending
              : t.number('${points(mark)} / ${points(row.maximum)}');
        }
      } else {
        result = individual == null
            ? [
                t.recorded(row.recorded, row.values.length),
                t.percent(mini.attendance),
              ].join(' · ')
            : mark == null
            ? t.blank
            : t.presence(Presence.values[mark]);
      }
      final accent = row.exam ? c.primary : c.secondary;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Surface(
          padding: EdgeInsets.zero,
          child: InkWell(
            key: Key('record-${row.id}'),
            onTap: () => edit(row),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: accent.withValues(alpha: .10),
                    child: Icon(
                      row.exam
                          ? Icons.assignment_outlined
                          : Icons.how_to_reg_rounded,
                      color: accent,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [row.subject, if (row.exam) row.title].join(' · '),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        Caption(date),
                        const SizedBox(height: 4),
                        Text(
                          result,
                          textDirection:
                              individual != null && mark != null && row.exam
                              ? TextDirection.ltr
                              : null,
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!row.exam && individual == null)
                          Text(
                            [
                              for (final p in Presence.values)
                                if (mini.counts[p]! > 0)
                                  '${t.presence(p)} ${t.number(mini.counts[p]!)}',
                            ].join(' · '),
                            style: TextStyle(
                              color: c.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.edit_outlined,
                    color: c.onSurfaceVariant,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!exams && list.isNotEmpty) ...[
          Surface(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        attendance ? t.rate : t.average,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      t.percent(value),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: attendance ? c.secondary : c.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (value != null)
                  LinearProgressIndicator(
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(6),
                    value: value,
                    color: attendance ? c.secondary : c.primary,
                  ),
                const SizedBox(height: 9),
                if (attendance)
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      for (final p in Presence.values)
                        Text('${t.presence(p)} ${t.number(totals.counts[p]!)}'),
                      if (totals.unmarked > 0)
                        Text('${t.blank} ${t.number(totals.unmarked)}'),
                    ],
                  )
                else
                  Wrap(
                    spacing: 14,
                    runSpacing: 3,
                    children: [
                      if (totals.possible > 0)
                        Text(
                          t.number(
                            '${points(totals.earned)} / ${points(totals.possible)}',
                          ),
                          textDirection: TextDirection.ltr,
                        ),
                      Text('${t.pending} · ${t.number(totals.pending)}'),
                    ],
                  ),
                const SizedBox(height: 10),
                Text(
                  attendance ? t.attendanceFormula : t.gradeFormula,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: c.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (group && member == null) ...[
            const SizedBox(height: 12),
            Surface(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: const Key('individual-report'),
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  t.perMember,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  for (final person in data.people)
                    Builder(
                      builder: (ctx) {
                        final total = LearningTotals(list, member: person.id);
                        return ListTile(
                          key: Key('report-${person.id}'),
                          title: Text(person.label),
                          onTap: () => focus(person.id),
                          trailing: Text(
                            t.percent(
                              attendance ? total.attendance : total.score,
                            ),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: c.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
          heading(t.summary),
        ],
        if (list.isEmpty)
          Surface(
            child: Column(
              children: [
                const SizedBox(height: 12),
                Icon(pageIcons[page.index], size: 42, color: c.primary),
                const SizedBox(height: 12),
                Caption(attendance ? t.noRoll : t.noExams, center: true),
                const SizedBox(height: 12),
              ],
            ),
          )
        else if (exams) ...[
          if (future.isNotEmpty) heading(t.coming),
          for (final r in future) tile(r),
          if (past.isNotEmpty) heading(t.previousExams),
          for (final r in past) tile(r),
        ] else
          for (final r in list) tile(r),
      ],
    );
  }
}
