import '../../core/models/planner.dart';
import '../../core/storage/database.dart';
import '../../core/storage/library_store.dart';
import '../../core/localization/strings.dart';
import '../daily/labels.dart';
import '../library/labels.dart';
import '../records/labels.dart';
import 'intent.dart';
import 'planning.dart';
import 'tutor.dart';

extension AdvisorLabels on Strings {
  String get advisor => say('Agah tutor', 'دستیار آگاه', 'د آګاه مرستیال');
  String get disconnected => say('Offline', 'آفلاین', 'آفلاین');
  String get hintQuestion => say(
    'Ask about your lessons…',
    'سوال درسی‌ات را بنویس…',
    'درسي پوښتنه ولیکئ…',
  );
  String get practice => say('Practice', 'تمرین', 'تمرین');
  String get coachPlan => say('Focus plan', 'برنامهٔ تمرکز', 'د تمرکز پلان');
  String get lessonPlan => say('Lesson plan', 'طرح درس', 'درسي پلان');
  String get mathTools => say('Solve maths', 'حل ریاضی', 'ریاضي حل کول');
  String get shortHelp => say(
    'Try one of these questions or type a calculation.',
    'یکی از این پرسش‌ها را انتخاب کن یا یک مسئلهٔ ریاضی بنویس.',
    'یوه پوښتنه وټاکئ یا یو حساب ولیکئ.',
  );
  String get notSure => say(
    'I could not match that question.',
    'منظورت را درست نفهمیدم.',
    'په پوښتنه مو پوه نه شوم.',
  );
  String get aboutTutor => say(
    'I use your saved schedule, notes and academic records. I recognise a limited set of questions and work through maths step by step. This chat clears when you leave.',
    'از تقسیم اوقات، یادداشت‌ها و دفتر درسی‌ات استفاده می‌کنم. به پرسش‌های مشخص پاسخ می‌دهم و ریاضی را مرحله‌به‌مرحله حل می‌کنم. با بستن دستیار، گفت‌وگو پاک می‌شود.',
    'ستاسو مهالوېش، یادښتونه او درسي کتابچه کاروم. ټاکلو پوښتنو ته ځواب ورکوم او ریاضي ګام په ګام حل کوم. د مرستیال په تړلو خبرې پاکېږي.',
  );
  String get forTomorrow =>
      say('Tomorrow’s schedule', 'برنامهٔ فردا', 'د سبا مهالوېش');
  String get forToday =>
      say('Today’s schedule', 'برنامهٔ امروز', 'د نن مهالوېش');
  String label(Topic topic) => switch (topic) {
    Topic.agenda => forToday,
    Topic.next => upNext,
    Topic.plan => coachPlan,
    Topic.exams => tab(RegisterPage.exams),
    Topic.scores => average,
    Topic.attendance => rate,
    Topic.books => say('Books & notes', 'کتاب و یادداشت', 'کتاب او یادښت'),
    Topic.tasks => tasks,
    Topic.math => mathTools,
    Topic.practice => practice,
    Topic.prepare => lessonPlan,
    Topic.help => say(
      'What can I ask?',
      'چه پرسیده می‌توانم؟',
      'څه پوښتلی شم؟',
    ),
  };
  String get freshChat => say('Clear chat', 'پاک‌کردن گفت‌وگو', 'خبرې پاکول');
  String get questionAction => say('Send', 'فرستادن', 'لېږل');
  String get untimed => say('No time set', 'بدون ساعت', 'وخت نه دی ټاکل شوی');
  String get startDraft =>
      say('Review task', 'بررسی و ثبت وظیفه', 'دنده کتل او ثبتول');
  String get added => say('Task saved', 'وظیفه ثبت شد', 'دنده ثبت شوه');
  String get errorRead => say(
    'Could not read saved data. Please try again.',
    'خواندن اطلاعات ممکن نشد. دوباره کوشش کن.',
    'معلومات ونه لوستل شول. بیا هڅه وکړئ.',
  );
  String get moreLines => say('Show more', 'نمایش بیشتر', 'نور ښودل');
}

class Entry {
  const Entry(this.title, [this.detail = '', this.draft, this.page]);
  final String title, detail;
  final DayTask? draft;
  final Book? page;
}

