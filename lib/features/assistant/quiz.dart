import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/localization/strings.dart';
import '../../app/theme.dart';
import 'tutor.dart';
import 'advisor.dart';

enum Exercise { arithmetic, fractions, percent, algebra, english }

extension QuizText on Strings {
  String topic(Exercise x) => switch (x) {
    Exercise.arithmetic => say('Arithmetic', 'حساب', 'حساب'),
    Exercise.fractions => say('Fractions', 'کسرها', 'کسرونه'),
    Exercise.percent => say('Percentages', 'فیصدی', 'سلنه'),
    Exercise.algebra => say('Equations', 'معادله‌ها', 'معادلې'),
    Exercise.english => say('English', 'انگلیسی', 'انګلیسي'),
  };
}

class Puzzle {
  const Puzzle(this.prompt, this.options, this.key, this.reason);
  final String prompt, key, reason;
  final List<String> options;
}

List<Puzzle> makeQuiz(Exercise topic, Strings t, Random random) {
  String s(String en, String fa, String ps) => t.say(en, fa, ps);
  final output = <Puzzle>[];
  if (topic == Exercise.english) {
    final items = [
      (
        'She ___ to school every day.',
        'goes',
        'go',
        'going',
        'gone',
        s(
          'Use goes with she in the present simple.',
          'در حال ساده برای she از goes استفاده کن.',
          'په ساده اوسني وخت کې له she سره goes راځي.',
        ),
      ),
      (
        'They ___ in class now.',
        'are',
        'is',
        'am',
        'be',
        s(
          'Use are with they.',
          'برای they از are استفاده کن.',
          'له they سره are راځي.',
        ),
      ),
      (
        'We ___ football yesterday.',
        'played',
        'play',
        'playing',
        'plays',
        s(
          'Yesterday points to the past.',
          'Yesterday به گذشته اشاره می‌کند.',
          'Yesterday تېر وخت ښيي.',
        ),
      ),
      (
        'I have ___ orange.',
        'an',
        'a',
        'two',
        'many',
        s(
          'Orange begins with a vowel sound.',
          'واژهٔ orange با صدای مصوت آغاز می‌شود.',
          'د orange پیل په خپلواک غږ دی.',
        ),
      ),
      (
        'Can you ___ this sentence?',
        'read',
        'reads',
        'reading',
        'to read',
        s(
          'Use the base form after can.',
          'بعد از can شکل سادهٔ فعل می‌آید.',
          'تر can وروسته د فعل ساده بڼه راځي.',
        ),
      ),
      (
        'There ___ three books on the desk.',
        'are',
        'is',
        'am',
        'has',
        s(
          'Use are for the plural subject three books.',
          'سه کتاب جمع است.',
          'درې کتابونه جمع دي.',
        ),
      ),
      (
        'I ___ a student.',
        'am',
        'is',
        'are',
        'be',
        s(
          'Pair I with am.',
          'همراه I از am استفاده کن.',
          'له I سره am وکاروئ.',
        ),
      ),
      (
        'He is ___ a letter right now.',
        'writing',
        'write',
        'writes',
        'wrote',
        s(
          'Use is plus the -ing form for an action in progress.',
          'برای کار در جریان، از is و فعل با ing استفاده کن.',
          'د روان کار لپاره له is سره د ing بڼه راځي.',
        ),
      ),
    ]..shuffle(random);
    for (final e in items.take(5)) {
      output.add(
        Puzzle(e.$1, [e.$2, e.$3, e.$4, e.$5]..shuffle(random), e.$2, e.$6),
      );
    }
    return output;
  }
  for (var i = 0; i < 5; i++) {
    final a = 2 + i + random.nextInt(6), b = 2 + random.nextInt(9);
    final x = 2 + random.nextInt(10);
    final question = switch (topic) {
      Exercise.arithmetic => [
        '$a + $b',
        '${a + b} - $a',
        '$a × $b',
        '${a * b} ÷ $a',
        '($a + $b) × 2',
      ][i],
      Exercise.fractions => '${i + 1}/${i + 2} + 1/${b + 1}',
      Exercise.percent => '${[10, 25, 50, 15, 35][i]}% × ${b * 20}',
      Exercise.algebra => '${i + 2}x + $b = ${(i + 2) * x + b}',
      Exercise.english => throw StateError('English quiz already created'),
    };
    final sol = solve(question, t);
    final answer = sol.result.replaceFirst('x = ', '');
    final parts = answer.split('/');
    final d = parts.length == 1 ? 1 : int.parse(parts.last);
    final num = int.parse(parts.first);
    String choice(int n) =>
        n % d == 0 ? '${n ~/ d}' : '${n ~/ n.gcd(d)}/${d ~/ n.gcd(d)}';
    final options = [answer, choice(num + 1), choice(num - 1), choice(num + 2)]
      ..shuffle(random);
    output.add(
      Puzzle(
        t.number(question),
        options.map(t.number).toList(),
        t.number(answer),
        sol.steps.map(t.number).join('\n'),
      ),
    );
  }
  return output;
}

