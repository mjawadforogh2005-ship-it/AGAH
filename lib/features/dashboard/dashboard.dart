import '../../app/time_entry.dart';
import '../../app/about.dart';
import '../../app/access.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/privacy.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import '../timetable/editor.dart';
import '../../app/appearance.dart';
import '../assistant/intent.dart';
import 'navigation.dart';
import '../daily/reminders.dart';
import '../daily/task_list.dart';
import '../daily/editor.dart';
import 'overview.dart';
import 'week_chart.dart';
import '../assistant/screen.dart';
import '../backup/labels.dart';
import '../records/records.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.plan,
    required this.store,
    required this.reload,
    required this.edit,
    required this.lock,
    required this.changePin,
    required this.openLibrary,
    required this.backup,
    required this.openRegister,
  });
  final Planner plan;
  final PlannerStore store;
  final Future<void> Function() reload;
  final VoidCallback edit, openLibrary, backup, lock, changePin;
  final OpenRegister openRegister;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  late final Timer ticker;
  DateTime now = DateTime.now();
  late int selected = now.weekday;
  bool deleting = false;
  bool changingTask = false;
  TaskView? view;
  bool weekOnly = false;
  final homeScroll = ScrollController(keepScrollOffset: false);

  void tutor([Topic? topic]) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TutorScreen(
          plan: widget.plan,
          store: widget.store,
          reload: widget.reload,
          initial: topic,
        ),
      ),
    );
  }

  void navigate(int index) {
    switch (index) {
      case 0:
        if (!weekOnly && homeScroll.hasClients) {
          if (MediaQuery.disableAnimationsOf(context)) {
            homeScroll.jumpTo(0);
          } else {
            homeScroll.animateTo(
              0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            );
          }
        }
        setState(() {
          weekOnly = false;
          selected = now.weekday;
        });
      case 1:
        setState(() => weekOnly = true);
      case 2:
        setState(() => view = TaskView.open);
      case 3:
        widget.openLibrary();
      case 4:
        tutor();
    }
  }

  Future<void> taskEditor(DayTask? task) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TaskEditor(plan: widget.plan, store: widget.store, original: task),
      ),
    );
    if (saved != true || !mounted) return;
    if (view != null && task == null) setState(() => view = TaskView.open);
    await widget.reload();
    if (mounted) refreshTime();
  }

  Future<void> toggleTask(DayTask task) async {
    if (changingTask) return;
    setState(() => changingTask = true);
    try {
      await widget.store.setDone(task.id!, !task.done);
      if (mounted) await widget.reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.fail)));
      }
    } finally {
      if (mounted) setState(() => changingTask = false);
    }
  }

  Future<void> reminders() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReminderSettings(plan: widget.plan, store: widget.store),
      ),
    );
    if (saved == true && mounted) await widget.reload();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = Timer.periodic(const Duration(seconds: 15), (_) => refreshTime());
  }

  void refreshTime() {
    final fresh = DateTime.now();
    if (now.minute == fresh.minute &&
        now.hour == fresh.hour &&
        now.day == fresh.day &&
        now.month == fresh.month &&
        now.year == fresh.year) {
      return;
    }
    setState(() {
      if (now.weekday != fresh.weekday && selected == now.weekday) {
        selected = fresh.weekday;
      }
      now = fresh;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshTime();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.cancel();
    homeScroll.dispose();
    super.dispose();
  }

  Future<void> open([Lesson? lesson]) async {
    final day = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => Editor(
          plan: widget.plan,
          store: widget.store,
          day: lesson?.day ?? selected,
          original: lesson,
        ),
      ),
    );
    if (day == null || !mounted) return;
    setState(() => selected = day);
    await widget.reload();
  }

  Future<void> reset() async {
    if (!await confirmDelete(context, profile: true) || !mounted) return;
    setState(() => deleting = true);
    try {
      await widget.store.clear();
      if (mounted) await widget.reload();
    } catch (_) {
      if (!mounted) return;
      setState(() => deleting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.fail)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final plan = widget.plan;
    final items = plan.onDay(selected);
    final counts = List<int>.filled(8, 0);
    for (final item in plan.lessons) {
      counts[item.day]++;
    }
    final isToday = selected == now.weekday;
    final minute = now.hour * 60 + now.minute;
    final firstFuture = items.indexWhere((s) => s.start > minute);
    final tasks = TaskList(
      plan: plan,
      now: now,
      view: view,
      select: (v) => setState(() => view = v),
      edit: taskEditor,
      toggle: toggleTask,
      busy: changingTask,
    );
    if (view != null) return tasks;
    final weekly = Surface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.weekly,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!isToday)
                TextButton(
                  key: const Key('today'),
                  onPressed: () => setState(() => selected = now.weekday),
                  child: Text(t.today),
                ),
            ],
          ),
          Caption('${t.week} · ${t.duration(plan.totalMinutes)}'),
          const SizedBox(height: 14),
          if (weekOnly)
            WeekChart(
              plan: plan,
              selected: selected,
              choose: (d) => setState(() => selected = d),
            )
          else
            _Days(
              counts: counts,
              current: now.weekday,
              highlight: selected,
              choose: (d) => setState(() => selected = d),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  [if (isToday) t.today, t.day(selected)].join(' · '),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(child: Caption(t.count(items.length))),
            ],
          ),
          const SizedBox(height: 10),
          Reveal(
            key: ValueKey(selected),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 4, 22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_available_rounded,
                          size: 36,
                          color: c.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          t.nothing,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Caption(t.weeklyHint, center: true),
                      ],
                    ),
                  ),
                for (final (index, item) in items.indexed)
                  _SessionTile(
                    item: item,
                    status: !isToday
                        ? null
                        : item.ongoing(now)
                        ? t.now
                        : item.end <= minute
                        ? t.done
                        : index == firstFuture
                        ? t.next
                        : null,
                    active: isToday && item.ongoing(now),
                    onTap: () => open(item),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('add-lesson'),
            onPressed: () => open(),
            icon: const Icon(Icons.add_rounded),
            label: Text(t.add),
          ),
        ],
      ),
    );
    final roleTool = RoleTool(profile: plan.profile!, ask: tutor);
    final footer = Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: c.secondary,
              size: 18,
            ),
            Caption(t.local, center: true),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              onPressed: widget.backup,
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(t.backups),
            ),
            TextButton(onPressed: widget.edit, child: Text(t.edit)),
            const TimeAndLockButton(),
            TextButton.icon(
              key: const Key('lock-now'),
              onPressed: widget.lock,
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: Text(t.lockNow),
            ),
            TextButton.icon(
              key: const Key('change-pin'),
              onPressed: widget.changePin,
              icon: const Icon(Icons.key_rounded, size: 18),
              label: Text(t.changePin),
            ),
            const PrivacyLink(),
            const AboutAgah(),
            TextButton(
              key: const Key('reset'),
              onPressed: reset,
              style: TextButton.styleFrom(foregroundColor: c.error),
              child: Text(t.reset),
            ),
          ],
        ),
      ],
    );
    return AbsorbPointer(
      absorbing: deleting,
      child: DashboardFrame(
        schedule: weekOnly,
        alerts: plan.alerts.lead >= 0 || plan.alerts.tasks,
        edit: widget.edit,
        reminders: reminders,
        backup: widget.backup,
        navigate: navigate,
        body: Reveal(
          key: ValueKey(weekOnly),
          child: Panel(
            controller: weekOnly ? null : homeScroll,
            width: weekOnly ? 760 : 1120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (weekOnly) ...[
                  Row(
                    children: [
                      BackButton(onPressed: () => navigate(0)),
                      Expanded(
                        child: Text(
                          t.agenda(plan.profile!.role),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  weekly,
                ] else ...[
                  TodayOverview(
                    plan: plan,
                    now: now,
                    openLesson: (lesson) {
                      if (lesson == null) {
                        setState(() => selected = now.weekday);
                      }
                      open(lesson);
                    },
                  ),
                  const SizedBox(height: 16),
                  RecordsBar(plan: plan, now: now, open: widget.openRegister),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (ctx, b) =>
                        b.maxWidth >= 805 &&
                            MediaQuery.textScalerOf(ctx).scale(14) <= 19
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 56, child: weekly),
                              const SizedBox(width: 18),
                              Expanded(
                                flex: 44,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    tasks,
                                    const SizedBox(height: 16),
                                    roleTool,
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              roleTool,
                              const SizedBox(height: 16),
                              tasks,
                              const SizedBox(height: 16),
                              weekly,
                            ],
                          ),
                  ),
                  const SizedBox(height: 25),
                  footer,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Days extends StatelessWidget {
  const _Days({
    required this.counts,
    required this.current,
    required this.highlight,
    required this.choose,
  });
  final List<int> counts;
  final int current, highlight;
  final ValueChanged<int> choose;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth < 310 ||
            MediaQuery.textScalerOf(context).scale(14) > 17;
        final wide = (box.maxWidth - 6 * 5) / 7;
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 5,
          runSpacing: 6,
          children: [
            for (final d in schoolWeek)
              Semantics(
                button: true,
                selected: highlight == d,
                excludeSemantics: true,
                label: '${t.day(d)}, ${t.count(counts[d])}',
                child: SizedBox(
                  width: compact ? (box.maxWidth - 15) / 4 : wide,
                  child: Material(
                    color: highlight == d ? c.primary : c.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                      side: BorderSide(
                        color: d == current ? c.primary : Colors.transparent,
                      ),
                    ),
                    child: InkWell(
                      key: Key('day-$d'),
                      onTap: () => choose(d),
                      borderRadius: BorderRadius.circular(13),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 2,
                        ),
                        child: Column(
                          children: [
                            Text(
                              (compact && box.maxWidth >= 304 || wide > 75) &&
                                      MediaQuery.textScalerOf(context)
                                              .scale(14) <=
                                          16
                                  ? t.day(d)
                                  : t.shortDay(d),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: highlight == d
                                    ? c.onPrimary
                                    : c.onSurface,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              t.number(counts[d]),
                              style: TextStyle(
                                fontSize: 13,
                                color: highlight == d
                                    ? c.onPrimary
                                    : c.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.item,
    required this.status,
    required this.active,
    required this.onTap,
  });
  final Lesson item;
  final String? status;
  final bool active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        borderRadius: BorderRadius.circular(15),
        color: active
            ? c.secondary.withValues(alpha: .09)
            : c.surfaceContainerLow,
        child: InkWell(
          key: Key('lesson-${item.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 48,
                  decoration: BoxDecoration(
                    color: active
                        ? c.secondary
                        : [
                            c.primary,
                            c.secondary,
                            const Color(0xff9860cc),
                            const Color(0xffde9538),
                          ][item.title.runes.fold<int>(0, (a, b) => a + b) % 4],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      if (item.group.isNotEmpty) Caption(item.group),
                      Wrap(
                        spacing: 10,
                        children: [
                          Text(
                            t.span(item.start, item.end),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                          if (status != null)
                            Text(
                              status!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: active ? c.secondary : c.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.edit_outlined,
                  color: c.onSurfaceVariant,
                  size: 19,
                  semanticLabel: t.editLesson,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
