part of 'records.dart';

class _RecordEditor extends StatefulWidget {
  const _RecordEditor({
    required this.plan,
    required this.store,
    required this.data,
    required this.exam,
    this.original,
    this.subject,
  });
  final Planner plan;
  final RecordsStore store;
  final RegisterData data;
  final bool exam;
  final ClassRecord? original;
  final String? subject;
  @override
  State<_RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<_RecordEditor> {
  late final profile = widget.plan.profile!;
  late final old = widget.original;
  late final exam = widget.exam;
  late final title = TextEditingController(text: old?.title);
  late final subject = TextEditingController(
    text:
        old?.subject ??
        widget.subject ??
        (profile.role.teaches ? profile.detail : ''),
  );
  late final minute = ClockDraft(old?.minute);
  late final maximum = TextEditingController(
    text: old == null ? '100' : points(old!.maximum),
  );
  late DateTime date = old?.date ?? onDate(DateTime.now());
  final search = TextEditingController();
  final scroll = ScrollController();
  final scores = <int, TextEditingController>{};
  final statuses = <int, int?>{};
  String? error;
  bool dirty = false, busy = false;
  bool blanksOnly = false;
  void addPerson(int id, int? value) {
    if (exam) {
      scores[id] = TextEditingController(
        text: value == null ? '' : points(value),
      );
    } else {
      statuses[id] = value;
    }
  }

  bool contains(int id) =>
      exam ? scores.containsKey(id) : statuses.containsKey(id);
  @override
  void initState() {
    super.initState();
    for (final p in widget.data.people) {
      if (old?.values.containsKey(p.id) ?? p.active) {
        addPerson(p.id, old?.values[p.id]);
      }
    }
  }

  @override
  void dispose() {
    minute.dispose();
    for (final controller in [
      title,
      subject,
      maximum,
      search,
      ...scores.values,
    ]) {
      controller.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void changed([String? s]) {
    setState(() {
      dirty = true;
      error = null;
    });
  }

  Future<void> leave() async {
    if (busy) return;
    if (!dirty ||
        await _confirm(context, context.t.discard, '', discard: true)) {
      if (mounted) Navigator.pop(context, false);
    }
  }

  Future<void> choose() async {
    final picked = await choosePlannerDate(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: exam ? DateTime(2200, 12, 31) : DateTime.now(),
    );
    if (picked != null && mounted) {
      date = picked;
      changed();
    }
  }

  void fail(String text) {
    setState(() => error = text);
  }

  Future<void> save({bool remove = false}) async {
    if (busy) return;
    final t = context.t;
    final Map<int, int?> values = {};
    int max = 0;
    if (remove) {
      if (!await _confirm(
            context,
            t.confirmEntryDelete,
            [
              old!.subject,
              if (exam) old!.title,
              t.calendarDay(old!.date),
            ].join(' · '),
          ) ||
          !mounted) {
        return;
      }
    } else {
      if (subject.text.trim().isEmpty) {
        fail('${t.subject} · ${t.required}');
        return;
      }
      if (!minute.empty && minute.value == null) {
        fail(t.checkTime);
        return;
      }
      if (exam) {
        if (title.text.trim().isEmpty) {
          fail('${t.examName} · ${t.required}');
          return;
        }
        max = scoreUnits(maximum.text) ?? 0;
        if (max <= 0) {
          fail(t.ceiling);
          return;
        }
        for (final p in widget.data.people) {
          if (!contains(p.id)) continue;
          final text = scores[p.id]!.text.trim();
          final units = scoreUnits(text);
          if (text.isNotEmpty && (units == null || units > max)) {
            fail([if (p.label.isNotEmpty) p.label, t.range].join(' · '));
            return;
          }
          values[p.id] = units;
        }
      } else {
        if (dateKey(date) > dateKey(DateTime.now())) {
          fail(t.pastOnly);
          return;
        }
        if (statuses.values.every((v) => v == null)) {
          fail(t.noStatus);
          return;
        }
        final unmarked = statuses.values.where((v) => v == null).length;
        if (unmarked > 0) {
          final proceed = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              scrollable: true,
              title: Text(
                t.say('Incomplete attendance', 'حاضری ناتمام', 'نابشپړه حاضري'),
              ),
              content: Text(
                t.say(
                  '$unmarked entries are blank. They will stay unmarked and will not count as absences.',
                  'وضعیت ${t.number(unmarked)} نفر مشخص نشده است. اگر ذخیره کنی، این افراد «ثبت‌نشده» می‌مانند و غایب حساب نمی‌شوند.',
                  'د ${t.number(unmarked)} کسانو حالت تش دی. که یې خوندي کړئ، ناثبت پاتې کېږي او غیرحاضر نه شمېرل کېږي.',
                ),
              ),
              actions: [
                TextButton(
                  key: const Key('review-attendance'),
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(t.say('Review', 'بازبینی', 'بیاکتنه')),
                ),
                FilledButton(
                  key: const Key('save-partial'),
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(t.save),
                ),
              ],
            ),
          );
          if (!mounted) return;
          if (proceed == false) {
            setState(() {
              search.clear();
              blanksOnly = true;
            });
            if (scroll.hasClients) scroll.jumpTo(0);
          }
          if (proceed != true) return;
        }
        values.addAll(statuses);
      }
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await widget.store.remove(profile.role, old!.id!);
      } else {
        await widget.store.save(
          profile.role,
          ClassRecord(
            id: old?.id,
            groupId: widget.data.group!.id,
            exam: exam,
            subject: subject.text.trim(),
            date: date,
            minute: minute.value,
            title: exam ? title.text.trim() : '',
            maximum: max,
            values: values,
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = t.problem(e);
        });
      }
    }
  }

