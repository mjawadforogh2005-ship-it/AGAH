import 'package:material_ui/material_ui.dart';

import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';

/// Compares minutes scheduled on each day, including an optional Friday.
class WeekChart extends StatelessWidget {
  const WeekChart({
    super.key,
    required this.plan,
    required this.selected,
    required this.choose,
  });
  final Planner plan;
  final int selected;
  final ValueChanged<int> choose;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = context.t;
    final totals = List.filled(8, 0);
    for (final l in plan.lessons) {
      totals[l.day] += l.minutes;
    }
    final peak = totals.reduce((a, b) => a > b ? a : b);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final caption = plan.profile!.role.teaches
        ? t.say('Teaching time', 'زمان تدریس', 'د تدریس وخت')
        : plan.profile!.role.flexible
        ? t.say('Activity time', 'زمان فعالیت‌ها', 'د فعالیتونو وخت')
        : t.say('Class time', 'زمان درس‌ها', 'د درسونو وخت');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (peak > 0) ...[
          const SizedBox(height: 6),
          Text(
            '$caption · ${t.day(selected)} · ${t.duration(totals[selected])}',
            key: const Key('selected-duration'),
            style: TextStyle(color: c.secondary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in schoolWeek)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: d == selected,
                  label: '${t.day(d)}, ${t.duration(totals[d])}',
                  excludeSemantics: true,
                  onTap: () => choose(d),
                  child: InkWell(
                    key: Key('day-$d'),
                    onTap: () => choose(d),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          if (peak > 0) ...[
                            if (totals[d] != 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  t.number(clock(totals[d])),
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: d == selected
                                        ? c.primary
                                        : c.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 3),
                            SizedBox(
                              height: 67,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: AnimatedContainer(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                  width: 23,
                                  height: totals[d] == 0
                                      ? 3
                                      : 6 + 61 * totals[d] / peak,
                                  decoration: BoxDecoration(
                                    color: d == selected
                                        ? c.primary
                                        : totals[d] == 0
                                        ? c.outlineVariant
                                        : c.secondary.withValues(alpha: .62),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                          ],
                          AnimatedContainer(
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            width: double.infinity,
                            height: 48,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: d == selected
                                  ? c.primary
                                  : c.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                t.shortDay(d),
                                style: TextStyle(
                                  color: d == selected
                                      ? c.onPrimary
                                      : c.onSurface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
