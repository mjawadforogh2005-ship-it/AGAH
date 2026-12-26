import 'package:material_ui/material_ui.dart';

import '../core/localization/strings.dart';
import '../core/models/calendar.dart';
import '../core/models/planner.dart';
import '../features/daily/labels.dart';

Future<void> chooseCalendar(BuildContext context, DateTime now) async {
  final t = context.t;
  final scope = CalendarScope.of(context);
  final chosen = await showDialog<DaySystem>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(t.say('Choose a calendar', 'انتخاب تقویم', 'جنتري وټاکئ')),
      contentPadding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final system in DaySystem.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: system == t.calendar
                    ? Theme.of(c).colorScheme.primaryContainer
                    : Theme.of(c).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  key: Key('calendar-${system.name}'),
                  title: Text(
                    t.systemName(system),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(t.calendarDay(now, system)),
                  trailing: Icon(
                    system == t.calendar
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: Theme.of(c).colorScheme.primary,
                  ),
                  onTap: () => Navigator.pop(c, system),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(t.lunarNote, style: Theme.of(c).textTheme.bodySmall),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(t.cancel)),
      ],
    ),
  );
  if (context.mounted && chosen != null) await scope?.change(chosen);
}

Future<DateTime?> choosePlannerDate({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
}) {
  final t = context.t;
  final system = t.calendar;
  if (system == DaySystem.gregorian) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
  }
  final first = system.parts(firstDate),
      last = system.parts(lastDate),
      initial = system.parts(initialDate);
  final names = t.monthsOf(system);
  int year = initial.year, month = initial.month;
  DateTime selected = DateTime(
    initialDate.year,
    initialDate.month,
    initialDate.day,
  );
  final current = DateTime.now();
  int minMonth(int y) => y == first.year ? first.month : 1;
  int maxMonth(int y) => y == last.year ? last.month : 12;
  bool permitted(DateTime d) =>
      dateKey(d) >= dateKey(firstDate) && dateKey(d) <= dateKey(lastDate);

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (c, update) {
        final colors = Theme.of(c).colorScheme;
        final start = system.date(year, month, 1);
        final offset = schoolWeek.indexOf(start.weekday);
        final days = system.length(year, month);
        void move(int n) => update(() {
          month += n;
          if (month > 12) {
            year++;
            month = 1;
          }
          if (month < 1) {
            year--;
            month = 12;
          }
        });
        Widget picker(
          int chosen,
          int lo,
          int hi,
          ValueChanged<int> pick,
          String Function(int) label,
          String key,
        ) => DropdownButton<int>(
          key: Key(key),
          value: chosen,
          isExpanded: true,
          menuMaxHeight: 335,
          items: [
            for (int i = lo; i <= hi; i++)
              DropdownMenuItem(
                value: i,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(label(i))),
              ),
          ],
          onChanged: (v) {
            if (v != null) update(() => pick(v));
          },
        );
        Widget cell(int day) {
          if (day < 1 || day > days) return const SizedBox.shrink();
          final d = system.date(year, month, day);
          final active = dateKey(d) == dateKey(selected);
          final enabled = permitted(d);
          return Semantics(
            selected: active,
            label: t.calendarDay(d),
            button: true,
            enabled: enabled,
            child: InkWell(
              key: Key('day-$year-$month-$day'),
              borderRadius: BorderRadius.circular(12),
              onTap: enabled ? () => update(() => selected = d) : null,
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? colors.primary : null,
                  borderRadius: BorderRadius.circular(12),
                  border: dateKey(d) == dateKey(current)
                      ? Border.all(color: colors.primary)
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    t.number(day),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: !enabled
                          ? colors.outlineVariant
                          : active
                          ? colors.onPrimary
                          : colors.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 20,
          ),
          titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                helpText ?? t.systemName(system),
                style: Theme.of(c).textTheme.labelLarge,
              ),
              Text(t.calendarDay(selected)),
              Text(
                t.calendarDay(selected, DaySystem.gregorian),
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
          contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
          content: SizedBox(
            width: 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(c).previousMonthTooltip,
                      onPressed: year == first.year && month == first.month
                          ? null
                          : () => move(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      flex: 6,
                      child: picker(
                        month,
                        minMonth(year),
                        maxMonth(year),
                        (i) => month = i,
                        (i) => names[i - 1],
                        'month',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 5,
                      child: picker(
                        year,
                        first.year,
                        last.year,
                        (y) {
                          year = y;
                          month = month.clamp(minMonth(y), maxMonth(y));
                        },
                        t.number,
                        'year',
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(c).nextMonthTooltip,
                      onPressed: year == last.year && month == last.month
                          ? null
                          : () => move(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final weekday in schoolWeek)
                      Expanded(
                        child: Tooltip(
                          message: t.day(weekday),
                          child: Center(
                            child: Text(
                              t.day(weekday).characters.first,
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (int i = 0; i < offset + days; i += 7)
                  Row(
                    children: [
                      for (int j = 1; j <= 7; j++)
                        Expanded(child: cell(i + j - offset)),
                    ],
                  ),
                if (system == DaySystem.lunar)
                  Text(t.lunarNote, style: Theme.of(c).textTheme.bodySmall),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(t.cancel),
            ),
            FilledButton(
              key: const Key('date-ok'),
              onPressed: () => Navigator.pop(c, selected),
              child: Text(t.say('Choose', 'انتخاب', 'ټاکل')),
            ),
          ],
        );
      },
    ),
  );
}
