import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import '../../core/storage/database.dart';
import '../daily/editor.dart';
import '../daily/labels.dart';
import '../library/library.dart';
import 'advisor.dart';
import 'intent.dart';
import 'quiz.dart';

class _Star extends StatelessWidget {
  const _Star({this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .34),
      gradient: const LinearGradient(
        colors: [Color(0xff315bd8), Color(0xff633adb)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Icon(
      Icons.auto_awesome_rounded,
      color: Colors.white,
      size: size * .58,
    ),
  );
}

const _icons = <Topic, IconData>{
  Topic.agenda: Icons.calendar_today_outlined,
  Topic.next: Icons.schedule_rounded,
  Topic.tasks: Icons.task_alt_rounded,
  Topic.exams: Icons.assignment_outlined,
  Topic.plan: Icons.timelapse_rounded,
  Topic.prepare: Icons.co_present_outlined,
  Topic.books: Icons.auto_stories_outlined,
  Topic.scores: Icons.bar_chart_rounded,
  Topic.attendance: Icons.how_to_reg_rounded,
  Topic.math: Icons.calculate_outlined,
  Topic.practice: Icons.quiz_outlined,
  Topic.help: Icons.help_outline_rounded,
};

class TutorScreen extends StatefulWidget {
  const TutorScreen({
    super.key,
    required this.plan,
    required this.store,
    required this.reload,
    this.initial,
  });
  final Planner plan;
  final Topic? initial;
  final PlannerStore store;
  final Future<void> Function() reload;
  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

typedef _Turn = ({String message, Answer answer, Topic topic});

class _TutorScreenState extends State<TutorScreen> {
  late var plan = widget.plan;
  final text = TextEditingController();
  final scroll = ScrollController();
  final turns = <_Turn>[];
  final saved = <DayTask>{};
  bool busy = false;
  bool menu = false;
  AgahDatabase? get db =>
      widget.store is AgahDatabase ? widget.store as AgahDatabase : null;
  @override
  void dispose() {
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final topic = widget.initial;
    if (topic != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ask(context.t.label(topic), action: topic);
      });
    }
  }

  Future<void> ask(String value, {Topic? action, int? offset}) async {
    if (busy || value.trim().isEmpty) return;
    final t = context.t;
    final message = value.trim();
    final now = DateTime.now();
    final q = action != null
        ? Question(action, offset: offset)
        : Question.parse(message, now, previous: turns.lastOrNull?.topic);
    text.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      menu = false;
    });
    late Answer a;
    try {
      final current = await widget.store.read();
      if (current.profile?.role != plan.profile?.role ||
          current.profile?.language != plan.profile?.language) {
        throw StateError('Profile changed');
      }
      plan = current;
      a = await Advisor(plan, now, db: db, strings: t).reply(q);
    } catch (_) {
      a = Answer(t.errorRead);
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      turns.add((message: message, answer: a, topic: q.topic));
      if (turns.length > 30) {
        final removed = turns.removeAt(0);
        for (final i in removed.answer.items) {
          saved.remove(i.draft);
        }
      }
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> use(Entry row) async {
    if (busy) return;
    final draft = row.draft;
    if (row.page != null && db != null) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ReaderScreen(plan: plan, book: row.page!, store: db!.library),
        ),
      );
    } else if (draft != null && !saved.contains(draft)) {
      final added = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              TaskEditor(plan: plan, store: widget.store, draft: draft),
        ),
      );
      if (added != true || !mounted) return;
      setState(() => saved.add(draft));
      await widget.reload();
      if (!mounted) return;
      plan = await widget.store.read();
      if (mounted) setState(() {});
    }
  }

  Widget options(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final topics = [
      Topic.agenda,
      Topic.plan,
      if (plan.profile!.role.managesGroup) Topic.prepare else Topic.practice,
      Topic.math,
      Topic.tasks,
      Topic.exams,
      Topic.scores,
      Topic.attendance,
      Topic.books,
      if (plan.profile!.role.managesGroup) Topic.practice else Topic.prepare,
    ];
    return LayoutBuilder(
      builder: (ctx, b) {
        final cols = b.maxWidth >= 556
            ? 3
            : b.maxWidth < 270 || MediaQuery.textScalerOf(ctx).scale(14) > 19
            ? 1
            : 2;
        return Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final (i, topic) in topics.indexed)
              SizedBox(
                width: (b.maxWidth - (cols - 1) * 9) / cols,
                child: Material(
                  color: c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(color: c.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: Key('ask-${topic.name}'),
                    onTap: () => ask(t.label(topic), action: topic),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 11,
                      ),
                      child: Row(
                        children: [
                          Builder(
                            builder: (context) {
                              final tone = [
                                c.primary,
                                c.secondary,
                                Theme.of(ctx).brightness == Brightness.dark
                                    ? const Color(0xffc4b0ff)
                                    : const Color(0xff7242cf),
                              ][i % 3];
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  color: tone.withValues(alpha: .10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(7),
                                  child: Icon(
                                    _icons[topic],
                                    size: 20,
                                    color: tone,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.label(topic),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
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
        );
      },
    );
  }

  Widget welcome(BuildContext context) {
    final p = plan.profile!;
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xff1c43af), Color(0xff4840bc)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 26,
                      color: Color(0xff93f6df),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.greeting(p.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  Advisor(plan, DateTime.now(), strings: context.t).intro,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          t.say('Shortcuts', 'دسترسی سریع', 'چټک لاسرسی'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        options(context),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ActionChip(
              key: const Key('ask-tomorrow'),
              label: Text(t.forTomorrow),
              onPressed: () =>
                  ask(t.forTomorrow, action: Topic.agenda, offset: 1),
            ),
            ActionChip(
              key: const Key('ask-next'),
              label: Text(t.upNext),
              onPressed: () => ask(t.upNext, action: Topic.next),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          t.aboutTutor,
          style: TextStyle(
            color: c.onSurfaceVariant,
            fontSize: 13,
            height: 1.65,
          ),
        ),
      ],
    );
  }

  Widget composer(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 7, 14, 12),
      child: Row(
        children: [
          if (turns.isNotEmpty)
            IconButton(
              key: const Key('quick-menu'),
              tooltip: t.label(Topic.help),
              onPressed: busy
                  ? null
                  : () => setState(() {
                      FocusScope.of(context).unfocus();
                      menu = !menu;
                    }),
              icon: Icon(
                menu ? Icons.close_rounded : Icons.grid_view_rounded,
                color: c.primary,
              ),
            ),
          Expanded(
            child: TextField(
              key: const Key('ask-text'),
              controller: text,
              onSubmitted: (v) => ask(v),
              textInputAction: TextInputAction.send,
              minLines: 1,
              maxLines: 3,
              maxLength: 240,
              decoration: InputDecoration(
                hintText: t.hintQuestion,
                counterText: '',
                hintStyle: const TextStyle(fontSize: 14),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('send-question'),
            tooltip: t.questionAction,
            onPressed: busy ? null : () => ask(text.text),
            style: IconButton.styleFrom(
              backgroundColor: ocean,
              foregroundColor: Colors.white,
              minimumSize: const Size(46, 46),
            ),
            icon: const Icon(Icons.send_rounded, size: 21),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (MediaQuery.sizeOf(context).width > 360) const _Star(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.advisor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  if (MediaQuery.textScalerOf(context).scale(14) < 19)
                    Text(
                      t.disconnected,
                      style: TextStyle(
                        color: c.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (turns.isNotEmpty)
            IconButton(
              key: const Key('clear-chat'),
              tooltip: t.freshChat,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: busy
                  ? null
                  : () => setState(() {
                      turns.clear();
                      saved.clear();
                      menu = false;
                      text.clear();
                    }),
            ),
          IconButton(
            key: const Key('about-assistant'),
            tooltip: t.label(Topic.help),
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                scrollable: true,
                title: Text(t.advisor),
                content: Text(t.aboutTutor),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(t.back),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              children: [
                Expanded(
                  child: turns.isEmpty
                      ? welcome(context)
                      : menu
                      ? ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            options(context),
                            TextButton(
                              onPressed: () => ask(
                                t.forTomorrow,
                                action: Topic.agenda,
                                offset: 1,
                              ),
                              child: Text(t.forTomorrow),
                            ),
                            TextButton(
                              onPressed: () =>
                                  ask(t.upNext, action: Topic.next),
                              child: Text(t.upNext),
                            ),
                          ],
                        )
                      : ListView.builder(
                          reverse: true,
                          controller: scroll,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                          itemCount: turns.length,
                          itemBuilder: (_, i) {
                            final entry = turns[turns.length - 1 - i];
                            return _Exchange(
                              key: ObjectKey(entry.answer),
                              turn: entry,
                              select: use,
                              example: (v) => ask(v),
                              isAdded: (x) =>
                                  saved.contains(x) ||
                                  plan.tasks.any(
                                    (e) =>
                                        e.title == x.title &&
                                        e.minute == x.minute &&
                                        e.dueToday(x.date),
                                  ),
                            );
                          },
                        ),
                ),
                if (busy) const LinearProgressIndicator(minHeight: 2),
                composer(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Exchange extends StatefulWidget {
  const _Exchange({
    super.key,
    required this.turn,
    required this.select,
    required this.example,
    required this.isAdded,
  });
  final _Turn turn;
  final ValueChanged<Entry> select;
  final ValueChanged<String> example;
  final bool Function(DayTask) isAdded;
  @override
  State<_Exchange> createState() => _ExchangeState();
}

class _ExchangeState extends State<_Exchange> {
  int limit = 5;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final a = widget.turn.answer;
    final isMath = widget.turn.topic == Topic.math;
    final typed = widget.turn.message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            margin: const EdgeInsetsDirectional.only(
              start: 28,
              top: 10,
              bottom: 14,
            ),
            decoration: BoxDecoration(
              color: ocean,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Text(
              typed,
              textDirection: RegExp(r'^[0-9۰-۹٠-٩x(.-]').hasMatch(typed)
                  ? TextDirection.ltr
                  : null,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Surface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _Star(size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        a.title,
                        textDirection: isMath && a.math.isNotEmpty
                            ? TextDirection.ltr
                            : null,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: c.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (a.text.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Caption(a.text),
                ],
                if (a.math.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.secondary.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: SelectableText(
                        a.math.join('\n'),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.75,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
                for (final (index, item) in a.items.take(limit).indexed) ...[
                  const Divider(height: 22),
                  InkWell(
                    key: Key('result-$index'),
                    onTap: item.page == null ? null : () => widget.select(item),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (item.detail.isNotEmpty) Caption(item.detail),
                            ],
                          ),
                        ),
                        if (item.page != null)
                          Icon(
                            Icons.open_in_new_rounded,
                            color: c.primary,
                            size: 19,
                          ),
                      ],
                    ),
                  ),
                  if (item.draft != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: Key('take-$index'),
                        onPressed: widget.isAdded(item.draft!)
                            ? null
                            : () => widget.select(item),
                        icon: Icon(
                          widget.isAdded(item.draft!)
                              ? Icons.check_circle_outline
                              : Icons.add_task_rounded,
                        ),
                        label: Text(
                          widget.isAdded(item.draft!) ? t.added : t.startDraft,
                        ),
                      ),
                    ),
                ],
                if (a.items.length > limit)
                  TextButton(
                    onPressed: () => setState(() => limit += 5),
                    child: Text(t.moreLines),
                  ),
                if (a.quiz) ...[
                  const SizedBox(height: 12),
                  for (final kind in Exercise.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: OutlinedButton.icon(
                        key: Key('quiz-${kind.name}'),
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(builder: (_) => QuizScreen(kind)),
                        ),
                        icon: Icon(
                          kind == Exercise.english
                              ? Icons.translate
                              : Icons.functions,
                        ),
                        label: Text(t.topic(kind)),
                      ),
                    ),
                ],
                if (a.examples.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 3,
                    children: [
                      for (final v in a.examples)
                        ActionChip(
                          label: Text(
                            v,
                            textDirection: isMath ? TextDirection.ltr : null,
                          ),
                          onPressed: () => widget.example(v),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
