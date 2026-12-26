import '../../app/time_entry.dart';
import '../backup/files.dart';
import 'attendance_csv.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/calendar_picker.dart';

import '../../app/theme.dart';
import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';
import '../../core/storage/records_store.dart';
import '../daily/labels.dart';
import 'labels.dart';

part 'roster.dart';
part 'editor.dart';
part 'results.dart';
part 'export.dart';

const pageIcons = [
  Icons.event_note_rounded,
  Icons.bar_chart_rounded,
  Icons.fact_check_outlined,
];
typedef OpenRegister = void Function(RegisterPage page, int? group);

class _RecordBadge extends StatelessWidget {
  const _RecordBadge({required this.page, required this.small});
  final RegisterPage page;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final ink = [
      c.primary,
      c.secondary,
      c.brightness == Brightness.dark
          ? const Color(0xffcfbfff)
          : const Color(0xff7540aa),
    ][page.index];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ink.withValues(alpha: .105),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(small ? 7 : 9),
        child: Icon(pageIcons[page.index], size: small ? 21 : 24, color: ink),
      ),
    );
  }
}

class RecordsBar extends StatelessWidget {
  const RecordsBar({
    super.key,
    required this.plan,
    required this.now,
    required this.open,
  });
  final Planner plan;
  final DateTime now;
  final OpenRegister open;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final next = plan.exams.where((e) => e.upcoming(now)).firstOrNull;
    return Surface(
      padding: const EdgeInsets.all(7),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (ctx, b) {
              final small =
                  b.maxWidth < 610 ||
                  MediaQuery.textScalerOf(ctx).scale(14) > 18;
              return Row(
                children: [
                  for (final p in RegisterPage.values) ...[
                    if (p.index != 0)
                      Container(height: 30, width: 1, color: c.outlineVariant),
                    Expanded(
                      child: InkWell(
                        key: Key('open-${p.name}'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => open(p, null),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 3,
                          ),
                          child: Flex(
                            direction: small ? Axis.vertical : Axis.horizontal,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _RecordBadge(page: p, small: small),
                              SizedBox(
                                width: small ? 0 : 10,
                                height: small ? 6 : 0,
                              ),
                              Text(
                                t.tab(p),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: small ? 13 : 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          if (next != null)
            Material(
              borderRadius: BorderRadius.circular(16),
              color: c.primary.withValues(alpha: .075),
              child: InkWell(
                key: const Key('next-exam'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => open(RegisterPage.exams, next.groupId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_available_outlined, color: c.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                t.nextExam,
                                t.shortDate(next.date, now),
                                if (next.minute != null)
                                  t.time(next.minute!),
                              ].join(' · '),
                              style: TextStyle(
                                color: c.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              next.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String heading,
  String body, {
  bool discard = false,
}) async {
  final t = context.t;
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(heading),
          content: body.isEmpty ? null : Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            TextButton(
              key: const Key('confirm-record'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(discard ? t.leaveEdit : t.delete),
            ),
          ],
        ),
      ) ??
      false;
}

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({
    super.key,
    required this.plan,
    required this.store,
    required this.page,
    required this.refresh,
    this.group,
  });
  final Planner plan;
  final RecordsStore store;
  final RegisterPage page;
  final int? group;
  final Future<void> Function() refresh;
  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late final role = widget.plan.profile!.role;
  late RegisterPage page = widget.page;
  RegisterData? data;
  int? member;
  String? subject;
  bool failed = false, busy = false;
  final scrolling = ScrollController();
  @override
  void initState() {
    super.initState();
    load(widget.group);
  }

  @override
  void dispose() {
    scrolling.dispose();
    super.dispose();
  }

  void top() {
    if (scrolling.hasClients) scrolling.jumpTo(0);
  }

  Future<void> load(int? group, {bool changed = false}) async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final fresh = await widget.store.load(role, group: group);
      if (changed) await widget.refresh();
      if (!mounted) return;
      setState(() {
        if (data?.group?.id != fresh.group?.id || changed) {
          member = null;
          subject = null;
        }
        data = fresh;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> roster({bool create = false}) async {
    final id = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => _Roster(
          data: create ? const RegisterData() : data!,
          plan: widget.plan,
          store: widget.store,
        ),
      ),
    );
    if (!mounted || id == null) return;
    top();
    await load(id, changed: true);
  }

  Future<void> record([ClassRecord? old]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _RecordEditor(
          data: data!,
          store: widget.store,
          plan: widget.plan,
          original: old,
          exam: old?.exam ?? page != RegisterPage.attendance,
          subject: subject,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    top();
    await load(data!.group!.id, changed: true);
  }

  Widget filters(RegisterData d) {
    final t = context.t;
    final course = DropdownButtonFormField<String>(
      key: ValueKey('course-$subject-${d.group?.id}'),
      initialValue: subject ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: t.subject, isDense: true),
      items: [
        DropdownMenuItem(value: '', child: Text(t.allCourses)),
        for (final s in d.subjects)
          DropdownMenuItem(
            value: s,
            child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (s) => setState(() => subject = s == '' ? null : s),
    );
    if (!role.managesGroup) return course;
    final learner = DropdownButtonFormField<int>(
      key: ValueKey('learner-$member-${d.group?.id}'),
      initialValue: member ?? 0,
      isExpanded: true,
      decoration: InputDecoration(labelText: t.personName, isDense: true),
      items: [
        DropdownMenuItem(value: 0, child: Text(t.everyone)),
        for (final p in d.people)
          DropdownMenuItem(
            value: p.id,
            child: Text(p.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) => setState(() => member = id == 0 ? null : id),
    );
    return LayoutBuilder(
      builder: (_, b) => b.maxWidth < 345
          ? Column(children: [course, const SizedBox(height: 14), learner])
          : Row(
              children: [
                Expanded(child: course),
                const SizedBox(width: 10),
                Expanded(child: learner),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final d = data;
    final group = d?.group;
    final rosterMode = role.managesGroup;
    final ready = !failed && d != null && group != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.register),
        actions: [
          if (rosterMode && group != null)
            IconButton(
              key: const Key('new-group'),
              tooltip: t.newGroup,
              onPressed: busy ? null : () => roster(create: true),
              icon: const Icon(Icons.group_add_outlined),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 7, 14, 12),
                  child: Row(
                    children: [
                      for (final p in RegisterPage.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Semantics(
                              selected: p == page,
                              button: true,
                              child: Material(
                                color: p == page
                                    ? c.primary
                                    : c.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  key: Key('tab-${p.name}'),
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    top();
                                    setState(() {
                                      page = p;
                                      member = null;
                                      subject = null;
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 3,
                                    ),
                                    child: Text(
                                      t.tab(p),
                                      style: TextStyle(
                                        color: p == page
                                            ? c.onPrimary
                                            : c.onSurface,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
                if (failed)
                  Expanded(
                    child: Center(
                      child: TextButton(
                        onPressed: () => load(group?.id),
                        child: Text(t.retry),
                      ),
                    ),
                  )
                else if (d == null)
                  const Expanded(child: SizedBox())
                else if (group == null)
                  Expanded(
                    child: Panel(
                      center: true,
                      child: Surface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(
                              Icons.groups_outlined,
                              color: c.primary,
                              size: 48,
                            ),
                            const SizedBox(height: 15),
                            Text(
                              t.classHelp,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Caption(t.privacyTip, center: true),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              key: const Key('create-group'),
                              onPressed: () => roster(create: true),
                              icon: const Icon(Icons.group_add_outlined),
                              label: Text(t.newGroup),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: busy,
                      child: ListView(
                        controller: scrolling,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                        children: [
                          if (rosterMode) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    initialValue: group.id,
                                    key: ValueKey('group-${group.id}'),
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      labelText: t.className,
                                      isDense: true,
                                    ),
                                    items: [
                                      for (final g in d.groups)
                                        DropdownMenuItem(
                                          value: g.id,
                                          child: Text(
                                            g.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (id) {
                                      top();
                                      load(id);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 6),
                                TextButton.icon(
                                  key: const Key('manage-group'),
                                  onPressed: () => roster(),
                                  icon: const Icon(Icons.groups_outlined),
                                  label: Text(t.classList),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (page != RegisterPage.exams &&
                              d.entries.isNotEmpty) ...[
                            filters(d),
                            const SizedBox(height: 14),
                          ],
                          if (rosterMode &&
                              page == RegisterPage.attendance &&
                              d
                                  .filter(subject, member: member)
                                  .any((r) => !r.exam)) ...[
                            OutlinedButton.icon(
                              key: const Key('attendance-export'),
                              onPressed: () async {
                                final sent = await showDialog<bool>(
                                  context: context,
                                  builder: (_) =>
                                      _ExportAttendance(d, member, subject),
                                );
                                if (sent == true && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        t.say(
                                          'CSV exported',
                                          'خروجی CSV آماده شد',
                                          'CSV جوړ شو',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.download_outlined),
                              label: Text(
                                t.say(
                                  'Export attendance (CSV)',
                                  'خروجی حاضری (CSV)',
                                  'د حاضرۍ فایل (CSV)',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          _Results(
                            data: d,
                            page: page,
                            subject: subject,
                            member: member,
                            group: rosterMode,
                            edit: record,
                            focus: (id) {
                              top();
                              setState(() => member = id);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                if (ready)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 15),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('new-record'),
                        onPressed: busy ? null : () => record(),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(
                          page == RegisterPage.attendance
                              ? t.markHere
                              : t.newExam,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