  Widget header(BuildContext context, List<Learner> roster) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final team = profile.role.managesGroup;
    final suggestions = <String>{
      for (final l in widget.plan.lessons) l.title,
      ...widget.data.subjects,
    };
    final missing = widget.data.active.where((p) => !contains(p.id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Surface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (team)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    widget.data.group!.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: c.primary,
                    ),
                  ),
                ),
              TextField(
                key: const Key('record-subject'),
                controller: subject,
                maxLength: 80,
                onChanged: changed,
                decoration: InputDecoration(
                  labelText: t.subject,
                  counterText: '',
                ),
              ),
              if (suggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    children: [
                      for (final s in suggestions.take(6))
                        ActionChip(
                          label: Text(s, overflow: TextOverflow.ellipsis),
                          onPressed: () {
                            subject.text = s;
                            changed();
                          },
                        ),
                    ],
                  ),
                ),
              if (exam) ...[
                const SizedBox(height: 16),
                TextField(
                  key: const Key('exam-title'),
                  controller: title,
                  onChanged: changed,
                  maxLength: 100,
                  decoration: InputDecoration(
                    labelText: t.examName,
                    hintText: t.midterm,
                    counterText: '',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('record-date'),
                onPressed: choose,
                icon: const Icon(Icons.event_rounded, size: 19),
                label: Text('${t.day(date.weekday)} · ${t.calendarDay(date)}'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
              ),
              const SizedBox(height: 16),
              const TimeFormatSelector(),
              const SizedBox(height: 14),
              TimeEntry(
                id: 'record-time',
                label: t.dueTime,
                draft: minute,
                enabled: !busy,
                optional: true,
                onChanged: changed,
              ),
              if (exam) ...[
                const SizedBox(height: 16),
                TextField(
                  key: const Key('max-score'),
                  controller: maximum,
                  onChanged: changed,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(labelText: t.maxScore),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (exam) Caption(t.marksHelp),
        if (team) ...[
          if (missing.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                for (final p in missing) {
                  addPerson(p.id, null);
                }
                changed();
              },
              icon: const Icon(Icons.person_add_alt),
              label: Text(t.addMissing),
            ),
          const SizedBox(height: 8),
          Text(
            t.recorded(
              exam
                  ? scores.values.where((e) => e.text.trim().isNotEmpty).length
                  : statuses.values.whereType<int>().length,
              roster.length,
            ),
            style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
          ),
          if (!exam)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilterChip(
                key: const Key('unmarked-only'),
                selected: blanksOnly,
                onSelected: (v) => setState(() => blanksOnly = v),
                label: Text(
                  t.say('Unmarked only', 'فقط ثبت‌نشده‌ها', 'یوازې ناثبت شوي'),
                ),
              ),
            ),
          if (!exam && search.text.isEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('present-all'),
                onPressed: () {
                  blanksOnly = false;
                  statuses.updateAll((k, v) => v ?? Presence.present.index);
                  changed();
                },
                icon: const Icon(Icons.done_all),
                label: Text(t.markAll),
              ),
            ),
          if (roster.length > 4) ...[
            const SizedBox(height: 8),
            TextField(
              key: const Key('member-search'),
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: t.searchNames,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(search.clear),
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget person(Learner p) {
    final t = context.t;
    final team = profile.role.managesGroup;
    final label = team
        ? [p.label, if (!p.active) t.archived].join(' · ')
        : t.earned;
    if (exam) {
      final controller = scores[p.id]!;
      final value = scoreUnits(controller.text);
      final max = scoreUnits(maximum.text);
      final bad =
          controller.text.trim().isNotEmpty &&
          (value == null || max == null || value > max);
      return Padding(
        padding: const EdgeInsets.only(bottom: 14, top: 4),
        child: TextField(
          key: Key('score-${p.id}'),
          controller: controller,
          onChanged: changed,
          textDirection: TextDirection.ltr,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: max == null ? label : '$label · ${t.outOf(max)}',
            hintText: t.pending,
            floatingLabelBehavior: FloatingLabelBehavior.always,

            errorText: bad ? t.range : null,
            errorMaxLines: 3,
          ),
        ),
      );
    }
    final selected = statuses[p.id];
    final c = Theme.of(context).colorScheme;
    final accents = [c.secondary, c.error, c.primary, c.tertiary];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Surface(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (team)
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final status in Presence.values)
                  ChoiceChip(
                    key: Key('status-${p.id}-${status.name}'),
                    label: Text(t.presence(status)),
                    showCheckmark: false,
                    selectedColor: accents[status.index],
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: status.index == selected
                          ? [
                              c.onSecondary,
                              c.onError,
                              c.onPrimary,
                              c.onTertiary,
                            ][status.index]
                          : c.onSurface,
                    ),
                    selected: status.index == selected,
                    onSelected: (v) {
                      statuses[p.id] = v ? status.index : null;
                      changed();
                    },
                  ),
              ],
            ),
            Row(
              children: [
                Icon(
                  selected == null
                      ? Icons.radio_button_off
                      : Icons.check_circle_outline,
                  color: selected == null
                      ? c.onSurfaceVariant
                      : accents[selected],
                  size: 16,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Caption(
                    selected == null
                        ? t.blank
                        : t.presence(Presence.values[selected]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final members = widget.data.people.where((p) => contains(p.id)).toList();
    final filtered = members
        .where((p) => !blanksOnly || statuses[p.id] == null)
        .where((p) => recordKey(p.label).contains(recordKey(search.text)))
        .toList();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: leave),
          title: Text(
            !exam
                ? t.markHere
                : old == null
                ? t.newExam
                : t.editExam,
          ),
          actions: [
            if (old != null)
              IconButton(
                key: const Key('delete-record'),
                onPressed: () => save(remove: true),
                tooltip: t.delete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: busy,
                      child: ListView.builder(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
                        itemBuilder: (_, i) => i == 0
                            ? header(context, members)
                            : filtered.isEmpty
                            ? Caption(t.none, center: true)
                            : person(filtered[i - 1]),
                      ),
                    ),
                  ),
                  _SaveBar(
                    error: error,
                    busy: busy,
                    action: () => save(),
                    id: 'save-record',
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
