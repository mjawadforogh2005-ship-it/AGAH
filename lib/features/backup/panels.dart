part of 'backup_screen.dart';

const _heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);

String _size(Strings t, int bytes) {
  if (bytes < 1024) return t.number('$bytes B');
  if (bytes < 1024 * 1024) {
    return t.number('${(bytes / 1024).toStringAsFixed(1)} KiB');
  }
  return t.number('${(bytes / (1024 * 1024)).toStringAsFixed(1)} MiB');
}

class _Inventory extends StatelessWidget {
  const _Inventory(this.info, {this.created, this.withBooks = true});
  final BackupSummary info;
  final DateTime? created;
  final bool withBooks;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final local = created?.toLocal();
    final incoming = local != null;
    final rows = [
      (Icons.calendar_month_outlined, t.lessonsTotal, info.lessons),
      (Icons.task_alt_outlined, t.taskTotal, info.tasks),
      (Icons.groups_outlined, t.groupTotal, info.groups),
      (Icons.person_outline_rounded, t.rosterTotal, info.learners),
      (Icons.assignment_outlined, t.examsTotal, info.exams),
      (Icons.how_to_reg_outlined, t.rollsTotal, info.attendance),
      if (withBooks) ...[
        (Icons.auto_stories_outlined, t.booksTotal, info.books),
        (Icons.bookmarks_outlined, t.notesTotal, info.annotations),
      ],
    ];
    return Surface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(23),
              ),
              gradient: LinearGradient(
                colors: incoming
                    ? const [Color(0xff00675f), Color(0xff088375)]
                    : const [Color(0xff1743bb), Color(0xff2768e6)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      incoming
                          ? Icons.verified_user_outlined
                          : Icons.devices_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          incoming ? t.inFile : t.onDevice,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          info.name ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (info.role != null)
                          Text(
                            t.role(info.role!),
                            style: const TextStyle(color: Colors.white),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (local != null) ...[
                  Text(
                    '${t.calendarDay(local)}  ·  ${t.time(minuteOf(local))}',
                    style: TextStyle(
                      color: c.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                LayoutBuilder(
                  builder: (_, b) {
                    final cols =
                        b.maxWidth >= 310 &&
                            MediaQuery.textScalerOf(context).scale(13) <= 15
                        ? 2
                        : 1;
                    return Wrap(
                      spacing: 28,
                      runSpacing: 10,
                      children: [
                        for (final (icon, title, n) in rows)
                          SizedBox(
                            width: (b.maxWidth - 28 * (cols - 1)) / cols,
                            child: Row(
                              children: [
                                Icon(icon, size: 18, color: c.onSurfaceVariant),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: c.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  t.number(n),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: incoming ? c.secondary : c.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const Divider(height: 26),
                Row(
                  children: [
                    Icon(
                      withBooks
                          ? Icons.folder_copy_outlined
                          : Icons.description_outlined,
                      size: 18,
                      color: c.secondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        withBooks ? t.fullFile : t.lightFile,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: c.secondary,
                        ),
                      ),
                    ),
                    if (withBooks && info.books > 0)
                      Text(
                        'PDF  ${_size(t, info.pdfBytes)}',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(
    this.body, {
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.warning = false,
  });
  final String? title;
  final String body;
  final IconData icon;
  final bool warning;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = warning ? c.error : c.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .075),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Caption(body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Password extends StatefulWidget {
  const _Password(this.controller, this.label, this.id, {this.next = false});
  final TextEditingController controller;
  final String label, id;
  final bool next;
  @override
  State<_Password> createState() => _PasswordState();
}

class _PasswordState extends State<_Password> {
  bool hidden = true;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return TextField(
      key: Key(widget.id),
      controller: widget.controller,
      obscureText: hidden,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.next
          ? TextInputAction.next
          : TextInputAction.done,
      keyboardType: TextInputType.visiblePassword,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: hidden ? t.reveal : t.conceal,
          onPressed: () => setState(() => hidden = !hidden),
          icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}
