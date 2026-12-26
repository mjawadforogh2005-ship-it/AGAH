part of 'library.dart';

Future<bool> confirmEntry(
  BuildContext context,
  String title,
  String body,
) async {
  final t = context.t;
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            TextButton(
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

class _Input extends StatefulWidget {
  const _Input({required this.title, this.initial = '', this.maxPage});
  final String title, initial;
  final int? maxPage;
  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  late final field = TextEditingController(text: widget.initial);
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final isPage = widget.maxPage != null;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: Form(
          key: form,
          child: TextFormField(
            key: const Key('reader-input'),
            controller: field,
            minLines: isPage ? 1 : 4,
            maxLines: isPage ? 1 : 8,
            maxLength: isPage ? 6 : 2000,
            autofocus: true,
            keyboardType: isPage
                ? TextInputType.number
                : TextInputType.multiline,
            decoration: InputDecoration(
              hintText: isPage ? t.number('1 – ${widget.maxPage}') : t.note,
            ),
            validator: (s) {
              if ((s ?? '').trim().isEmpty) return t.required;
              if (!isPage) return null;
              var digits = s!.trim();
              for (int i = 0; i < 10; i++) {
                digits = digits
                    .replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i')
                    .replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
              }
              final n = int.tryParse(digits, radix: 10);
              if (n == null || n < 1 || n > widget.maxPage!) {
                return t.number('1 – ${widget.maxPage}');
              }
              return null;
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const Key('reader-confirm'),
          onPressed: () {
            if (!form.currentState!.validate()) return;
            var result = field.text.trim();
            if (isPage) {
              for (int i = 0; i < 10; i++) {
                result = result
                    .replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i')
                    .replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
              }
            }
            Navigator.pop(context, result);
          },
          child: Text(isPage ? t.go : t.save),
        ),
      ],
    );
  }
}

class _Teaching extends StatefulWidget {
  const _Teaching(this.store, this.book, this.page, this.plan);
  final LibraryStore store;
  final Book book;
  final int page;
  final Planner plan;
  @override
  State<_Teaching> createState() => _TeachingState();
}

class _TeachingState extends State<_Teaching> {
  final section = TextEditingController();
  Map<String, int>? courses;
  bool busy = false;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    update();
  }

  @override
  void dispose() {
    section.dispose();
    super.dispose();
  }

  Future<void> update([Future<void> Function()? write]) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await write?.call();
      final data = await widget.store.courses(widget.book.id);
      if (mounted) {
        setState(() {
          courses = data;
          section.clear();
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final names = {
      ...?courses?.keys,
      for (final l in widget.plan.lessons)
        if (l.group.isNotEmpty) l.group,
      for (final g in widget.plan.profile!.grades) t.grade(g),
    };
    return Scaffold(
      appBar: AppBar(title: Text(t.progress)),
      body: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.book.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Caption(t.pageOf(widget.page, widget.book.pages)),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('section-name'),
                    enabled: !busy,
                    controller: section,
                    maxLength: 64,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: t.section,
                      hintText: t.sectionHint,
                    ),
                  ),
                  if (names.isNotEmpty)
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final name in names)
                          ActionChip(
                            label: Text(name),
                            onPressed: busy
                                ? null
                                : () => setState(() => section.text = name),
                          ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  FilledButton(
                    key: const Key('teach-to'),
                    onPressed: busy || section.text.trim().isEmpty
                        ? null
                        : () {
                            final name = section.text.trim();
                            update(
                              () => widget.store.teach(
                                widget.book,
                                name,
                                widget.page,
                              ),
                            );
                          },
                    child: Text(t.teachTo(widget.page)),
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (failed)
                    TextButton(
                      onPressed: () => update(),
                      child: Text('${t.fail} ${t.retry}'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final e in (courses ?? <String, int>{}).entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Surface(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: t.delete,
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: busy
                                ? null
                                : () async {
                                    if (await confirmEntry(
                                          context,
                                          t.confirmRemove,
                                          e.key,
                                        ) &&
                                        mounted) {
                                      await update(
                                        () => widget.store.removeCourse(
                                          widget.book.id,
                                          e.key,
                                        ),
                                      );
                                    }
                                  },
                          ),
                        ],
                      ),
                      Caption(t.taught(e.value)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: e.value / widget.book.pages,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(
                          context,
                          math.min(e.value + 1, widget.book.pages),
                        ),
                        child: Text(
                          e.value == widget.book.pages
                              ? t.endBook
                              : t.resume(e.value + 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Annotations extends StatefulWidget {
  const _Annotations(this.store, this.items);
  final LibraryStore store;
  final List<BookMark> items;
  @override
  State<_Annotations> createState() => _AnnotationsState();
}

class _AnnotationsState extends State<_Annotations> {
  late final items = widget.items.toList();
  bool busy = false;
  Future<void> apply(BookMark item, {required bool remove}) async {
    if (busy) return;
    final t = context.t;
    final changed = remove
        ? null
        : await showDialog<String>(
            context: context,
            builder: (_) =>
                _Input(title: t.pageName(item.page), initial: item.body),
          );
    if (!mounted || (!remove && changed == null)) return;
    if (remove &&
        !await confirmEntry(context, t.confirmRemove, t.pageName(item.page))) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      if (remove) {
        await widget.store.unmark(item.id);
        items.remove(item);
      } else {
        await widget.store.editNote(item.id, changed!);
        items[items.indexOf(item)] = BookMark(
          item.id,
          item.page,
          item.type,
          changed,
          item.shade,
          item.boxes,
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.fail)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(t.annotations)),
      body: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (items.isEmpty) Caption(t.noMarks, center: true),
            for (final m in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Surface(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            switch (m.type) {
                              MarkType.note => Icons.notes,
                              MarkType.bookmark => Icons.bookmark_rounded,
                              MarkType.highlight => Icons.border_color_outlined,
                            },
                            color: m.type == MarkType.highlight
                                ? inks[m.shade]
                                : c.primary,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              switch (m.type) {
                                MarkType.note => t.note,
                                MarkType.bookmark => t.bookmark,
                                MarkType.highlight => t.highlight,
                              },
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (m.type == MarkType.note)
                            IconButton(
                              tooltip: t.editText,
                              onPressed: busy
                                  ? null
                                  : () => apply(m, remove: false),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          IconButton(
                            tooltip: t.delete,
                            onPressed: busy
                                ? null
                                : () => apply(m, remove: true),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ),
                      if (m.body.isNotEmpty) Text(m.body),
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context, m.page),
                        icon: const Icon(Icons.auto_stories_outlined),
                        label: Text(t.pageName(m.page)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
