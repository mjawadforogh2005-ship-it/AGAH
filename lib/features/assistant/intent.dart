import 'dart:math' as math;

import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';

enum Topic {
  agenda,
  next,
  tasks,
  exams,
  plan,
  scores,
  attendance,
  books,
  prepare,
  practice,
  math,
  help,
}

String normalize(String raw) => raw
    .toLowerCase()
    .replaceAll(RegExp('[يى]'), 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(RegExp('[\u064b-\u065f\u0670ـ]'), '')
    .replaceAll(RegExp('[‌‍]'), '')
    .replaceAll(RegExp(r'[^a-z0-9\u0620-\u06ff ]|[،؛؟]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String numbers(String raw) {
  var s = raw;
  for (var i = 0; i <= 9; i++) {
    s = s.replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i').replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
  }
  return s.replaceAll('٫', '.');
}

const _samples = <Topic, String>{
  Topic.agenda: 'today|tomorrow|schedule|timetable|today schedule|classes today|what do i have tomorrow|which subjects do i teach|my lessons|today classes|امروز|فردا|برنامه امروز|تقسیم اوقات|امروز چی دارم|چه درس دارم|چه مضامینی دارم|فردا چه تدریس کنم|جلسات|درس هایم|برنامه درسی|ساعت درسی|مهالوېش|نن|سبا|نن کوم درسونه لرم|سبا څه لرم|درسونه|مضمونونه',
  Topic.next: 'next lesson|next class|what is next|next session|next subject|current class|now teaching|درس بعدی|جلسه بعدی|صنف بعدی|بعدی|الان چه درس دارم|حالا چی درس است|درس فعلی|درس بعدیم چیست|راتلونکی درس|بل درس|اوسنی درس',
  Topic.tasks: 'homework|assignments|pending tasks|what is overdue|my tasks|deadlines|unfinished work|things to do|تکالیف|وظایف|وظایفم|وظیفه|کارخانگی|کار خانگی|کارهای عقب افتاده|کدام کارها مانده|وظیفه هایم|کارهای باقی مانده|دندې|کورنی کار|پاتې دندې|ځنډېدلې دندې',
  Topic.exams: 'exams|exam dates|upcoming tests|my next exam|when is my test|quiz dates|امتحان|امتحانات|امتحانم|امتحان بعدی|امتحان هایم|امتحانات من کی است|تاریخ امتحان|آزمون بعدی|ازموینې|ازموینه|راتلونکې ازموینه کله ده',
  Topic.plan: 'study plan|plan my day|what should i study|what to study first|free time|when can i study|make a revision plan|help me revise|priorities|برنامه مطالعه|پلان مطالعه|کی درس بخوانم|امروز چی بخوانم|چه بخوانم|از کجا شروع کنم|اولویت|وقت آزاد|وقت خالی|برنامه ریزی|چه وقت مطالعه کنم|د مطالعې پلان|څه ولولم|وزګار وخت|وخت تنظیم',
  Topic.scores: 'grades|scores|my results|my marks|weakest subject|grade average|which subject needs work|نمرات|نمره|نمراتم|اوسط|اوسط نمرات|نتایج|کدام مضمون ضعیف است|معدل|نمرې|پایلې|اوسط نمرې|کمزوری مضمون',
  Topic.attendance: 'attendance|absent|attendance percentage|absences|how often was i late|حاضری|حاضریم|غیابت|غایب|غیرحاضری|چند روز غایب بودم|فیصدی حاضری|حاضري|غیابتونه|څو ورځې ناسوب وم',
  Topic.books: 'books|my library|find book|notes|my notes|search notes|where did i stop reading|highlights|کتاب|کتابخانه|کتاب هایم|یادداشت|یادداشت هایم|جستجو|نشانه ها|هایلایت|کتابتون|کتابونه|یادښتونه|لټون',
  Topic.prepare: 'lesson plan|plan a lesson|teaching plan|prepare a class|prepare lesson|طرح درس|پلان درسی|طرح تدریس|آمادگی تدریس|پلان تدریس|تدریس را آماده کن|درسي پلان|د تدریس پلان|د درس پلان',
  Topic.practice: 'practice|quiz|give me a quiz|math quiz|practice questions|english practice|exercises|quiz me|تمرین|سوال بساز|سوالات تمرینی|آزمون تمرینی|تمرین ریاضی|تمرین انگلیسی|کوئیز|کوییز|تمرین بده|تمرینونه|پوښتنې|تمرین راکړه',
  Topic.math: 'math|solve|fractions|percentage|equations|calculate|ریاضی|ریاضیات|حل معادله|کسر|فیصد|محاسبه|حساب|معادله|ریاضي|حساب وکړه|سلنه',
};

// A small nearest-neighbour classifier. Word features preserve exact matches,
// character trigrams match suffixes and minor misspellings. All training examples
// are bundled above. No user text is appended to the index.
class IntentIndex {
  final _documents = <(Topic, Set<String>)>[];
  final _weights = <String, double>{};
  static final shared = IntentIndex();
  IntentIndex() {
    for (final e in _samples.entries) {
      for (final sample in e.value.split('|')) {
        final f = _features(normalize(sample));
        _documents.add((e.key, f));
        for (final k in f) {
          _weights[k] = (_weights[k] ?? 0) + 1;
        }
      }
    }
    _weights.updateAll(
      (k, n) => math
          .pow(1 + math.log((_documents.length + 1) / (n + 1)), 2)
          .toDouble(),
    );
  }
  static Set<String> _features(String s) {
    final out = <String>{};
    for (final w in s.split(' ')) {
      if (w.length < 2) continue;
      out.add('w$w');
      final padded = '^$w~';
      for (var i = 0; i + 3 <= padded.length; i++) {
        out.add('g${padded.substring(i, i + 3)}');
      }
    }
    return out;
  }

  Topic classify(String text) {
    final q = normalize(text);
    final features = _features(q);
    double norm(Set<String> f) =>
        f.fold<double>(0, (s, k) => s + (_weights[k] ?? 8));
    final n = norm(features);
    if (n == 0) return Topic.help;
    var best = .43;
    var result = Topic.help;
    for (final (topic, doc) in _documents) {
      final overlap = doc.intersection(features);
      if (!overlap.any((f) => f.startsWith('w')) && overlap.length < 4) {
        continue;
      }
      final score = norm(overlap) / math.sqrt(n * norm(doc));
      if (score > best) {
        best = score;
        result = topic;
      }
    }
    return result;
  }
}

class Question {
  const Question(this.topic, {this.offset, this.term = '', this.raw = ''});
  final Topic topic;
  final int? offset;
  final String term, raw;
  static Question parse(String raw, DateTime now, {Topic? previous}) {
    final text = numbers(raw).trim();
    final q = normalize(text);
    bool has(String options) => RegExp(
      '(?:^| )(?:$options)'
      r'(?: |$)',
    ).hasMatch(q);
    int? offset;
    if (has('پس فردا|پسفردا|بل سبا|day after tomorrow')) {
      offset = 2;
    } else if (has('فردا|سبا|tomorrow')) {
      offset = 1;
    } else if (has('امروز|نن|today')) {
      offset = 0;
    } else {
      for (final day in [1, 2, 3, 4, 5, 7, 6]) {
        final names = [
          for (final l in Language.values) normalize(Strings(l).day(day)),
          if (day == 2) 'سه شنبه',
          if (day == 3) 'چهار شنبه',
          if (day == 4) 'پنج شنبه',
          if (day == 7) 'یک شنبه',
          if (day == 1) 'دو شنبه',
          [
            'دوشنبه',
            'سه شنبه',
            'چهارشنبه',
            'پنجشنبه',
            'جمعه',
            'شنبه',
            'یکشنبه',
          ][day - 1],
        ];
        if (has(names.join('|'))) {
          offset = (day - now.weekday) % 7;
          break;
        }
      }
    }
    final search = RegExp(r'^(?:find|search|جستجو|جستجوی|لټون)\s+(.+)')
        .firstMatch(q);
    if (search != null) {
      return Question(Topic.books, term: search[1]!, raw: raw);
    }
    if (RegExp(r'\d').hasMatch(text) &&
        RegExp(r'[+*/÷×=٪%−-]|فیصد|درصد|سلنه|percent').hasMatch(text) &&
        !has('نمره|نمرات|grades|marks|حاضری|attendance|تمرین|practice|quiz')) {
      return Question(Topic.math, raw: raw);
    }
    final prep = RegExp(
      r'^(?:lesson plan|teaching plan|طرح درس|پلان تدریس|پلان درسی|پلان درس|درسی پلان|د درس پلان)(?: (?:برای|for))? (.+)',
    ).firstMatch(q);
    Topic? matched;
    if (prep != null ||
        has(
          'lesson plan|teaching plan|طرح درس|پلان تدریس|پلان درسی|پلان درس|درسی پلان|د درس پلان',
        )) {
      matched = Topic.prepare;
    } else if (has('تمرین|کوییز|کوئیز|تمرینونه|practice|quiz|exercises')) {
      matched = Topic.practice;
    } else if (has(
      'focus plan|برنامه تمرکز|د تمرکز پلان|study plan|وقت خالی|پلان مطالعه|برنامه مطالعه|مطالعې پلان|مطالعه کنم|بخوانم|free time|should i study',
    )) {
      matched = Topic.plan;
    } else if (has(
      'attendance|absence|absences|حاضری|حاضریم|غیابت|غیابتونه|غایب',
    )) {
      matched = Topic.attendance;
    } else if (has('grades|marks|scores|نمرات|نمراتم|نمرې|نمره|اوسط نمرات')) {
      matched = Topic.scores;
    } else if (has(
      'exam|exams|test|امتحان|امتحانم|امتحانات|امتحاناتم|امتحانها|امتحانهایم|ازموینه|ازموینې',
    )) {
      matched = Topic.exams;
    } else if (has(
      'tasks|task|homework|assignments|وظایف|وظایفم|کارخانگی|وظیفه|دندې|دنده',
    )) {
      matched = Topic.tasks;
    } else if (has(
      'notes|books|library|کتابها|کتاب|یادداشت|یادداشتها|یادښتونه|کتابونه',
    )) {
      matched = Topic.books;
    } else if (offset != null &&
        has(
          'lesson|class|classes|درس|تدریس|مضامین|مضمون|برنامه|درسونه|مهالوېش|schedule',
        )) {
      matched = Topic.agenda;
    }
    if (offset != null && matched == null) {
      matched = const [Topic.exams, Topic.tasks, Topic.plan].contains(previous)
          ? previous
          : Topic.agenda;
    }
    return Question(
      matched ?? IntentIndex.shared.classify(q),
      offset: offset,
      term: prep?[1] ?? '',
      raw: raw,
    );
  }
}
