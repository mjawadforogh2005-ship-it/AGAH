import '../../app/time_entry.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';

Future<bool> confirmDelete(
  BuildContext context, {
  required bool profile,
}) async {
  final t = context.t;
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(profile ? t.reset : t.remove),
          content: Text(profile ? t.confirmReset : t.confirmLesson),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            TextButton(
              key: const Key('confirm-delete'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.delete),
            ),
          ],
        ),
      ) ??
      false;
}

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.plan,
    required this.store,
    required this.day,
    this.original,
  });
  final Planner plan;
  final PlannerStore store;
  final int day;
  final Lesson? original;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final form = GlobalKey<FormState>();
  late final profile = widget.plan.profile!;
  late int day = widget.original?.day ?? widget.day;
  late final subject = TextEditingController(
    text:
        widget.original?.title ?? (profile.role.teaches ? profile.detail : ''),
  );
  late final group = TextEditingController(text: widget.original?.group ?? '');
  final start = ClockDraft();
  final end = ClockDraft(null, true);
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final lessons = widget.plan.onDay(day);
    final first = lessons.isEmpty || lessons.last.end > 1380
        ? 8 * 60
        : lessons.last.end;
    start.setMinutes(widget.original?.start ?? first);
    end.setMinutes(widget.original?.end ?? first + 60);
    if (widget.original == null && profile.grades.length == 1) {
      group.text = Strings(profile.language).grade(profile.grades.first);
    }
  }

  @override
  void dispose() {
    start.dispose();
    end.dispose();
    for (final c in [subject, group]) {
      c.dispose();
    }
    super.dispose();
  }

  void setError(String message) {
    setState(() {
      error = message;
      busy = false;
    });
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    final t = context.t;
    final from = start.value, to = end.value;
    if (from == null || to == null || from >= to) {
      setError(t.invalidTime);
      return;
    }
    final draft = Lesson(
      id: widget.original?.id,
      title: subject.text.trim(),
      day: day,
      start: from,
      end: to,
      group: group.text.trim(),
    );
    final conflict = widget.plan.conflict(draft);
    if (conflict != null) {
      setError(t.conflict(conflict));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.store.saveLesson(draft);
      if (mounted) Navigator.pop(context, day);
    } on Overlap catch (e) {
      if (mounted) setError(t.conflict(e.other));
    } catch (_) {
      if (mounted) setError(t.fail);
    }
  }

  Future<void> remove() async {
    if (busy || !await confirmDelete(context, profile: false) || !mounted) {
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.removeLesson(widget.original!.id!);
      if (mounted) Navigator.pop(context, widget.day);
    } catch (_) {
      if (mounted) setError(context.t.fail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.original == null ? t.add : t.editLesson),
        ),
        body: Panel(
          child: Surface(
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.repeat_rounded, color: c.primary, size: 21),
                      const SizedBox(width: 9),
                      Expanded(child: Caption(t.repeats)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    key: const Key('subject'),
                    controller: subject,
                    enabled: !busy,
                    maxLength: 64,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: profile.role.flexible ? t.activity : t.subject,
                    ),
                    validator: (s) =>
                        (s ?? '').trim().isEmpty ? t.required : null,
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const Key('group'),
                    controller: group,
                    enabled: !busy,
                    maxLength: 64,
                    decoration: InputDecoration(labelText: t.group),
                  ),
                  if (profile.role == Role.teacher)
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final grade in profile.grades)
                          ActionChip(
                            label: Text(t.grade(grade)),
                            onPressed: busy
                                ? null
                                : () => group.text = t.grade(grade),
                          ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    key: const Key('day-select'),
                    initialValue: day,
                    isExpanded: true,
                    items: [
                      for (final d in schoolWeek)
                        DropdownMenuItem(value: d, child: Text(t.day(d))),
                    ],
                    onChanged: busy
                        ? null
                        : (value) {
                            if (value != null) setState(() => day = value);
                          },
                    decoration: InputDecoration(labelText: t.weekday),
                  ),
                  const SizedBox(height: 20),
                  const TimeFormatSelector(),
                  const SizedBox(height: 18),
                  TimeEntry(
                    id: 'from',
                    label: t.from,
                    draft: start,
                    enabled: !busy,
                    onChanged: () => setState(() => error = null),
                  ),
                  const SizedBox(height: 18),
                  TimeEntry(
                    id: 'to',
                    label: t.to,
                    draft: end,
                    enabled: !busy,
                    onChanged: () => setState(() => error = null),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: c.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('save-lesson'),
                    onPressed: busy ? null : submit,
                    child: Text(t.save),
                  ),
                  if (widget.original != null) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      key: const Key('remove-lesson'),
                      onPressed: busy ? null : remove,
                      style: TextButton.styleFrom(foregroundColor: c.error),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(t.remove),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
