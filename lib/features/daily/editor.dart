import '../../app/time_entry.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/calendar_picker.dart';

import '../../app/theme.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import 'labels.dart';

class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    required this.plan,
    required this.store,
    this.original,
    this.draft,
  });
  final Planner plan;
  final PlannerStore store;
  final DayTask? original, draft;
  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  DayTask? get initial => widget.original ?? widget.draft;
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: initial?.title);
  late final subject = TextEditingController(text: initial?.subject);
  late final time = ClockDraft(initial?.minute);
  late DateTime date = initial?.date ?? onDate(DateTime.now());
  late bool priority = initial?.priority ?? false;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    subject.dispose();
    time.dispose();
    super.dispose();
  }

  Future<void> choose() async {
    final picked = await choosePlannerDate(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      helpText: context.t.deadline,
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> save({bool remove = false}) async {
    if (busy) return;
    final t = context.t;
    if (remove) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(t.removeTask),
          content: Text(widget.original!.title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            TextButton(
              key: const Key('confirm-task-delete'),
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error,
              ),
              child: Text(t.delete),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    } else if (!form.currentState!.validate()) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await widget.store.removeTask(widget.original!.id!);
      } else {
        await widget.store.saveTask(
          DayTask(
            id: widget.original?.id,
            title: title.text.trim(),
            subject: subject.text.trim(),
            date: date,
            minute: time.value,
            priority: priority,
            done: widget.original?.done ?? false,
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = t.fail;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final tomorrow = onDate(now, 0, 1);
    final current = widget.original;
    final user = widget.plan.profile!;
    final subjects = <String>{
      if (user.role.teaches && user.detail.isNotEmpty) user.detail,
      for (final l in widget.plan.lessons) l.title,
    }.where((s) => s.length <= 60).take(6);
    final late =
        (current?.done != true) &&
        DayTask(title: '-', date: date, minute: time.value).late(now);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(current == null ? t.newTask : t.editTask)),
        body: Panel(
          child: Form(
            key: form,
            child: AbsorbPointer(
              absorbing: busy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const Key('task-title'),
                          controller: title,
                          maxLength: 120,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: t.taskName,
                            hintText: t.placeholder(user.role),
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                          ),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty ? t.required : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          key: const Key('task-subject'),
                          controller: subject,
                          maxLength: 80,
                          decoration: InputDecoration(
                            labelText: t.category,
                            counterText: '',
                          ),
                        ),
                        if (subjects.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final s in subjects)
                                ActionChip(
                                  label: Text(
                                    s,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onPressed: () => subject.text = s,
                                ),
                            ],
                          ),
                        ],
                        const Divider(height: 30),
                        Text(
                          t.deadline,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ChoiceChip(
                              key: const Key('due-today'),
                              label: Text(t.today),
                              showCheckmark: false,
                              selected: dateKey(date) == dateKey(now),
                              onSelected: (_) =>
                                  setState(() => date = onDate(now)),
                            ),
                            ChoiceChip(
                              key: const Key('due-tomorrow'),
                              label: Text(t.tomorrow),
                              showCheckmark: false,
                              selected: dateKey(date) == dateKey(tomorrow),
                              onSelected: (_) =>
                                  setState(() => date = tomorrow),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          key: const Key('pick-date'),
                          onPressed: choose,
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                            size: 20,
                          ),
                          label: Text(
                            '${t.day(date.weekday)} · ${t.calendarDay(date)}',
                          ),
                        ),
                        const SizedBox(height: 18),
                        const TimeFormatSelector(),
                        const SizedBox(height: 14),
                        FormField<int>(
                          validator: (_) => !time.empty && time.value == null
                              ? t.checkTime
                              : null,
                          builder: (state) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TimeEntry(
                                id: 'task-time',
                                label: t.dueTime,
                                draft: time,
                                enabled: !busy,
                                optional: true,
                                onChanged: () {
                                  state.didChange(time.value);
                                  if (state.hasError) state.validate();
                                  setState(() {});
                                },
                              ),
                              if (state.hasError)
                                Text(
                                  state.errorText!,
                                  style: TextStyle(color: c.error),
                                ),
                            ],
                          ),
                        ),
                        if (late)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              t.lateHint,
                              style: TextStyle(color: c.error),
                            ),
                          ),
                        SwitchListTile.adaptive(
                          key: const Key('priority'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(t.priority),
                          secondary: Icon(
                            priority
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: priority
                                ? const Color(0xffdf8e00)
                                : c.onSurfaceVariant,
                          ),
                          value: priority,
                          onChanged: (v) => setState(() => priority = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(error!, style: TextStyle(color: c.error)),
                    ),
                  FilledButton.icon(
                    key: const Key('save-task'),
                    onPressed: busy ? null : () => save(),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(t.save),
                  ),
                  if (current != null)
                    TextButton.icon(
                      key: const Key('remove-task'),
                      onPressed: busy ? null : () => save(remove: true),
                      style: TextButton.styleFrom(foregroundColor: c.error),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(t.removeTask),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