class Answer {
  const Answer(
    this.title, {
    this.text = '',
    this.items = const [],
    this.math = const [],
    this.examples = const [],
    this.quiz = false,
  });
  final String title, text;
  final List<Entry> items;
  final List<String> math, examples;
  final bool quiz;
}

class Advisor {
  Advisor(this.plan, this.now, {this.db, Strings? strings})
    : t = strings ?? Strings(plan.profile!.language);
  final Planner plan;
  final DateTime now;
  final Strings t;
  final AgahDatabase? db;
  Role get role => plan.profile!.role;
  String s(String a, String b, String c) => t.say(a, b, c);
  String time(int? n) => n == null ? t.untimed : t.time(n);
  String day(DateTime d) => '${t.day(d.weekday)} · ${t.shortDate(d, now)}';
  String leftToRight(String value) => '\u2066$value\u2069';
  String slot(Lesson l) => leftToRight('${time(l.start)} – ${time(l.end)}');
  String lesson(Lesson l) =>
      [l.title, if (l.group.isNotEmpty) l.group].join(' · ');
  String get intro {
    final current = plan.current(now);
    if (current != null) {
      return '${t.now} · ${lesson(current)} · ${slot(current)}';
    }
    final next = plan.following(now);
    if (next != null) {
      return '${t.upNext} · ${lesson(next.lesson)}\n${day(next.start)} · ${time(next.lesson.start)}';
    }
    final tasks = plan.taskList(TaskView.open, now);
    if (tasks.isNotEmpty) {
      return '${t.tasks} · ${tasks.first.title} · ${t.shortDate(tasks.first.date, now)}';
    }
    return t.shortHelp;
  }

