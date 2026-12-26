import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import 'labels.dart';

class TaskList extends StatelessWidget {
  const TaskList({
    super.key,
    required this.plan,
    required this.now,
    required this.view,
    required this.select,
    required this.edit,
    required this.toggle,
    required this.busy,
  });
  final Planner plan;
  final DateTime now;
  final TaskView? view;
  final ValueChanged<TaskView?> select;
  final ValueChanged<DayTask?> edit;
  final ValueChanged<DayTask> toggle;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final full = view != null;
    final summary = !full || view == TaskView.today;
    final today = summary
        ? plan.taskList(TaskView.today, now)
        : const <DayTask>[];
    final late = summary
        ? plan.tasks.where((item) => item.late(now)).length
        : 0;
    final complete = today.where((e) => e.done).length;
    final tasks = !full
        ? today.take(3).toList()
        : summary
        ? today
        : plan.taskList(view!, now);
    Widget row(DayTask item) => _TaskRow(
      item: item,
      now: now,
      edit: () => edit(item),
      toggle: busy ? null : () => toggle(item),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary || tasks.isEmpty)
          Surface(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!full) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.todayTasks,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('all-tasks'),
                        onPressed: () => select(TaskView.open),
                        child: Text(t.seeAll),
                      ),
                    ],
                  ),
                ],
                if (!full || view == TaskView.today) ...[
                  if (today.isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.fraction(complete, today.length),
                            style: TextStyle(
                              color: c.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          t.number(
                            '${(complete * 100 / today.length).round()}%',
                          ),
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: c.secondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    LinearProgressIndicator(
                      value: complete / today.length,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                      color: c.secondary,
                      backgroundColor: c.secondary.withValues(alpha: .12),
                    ),
                    if (complete == today.length)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          t.allDone,
                          style: TextStyle(color: c.secondary),
                        ),
                      ),
                  ],
                  if (late > 0)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const Key('late-link'),
                        onPressed: () => select(TaskView.overdue),
                        style: TextButton.styleFrom(foregroundColor: c.error),
                        icon: const Icon(
                          Icons.history_toggle_off_rounded,
                          size: 19,
                        ),
                        label: Text(t.lateCount(late)),
                      ),
                    ),
                ],
                if (tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 19),
                    child: Column(
                      children: [
                        Icon(
                          Icons.task_alt_rounded,
                          size: 33,
                          color: c.secondary,
                        ),
                        const SizedBox(height: 7),
                        Caption(
                          !full || view == TaskView.today ? t.noToday : t.none,
                          center: true,
                        ),
                      ],
                    ),
                  )
                else if (!full) ...[
                  const SizedBox(height: 8),
                  for (final (i, item) in tasks.indexed) ...[
                    if (i > 0) Divider(height: 6, color: c.outlineVariant),
                    row(item),
                  ],
                  if (!full && today.length > tasks.length)
                    TextButton(
                      onPressed: () => select(TaskView.today),
                      child: Text('${t.seeAll} (${t.number(today.length)})'),
                    ),
                  const SizedBox(height: 8),
                ],
                if (!full)
                  OutlinedButton.icon(
                    key: const Key('add-task'),
                    onPressed: () => edit(null),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      side: BorderSide(color: c.primary.withValues(alpha: .38)),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 21),
                    label: Text(
                      t.newTask,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
    if (!full) return details;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) select(null);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            key: const Key('tasks-back'),
            onPressed: () => select(null),
          ),
          title: Text(t.tasks),
        ),
        body: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 682),
              child: LayoutBuilder(
                builder: (ctx, box) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxHeight * .40,
                      ),
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Wrap(
                          spacing: 7,
                          runSpacing: 3,
                          children: [
                            for (final filter in TaskView.values)
                              ChoiceChip(
                                key: Key('filter-${filter.name}'),
                                label: Text(t.filter(filter)),
                                selected: view == filter,
                                showCheckmark: false,
                                onSelected: (_) => select(filter),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        key: ValueKey(view),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: tasks.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) return details;
                          final item = tasks[index - 1];
                          return Padding(
                            key: ValueKey(item.id),
                            padding: EdgeInsets.only(
                              top: summary || index > 1 ? 9 : 0,
                            ),
                            child: Material(
                              color: c.surface,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: c.outlineVariant),
                              ),
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 3,
                                  end: 14,
                                ),
                                child: row(item),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('add-task'),
                    onPressed: () => edit(null),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(t.newTask),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.item,
    required this.now,
    required this.edit,
    required this.toggle,
  });
  final DayTask item;
  final DateTime now;
  final VoidCallback edit;
  final VoidCallback? toggle;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = context.t;
    final details = [
      if (item.subject.isNotEmpty) item.subject,
      if (!item.dueToday(now)) t.shortDate(item.date, now),
      if (item.minute != null) t.time(item.minute!),
      if (item.late(now)) t.filter(TaskView.overdue),
    ];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('task-${item.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: edit,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Checkbox(
                key: Key('done-${item.id}'),
                semanticLabel:
                    '${item.done ? t.reopenTask : t.finishTask} · ${item.title}',
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                activeColor: c.secondary,
                checkColor: c.onSecondary,
                value: item.done,
                onChanged: toggle == null ? null : (_) => toggle!(),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: item.done ? c.onSurfaceVariant : c.onSurface,
                        decoration: item.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details.join(' · '),
                        style: TextStyle(
                          fontSize: 13,
                          color: item.late(now) ? c.error : c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (item.priority)
                Icon(
                  Icons.star_rounded,
                  color: const Color(0xffdd9200),
                  semanticLabel: t.priority,
                  size: 20,
                ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
