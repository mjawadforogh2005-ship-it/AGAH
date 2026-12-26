part of 'records.dart';

class _Roster extends StatefulWidget {
  const _Roster({required this.plan, required this.store, required this.data});
  final Planner plan;
  final RecordsStore store;
  final RegisterData data;
  @override
  State<_Roster> createState() => _RosterState();
}

class _RosterState extends State<_Roster> {
  late final role = widget.plan.profile!.role;
  late final group = widget.data.group;
  late final name = TextEditingController(text: group?.title);
  final additions = TextEditingController();
  late final people = widget.data.people.toList();
  bool dirty = false, busy = false;
  String? error;
  List<String> get names => additions.text
      .split(RegExp(r'[\r\n]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  @override
  void dispose() {
    name.dispose();
    additions.dispose();
    super.dispose();
  }

  Future<void> leave() async {
    if (busy) return;
    if (!dirty ||
        await _confirm(context, context.t.discard, '', discard: true)) {
      if (mounted) Navigator.pop(context);
    }
  }

  void update(int index, String alias, bool active) {
    setState(() {
      people[index] = Learner(people[index].id, alias, active);
      dirty = true;
      error = null;
    });
  }

  Future<void> rename(int index) async {
    final t = context.t;
    final row = people[index];
    String value = row.label;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.personName),
        scrollable: true,
        content: TextFormField(
          initialValue: value,
          maxLength: 80,
          autofocus: true,
          onChanged: (s) => value = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: Text(t.save),
          ),
        ],
      ),
    );
    if (result != null && mounted) update(index, result, row.active);
  }

  Future<void> save({bool remove = false}) async {
    if (busy) return;
    final t = context.t;
    if (remove) {
      if (!await _confirm(
            context,
            t.deleteClass,
            '${group!.title}\n${t.eraseAll}',
          ) ||
          !mounted) {
        return;
      }
    } else if (name.text.trim().isEmpty) {
      setState(() => error = t.required);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      int id;
      if (remove) {
        await widget.store.removeGroup(role, group!.id);
        id = 0;
      } else {
        id = await widget.store.saveGroup(
          role,
          name.text,
          names,
          id: group?.id,
          existing: people,
        );
      }
      if (mounted) Navigator.pop(context, id);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = t.problem(e, roster: true);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final hints = <String>{
      for (final l in widget.plan.lessons)
        if (l.group.isNotEmpty) l.group,
      for (final g in widget.plan.profile!.grades) t.grade(g),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: leave),
          title: Text(group == null ? t.newGroup : t.classList),
          actions: [
            if (group != null)
              IconButton(
                key: const Key('delete-group'),
                onPressed: () => save(remove: true),
                tooltip: t.deleteClass,
                icon: Icon(Icons.delete_outline_rounded, color: c.error),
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
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                        itemCount: people.length + 1,
                        itemBuilder: (ctx, i) {
                          if (i == 0) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Surface(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      TextField(
                                        key: const Key('group-title'),
                                        controller: name,
                                        maxLength: 80,
                                        onChanged: (_) => dirty = true,
                                        decoration: InputDecoration(
                                          labelText: t.className,
                                          hintText: t.exampleGroup,
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.always,
                                          counterText: '',
                                        ),
                                      ),
                                      if (hints.isNotEmpty && group == null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Wrap(
                                            spacing: 6,
                                            children: [
                                              for (final h in hints.take(8))
                                                ActionChip(
                                                  label: Text(h),
                                                  onPressed: () {
                                                    dirty = true;
                                                    name.text = h;
                                                  },
                                                ),
                                            ],
                                          ),
                                        ),
                                      const SizedBox(height: 20),
                                      TextField(
                                        key: const Key('group-names'),
                                        controller: additions,
                                        minLines: group == null ? 5 : 2,
                                        maxLines: 8,
                                        onChanged: (_) =>
                                            setState(() => dirty = true),
                                        decoration: InputDecoration(
                                          labelText: t.names,
                                          hintText: 'S01\nS02\nS03',
                                          alignLabelWithHint: true,
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.always,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Caption(t.privacyTip),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 15),
                                Text(
                                  t.people(
                                    names.length +
                                        people.where((p) => p.active).length,
                                  ),
                                  style: TextStyle(
                                    color: c.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (people.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Caption(t.activeHint),
                                  ),
                              ],
                            );
                          }
                          final p = people[i - 1];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Surface(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Switch.adaptive(
                                    key: Key('active-${p.id}'),
                                    value: p.active,
                                    onChanged: (v) => update(i - 1, p.label, v),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      p.label,
                                      style: TextStyle(
                                        color: p.active
                                            ? c.onSurface
                                            : c.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => rename(i - 1),
                                    tooltip: t.personName,
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  _SaveBar(
                    error: error,
                    busy: busy,
                    action: () => save(),
                    id: 'save-group',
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

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.error,
    required this.busy,
    required this.action,
    required this.id,
  });
  final String? error;
  final bool busy;
  final VoidCallback action;
  final String id;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error!,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        FilledButton.icon(
          key: Key(id),
          onPressed: busy ? null : action,
          icon: const Icon(Icons.check_rounded),
          label: Text(context.t.save),
        ),
      ],
    ),
  );
}