  Future<Answer> reply(Question q) async {
    final date = onDate(now, 0, q.offset ?? 0);
    final title = t.label(q.topic);
    final raw = normalize(q.raw);
    final open = plan.taskList(TaskView.open, now);
    switch (q.topic) {
      case Topic.agenda:
        final entries = <(int, Entry)>[
          for (final l in plan.onDay(date.weekday))
            (
              l.start,
              Entry(
                lesson(l),
                '${slot(l)}${q.offset != null && q.offset != 0
                    ? ""
                    : l.ongoing(now)
                    ? " · ${t.now}"
                    : l.end <= minuteOf(now)
                    ? " · ${t.done}"
                    : ""}',
              ),
            ),
          for (final e in plan.exams.where(
            (e) => dateKey(e.date) == dateKey(date),
          ))
            (
              e.minute ?? 1440,
              Entry(
                e.label,
                '${t.tab(RegisterPage.exams)} · ${time(e.minute)}',
              ),
            ),
          for (final x in open.where((x) => x.dueToday(date)))
            (
              x.minute ?? 1440,
              Entry(x.title, '${t.tasks} · ${time(x.minute)}'),
            ),
        ]..sort((a, b) => a.$1.compareTo(b.$1));
        return Answer(
          day(date),
          text: entries.isEmpty ? t.nothing : t.agenda(role),
          items: [for (final e in entries) e.$2],
        );
      case Topic.next:
        final current = plan.current(now);
        final next = plan.following(now);
        return Answer(
          title,
          text: next == null ? t.weeklyHint : '',
          items: [
            if (current != null)
              Entry(lesson(current), '${t.now} · ${slot(current)}'),
            if (next != null)
              Entry(
                lesson(next.lesson),
                '${day(next.start)} · ${slot(next.lesson)}',
              ),
          ],
        );
      case Topic.exams:
        final list =
            plan.exams
                .where(
                  (e) => q.offset == null
                      ? e.upcoming(now)
                      : dateKey(e.date) == dateKey(date),
                )
                .toList()
              ..sort((a, b) => a.starts.compareTo(b.starts));
        return Answer(
          q.offset == null ? t.coming : '$title · ${day(date)}',
          text: list.isEmpty
              ? s(
                  'No exams scheduled for this period.',
                  'برای این مدت امتحانی ثبت نشده است.',
                  'د دې مودې لپاره ازموینه نشته.',
                )
              : '',
          items: [
            for (final e in list)
              Entry(e.label, '${day(e.date)} · ${time(e.minute)}'),
          ],
        );
      case Topic.tasks:
        final late = RegExp('overdue|عقب|ځنډ').hasMatch(raw);
        final done =
            RegExp('completed|finished|انجام شده|انجامشده|بشپړې')
                .hasMatch(raw) &&
            !RegExp('unfinished').hasMatch(raw);
        final list = plan
            .taskList(
              done
                  ? TaskView.done
                  : late
                  ? TaskView.overdue
                  : TaskView.open,
              now,
            )
            .where((x) => q.offset == null || x.dueToday(date));
        return Answer(
          '$title · ${t.filter(done
              ? TaskView.done
              : late
              ? TaskView.overdue
              : TaskView.open)}',
          text: list.isEmpty ? t.none : '',
          items: [
            for (final x in list)
              Entry(
                x.title,
                [
                  if (x.subject.isNotEmpty) x.subject,
                  if (x.priority) t.priority,
                  if (!x.done && x.late(now)) t.filter(TaskView.overdue),
                  t.shortDate(x.date, now),
                  time(x.minute),
                ].join(' · '),
              ),
          ],
        );
      case Topic.plan:
        final d = q.offset == null && minuteOf(now) >= 20 * 60 + 31
            ? onDate(now, 0, 1)
            : date;
        final slots = focusPlan(plan, now, d, t);
        return Answer(
          '$title · ${t.shortDate(d, now)}',
          text: slots.isEmpty
              ? s(
                  'No suitable 25-minute slot before the deadlines. Try another day.',
                  'تا موعد کارها فرصت مناسب ۲۵ دقیقه‌ای پیدا نشد. یک روز دیگر را امتحان کن.',
                  'تر وروستۍ نېټې د ۲۵ دقیقو مناسب وخت نشته. بله ورځ وازمویئ.',
                )
              : s(
                  '25-minute suggestions. I reserve 60 minutes for timed exams and 25 for timed tasks. Check your availability before saving.',
                  'پیشنهادهای ۲۵ دقیقه‌ای. برای امتحان ساعت‌دار ۶۰ دقیقه و وظیفهٔ ساعت‌دار ۲۵ دقیقه در نظر گرفتم. پیش از ثبت، وقت خودت را بررسی کن.',
                  'د ۲۵ دقیقو وړاندیزونه. د وخت لرونکې ازموینې لپاره ۶۰ او د دندې لپاره ۲۵ دقیقې حسابېږي. له ثبت مخکې وخت وګورئ.',
                ),
          items: [
            for (final x in slots)
              Entry(
                x.draft.title.replaceFirst(RegExp(r'^\[[^\]]+\] '), ''),
                '${leftToRight("${time(x.start)} – ${time(x.end)}")}\n${x.reason}',
                x.draft,
              ),
          ],
        );
      case Topic.scores:
      case Topic.attendance:
        final grades = q.topic == Topic.scores;
        final data = await db!.records.subjectTotals(role);
        final all = data
            .where(
              (x) => grades
                  ? x.totals.graded + x.totals.pending > 0
                  : x.totals.sessions +
                            x.totals.unmarked +
                            x.totals.counts[Presence.excused]! >
                        0,
            )
            .toList();
        final filter = all
            .where(
              (x) =>
                  raw.split(' ').length > 1 &&
                  normalize(x.subject).length > 1 &&
                  ' $raw '.contains(' ${normalize(x.subject)} '),
            )
            .toList();
        final group = filter.isEmpty ? all : filter;
        double value(LearningTotals totals) =>
            (grades ? totals.score : totals.attendance) ?? 2;
        group.sort((a, b) => value(a.totals).compareTo(value(b.totals)));
        String results(LearningTotals a) => grades
            ? '${leftToRight("${t.number(points(a.earned))} / ${t.number(points(a.possible))}")} · ${t.number(a.pending)} ${s("ungraded", "بدون نمره", "بې نمرې")}'
            : '${leftToRight("${t.number(a.attended)} / ${t.number(a.sessions)}")} · ${t.number(a.counts[Presence.absent]!)} ${s("absent", "غایب", "غایب")}';
        return Answer(
          title,
          text: group.isEmpty
              ? (grades ? t.noExams : t.noRoll)
              : grades
              ? s(
                  'Lowest percentages first. Blank marks do not count. A dash means no marks yet.',
                  'فیصدی‌های پایین‌تر اول آمده‌اند. نمرهٔ خالی حساب نمی‌شود. خط تیره یعنی هنوز نمره‌ای ثبت نشده است.',
                  'ټیټې سلنې لومړی دي. تشې نمرې نه شمېرل کېږي. کرښه د نمرې نشتوالی ښيي.',
                )
              : s(
                  'Late arrivals count as present. Excused and unmarked entries are excluded.',
                  'تأخیر حضور حساب می‌شود. رخصتی و موارد ثبت‌نشده در فیصدی نمی‌آیند.',
                  'ناوخته راتګ حاضر دی. رخصتي او تش ځایونه نه شمېرل کېږي.',
                ),
          items: [
            for (final r in group)
              Entry(
                [
                  r.subject,
                  if (r.group.isNotEmpty) r.group,
                  t.percent(grades ? r.totals.score : r.totals.attendance),
                ].join(' · '),
                results(r.totals),
              ),
          ],
        );
      case Topic.books:
        final books = await db!.library.books();
        final rows = <Entry>[];
        bool match(String x) => normalize(x).contains(q.term);
        for (final book in books) {
          if (q.term.isEmpty || match('${book.title} ${book.subject}')) {
            rows.add(
              Entry(
                book.title,
                '${book.subject} · ${t.pageOf(book.page, book.pages)}',
                null,
                book,
              ),
            );
          }
          for (final m in await db!.library.marks(book.id)) {
            if (m.type != MarkType.note || !match(m.body)) continue;
            final target = Book(
              book.id,
              book.title,
              book.subject,
              book.grade,
              book.pages,
              m.page,
              book.size,
              book.opened,
            );
            rows.add(
              Entry(
                m.body,
                '${book.title} · ${t.pageName(m.page)}',
                null,
                target,
              ),
            );
          }
        }
        return Answer(
          title,
          items: rows,
          text: books.isEmpty
              ? t.empty
              : rows.isEmpty
              ? t.none
              : s(
                  'Search titles, subjects and notes with “find algebra”. Tap a result to read.',
                  'برای جستجو در نام کتاب، مضمون و یادداشت‌ها بنویس «جستجو الجبر». روی نتیجه بزن تا صفحه باز شود.',
                  'د کتاب په نوم، مضمون او یادښتونو کې «لټون الجبر» ولیکئ. د لوستلو لپاره پر پایله ووهئ.',
                ),
        );
      case Topic.prepare:
        return teaching(q);
      case Topic.math:
        const examples = ['2x + 3 = 11', '1/2 + 1/3', '15% of 200'];
        if (!RegExp(r'[0-9]').hasMatch(numbers(q.raw))) {
          return Answer(
            title,
            text: s(
              'Enter arithmetic, fractions, percentages or a linear equation in x.',
              'جمع، تفریق، ضرب، تقسیم، کسر، فیصد یا معادلهٔ خطی با x بنویس.',
              'جمع، تفریق، ضرب، تقسیم، کسر، سلنه یا په x کې خطي معادله ولیکئ.',
            ),
            examples: examples,
          );
        }
        final worked = solve(q.raw, t);
        return Answer(
          worked.error == null ? t.number(worked.result) : worked.result,
          text: worked.note,
          math: worked.steps.map(t.number).toList(),
          examples: worked.error == null ? const [] : examples,
        );
      case Topic.practice:
        return Answer(
          title,
          text: s(
            'Pick a topic for five new questions. Answers here do not affect grades.',
            'یک موضوع برای پنج سوال انتخاب کن. نتیجهٔ تمرین در نمرات ثبت نمی‌شود.',
            'د پنځو پوښتنو لپاره یوه موضوع وټاکئ. دا پایلې په نمرو کې نه ثبتېږي.',
          ),
          quiz: true,
        );
      case Topic.help:
        return Answer(
          t.notSure,
          text: t.shortHelp,
          examples: [
            t.forToday,
            t.forTomorrow,
            t.tasks,
            t.average,
            s('Study plan', 'برنامه مطالعه', 'د مطالعې پلان'),
            '3x − 6 = 15',
            t.practice,
          ],
        );
    }
  }

  Answer teaching(Question q) {
    final next = plan.following(now)?.lesson;
    final topic = q.term.isNotEmpty
        ? q.term
        : next?.title ?? (role.teaches ? plan.profile!.detail : '');
    if (topic.isEmpty) {
      return Answer(
        t.lessonPlan,
        text: s(
          'Name the lesson topic.',
          'موضوع درس را هم بنویس.',
          'د درس موضوع هم ولیکئ.',
        ),
        examples: [
          s('Lesson plan fractions', 'طرح درس کسرها', 'درسي پلان کسرونه'),
        ],
      );
    }
    final mins = q.term.isNotEmpty || next == null || next.minutes < 10
        ? 45
        : next.minutes;
    final edges = [0, mins ~/ 9, mins * 4 ~/ 9, mins * 8 ~/ 9, mins];
    final fractions = RegExp('fraction|کسر').hasMatch(normalize(topic));
    final lines = [
      fractions
          ? s(
              'Draw a circle and divide it into four equal parts. Shade one.',
              'یک دایره را چهار قسمت مساوی کن و یک قسمت را رنگ کن.',
              'یوه دایره په څلورو مساوي برخو ووېشئ او یوه برخه رنګه کړئ.',
            )
          : s(
              'Ask what the class already knows about $topic.',
              'بپرس شاگردان از «$topic» چه می‌دانند.',
              'وپوښتئ چې زده‌کوونکي د «$topic» په اړه څه پوهېږي.',
            ),
      fractions
          ? s(
              'Compare one half with two quarters using two equal circles.',
              'با دو دایرهٔ هم‌اندازه نشان بده که یک‌دوم و دوچهارم برابرند.',
              'په دوو یو شان دایرو وښایئ چې نیم او دوه څلورمې سره برابر دي.',
            )
          : s(
              'Model one example of $topic. Pause after each step to ask why.',
              'یک مثال از «$topic» را مرحله‌به‌مرحله توضیح بده و دلیل هر مرحله را بپرس.',
              'د «$topic» یوه بېلګه ګام په ګام وښایئ او دلیل وپوښتئ.',
            ),
      fractions
          ? s(
              'In pairs, draw 3/4 and 6/8 and compare them.',
              'شاگردان دونفری سه‌چهارم و شش‌هشتم را رسم و مقایسه کنند.',
              'زده‌کوونکي دې په جوړو کې ۳/۴ او ۶/۸ رسم او پرتله کړي.',
            )
          : s(
              'Ask pairs to try a second example and explain their method.',
              'شاگردان دونفری مثال دیگری را حل کنند و روش خود را توضیح بدهند.',
              'زده‌کوونکي دې په جوړو کې بله بېلګه حل او خپله لاره روښانه کړي.',
            ),
      fractions
          ? s(
              'Ask for a fraction equal to one half. Example answer: 3/6.',
              'هر نفر یک کسر مساوی نیم بنویسد، مانند سه‌ششم.',
              'هر زده‌کوونکی دې له نیم سره برابر کسر ولیکي، لکه ۳/۶.',
            )
          : s(
              'Each learner writes one takeaway and one question about $topic.',
              'هر شاگرد یک نکته و یک سوال دربارهٔ «$topic» بنویسد.',
              'هر زده‌کوونکی دې د «$topic» په اړه یو ټکی او یوه پوښتنه ولیکي.',
            ),
    ];
    return Answer(
      '${t.lessonPlan} · $topic',
      text: t.duration(mins),
      items: [
        for (var i = 0; i < 4; i++)
          Entry(
            '${leftToRight("${t.number(edges[i])} – ${t.number(edges[i + 1])}")} ${s("min", "دقیقه", "دقیقې")}',
            lines[i],
          ),
      ],
      examples: fractions
          ? []
          : [s('Lesson plan fractions', 'طرح درس کسرها', 'درسي پلان کسرونه')],
    );
  }
}