class QuizScreen extends StatefulWidget {
  const QuizScreen(this.topic, {super.key});
  final Exercise topic;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final rng = Random();
  List<Puzzle>? questions;
  final answers = <String>[];
  int index = 0;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final list = questions ??= makeQuiz(widget.topic, t, rng);
    final done = index == list.length;
    final marked = answers.length > index;
    final failed = [
      for (var i = 0; i < answers.length; i++)
        if (list[i].key != answers[i]) i,
    ];
    final p = done ? null : list[index];
    final english = widget.topic == Exercise.english;
    final correct = marked && answers[index] == p?.key;
    return Scaffold(
      appBar: AppBar(title: Text(t.topic(widget.topic))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    done
                        ? t.say('Results', 'نتیجهٔ تمرین', 'د تمرین پایله')
                        : t.say(
                            'Question ${index + 1} of 5',
                            'سوال ${t.number(index + 1)} از ۵',
                            'له ۵ څخه ${t.number(index + 1)} پوښتنه',
                          ),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: answers.length / list.length,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(height: 20),
                  if (p != null) ...[
                    Surface(
                      child: Text(
                        p.prompt,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: english ? 21 : 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final (i, v) in p.options.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: OutlinedButton(
                          key: Key('answer-$i'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            disabledForegroundColor: v == p.key
                                ? c.secondary
                                : v == answers.lastOrNull
                                ? c.error
                                : c.onSurfaceVariant,
                            backgroundColor: marked && v == p.key
                                ? c.secondary.withValues(alpha: .12)
                                : c.surface,
                          ),
                          onPressed: marked
                              ? null
                              : () => setState(() => answers.add(v)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                v,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                                textDirection: TextDirection.ltr,
                              ),
                              if (marked && (v == p.key || v == answers.last))
                                Icon(
                                  v == p.key
                                      ? Icons.check_circle_outline
                                      : Icons.cancel_outlined,
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (marked) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          correct
                              ? t.say('Correct!', 'درست است!', 'سم دی!')
                              : '${t.say("Correct answer", "جواب درست", "سم ځواب")}  ${p.key}',
                          style: TextStyle(
                            color: correct ? c.secondary : c.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        p.reason,
                        textDirection: english ? null : TextDirection.ltr,
                        style: const TextStyle(height: 1.6, fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('next-puzzle'),
                        onPressed: () {
                          scroll.jumpTo(0);
                          setState(() => index++);
                        },
                        child: Text(
                          index == list.length - 1
                              ? t.say(
                                  'See results',
                                  'دیدن نتیجه',
                                  'پایله وګورئ',
                                )
                              : t.say(
                                  'Next question',
                                  'سوال بعدی',
                                  'بله پوښتنه',
                                ),
                        ),
                      ),
                    ],
                  ] else ...[
                    Surface(
                      child: Column(
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            size: 46,
                            color: c.secondary,
                          ),
                          Text(
                            t.number(
                              '${list.length - failed.length} / ${list.length}',
                            ),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Caption(
                            failed.isEmpty
                                ? t.say(
                                    'All correct!',
                                    'همهٔ جواب‌ها درست بود!',
                                    'ټول ځوابونه سم دي!',
                                  )
                                : t.say(
                                    'Review these questions below.',
                                    'این سوال‌ها را دوباره مرور کن.',
                                    'دا پوښتنې بیا وګورئ.',
                                  ),
                            center: true,
                          ),
                        ],
                      ),
                    ),
                    for (final i in failed)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Surface(
                          child: Column(
                            children: [
                              Text(
                                list[i].prompt,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Wrap(
                                spacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    color: c.secondary,
                                    size: 18,
                                  ),
                                  Text(
                                    list[i].key,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(color: c.secondary),
                                  ),
                                ],
                              ),
                              Text(
                                list[i].reason,
                                textDirection: english
                                    ? null
                                    : TextDirection.ltr,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('again'),
                      onPressed: () {
                        scroll.jumpTo(0);
                        setState(() {
                          questions = null;
                          answers.clear();
                          index = 0;
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: Text(
                        t.say('New round', 'تمرین تازه', 'نوی تمرین'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(t.advisor),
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
