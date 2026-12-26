import '../../core/localization/strings.dart';
import 'intent.dart';

enum MathIssue { syntax, zero, complex, large }

class Worked {
  const Worked(this.result, this.steps, {this.note = '', this.error});
  final String result, note;
  final List<String> steps;
  final MathIssue? error;
}

// Bounded rational arithmetic. The cap keeps intermediate products exact
// on JavaScript as well as native Dart. No evaluation of executable text.
class _Q {
  final int n, d;
  const _Q._(this.n, this.d);
  factory _Q(int n, [int d = 1]) {
    if (d == 0) throw MathIssue.zero;
    final div = n.gcd(d) * (d < 0 ? -1 : 1);
    n ~/= div;
    d ~/= div;
    if (n.abs() > 10000000 || d > 10000000) throw MathIssue.large;
    return _Q._(n, d);
  }
  _Q operator +(_Q o) => _Q(n * o.d + o.n * d, d * o.d);
  _Q operator -(_Q o) => _Q(n * o.d - o.n * d, d * o.d);
  _Q operator *(_Q o) => _Q(n * o.n, d * o.d);
  _Q operator /(_Q o) => _Q(n * o.d, d * o.n);
  bool get zero => n == 0;
  @override
  String toString() => d == 1 ? '$n' : '$n/$d';
}

class _Linear {
  final _Q a, b;
  _Linear(this.a, this.b);
  _Linear.number(_Q v) : a = _Q(0), b = v;
  _Linear operator +(_Linear v) => _Linear(a + v.a, b + v.b);
  _Linear operator -(_Linear v) => _Linear(a - v.a, b - v.b);
  _Linear operator *(_Linear v) {
    if (!a.zero && !v.a.zero) throw MathIssue.complex;
    return _Linear(a * v.b + b * v.a, b * v.b);
  }

  _Linear operator /(_Linear v) {
    if (!v.a.zero) throw MathIssue.complex;
    return _Linear(a / v.b, b / v.b);
  }

  @override
  String toString() {
    if (a.zero) return '$b';
    final x = a.d == 1 && a.n.abs() == 1 ? (a.n < 0 ? '-x' : 'x') : '${a}x';
    return b.zero ? x : '$x ${b.n < 0 ? "−" : "+"} ${_Q(b.n.abs(), b.d)}';
  }
}

class _Reader {
  _Reader(this.s, this.log);
  final String s;
  final List<String> log;
  bool commonDenominator = false;
  int operations = 0;
  int pos = 0;
  String get c => pos < s.length ? s[pos] : '';
  _Linear read() {
    final answer = expression();
    if (c != '') throw MathIssue.syntax;
    return answer;
  }

  _Linear expression() {
    var a = term();
    while (c == '+' || c == '-') {
      final op = c;
      pos++;
      final b = term();
      a = show(a, op == '+' ? '+' : '−', b, op == '+' ? a + b : a - b);
    }
    return a;
  }

  _Linear term() {
    var a = atom();
    while (c == '*' || c == '/' || c == 'x' || c == '(') {
      final op = c;
      if (op == '*' || op == '/') pos++;
      final b = atom();
      a = show(a, op == '/' ? '÷' : '×', b, op == '/' ? a / b : a * b);
    }
    return a;
  }

  _Linear atom() {
    if (c == '-' || c == '+') {
      final sign = c;
      pos++;
      final v = atom();
      return sign == '-' ? _Linear.number(_Q(0)) - v : v;
    }
    if (c == 'x') {
      pos++;
      return _Linear(_Q(1), _Q(0));
    }
    if (c == '(') {
      pos++;
      final v = expression();
      if (c != ')') throw MathIssue.syntax;
      pos++;
      return v;
    }
    final m = RegExp(r'(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)').matchAsPrefix(s, pos);
    if (m == null) throw MathIssue.syntax;
    pos = m.end;
    final parts = m[0]!.split('.');
    if (parts.first.length > 8 || parts.length > 1 && parts.last.length > 6) {
      throw MathIssue.large;
    }
    final n = int.parse(parts.join());
    final d = parts.length == 1 ? 1 : int.parse('1${"0" * parts.last.length}');
    return _Linear.number(_Q(n, d));
  }

  _Linear show(_Linear l, String op, _Linear r, _Linear result) {
    String group(_Linear v) =>
        !v.a.zero && !v.b.zero || v.toString().startsWith('-') ? '($v)' : '$v';
    if (++operations > 20) throw MathIssue.large;
    final expr = '${group(l)} $op ${group(r)}';
    if (expr == '$result' || (op == '×' && l.a.zero && r.toString() == 'x')) {
      return result;
    }
    if ((op == '+' || op == '−') && l.a.zero && r.a.zero && l.b.d != r.b.d) {
      commonDenominator = true;
      final d = (l.b.d ~/ l.b.d.gcd(r.b.d)) * r.b.d;
      String equivalent(_Q q) {
        final text = '${q.n * (d ~/ q.d)}/$d';
        return q.n < 0 ? '($text)' : text;
      }

      final expanded = '${equivalent(l.b)} $op ${equivalent(r.b)}';
      log.add('$expr = $expanded');
      log.add('$expanded = $result');
    } else {
      log.add('$expr = $result');
    }
    return result;
  }
}

Worked solve(String raw, Strings t) {
  String say(String en, String fa, String ps) => t.say(en, fa, ps);
  final log = <String>[];
  try {
    var s = numbers(raw)
        .toLowerCase()
        .replaceAll('÷', '/')
        .replaceAll('×', '*')
        .replaceAll('−', '-')
        .replaceAll('٪', '%')
        .replaceFirst(
          RegExp(
            r'^(?:solve|calculate|حل کن|حساب کن|معادله|حل|محاسبه کن|حساب وکړه|حل کړه)\s*[:：]?\s*',
          ),
          '',
        )
        .replaceFirst(
          RegExp(
            r'\s*(?:را حل کن|را حساب کن|څو کیږي|چند است|چند میشود|چند می‌شود)?[؟?]?\s*$',
          ),
          '',
        )
        .trim();
    if (s.length > 90) throw MathIssue.large;
    final pct = RegExp(
      r'^(\d+(?:\.\d+)?)\s*(?:%|فیصد|درصد|سلنه|percent)\s*(?:of|از|د|\*)?\s*(\d+(?:\.\d+)?)$',
    ).firstMatch(s);
    if (pct != null) {
      s = '${pct[2]}*${pct[1]}/100';
    }
    if (RegExp(r'\d\s+\d').hasMatch(s)) throw MathIssue.syntax;
    s = s.replaceAll(RegExp(r'\s+'), '');
    final sides = s.split('=');
    if (sides.length > 2 || (s.contains('x') && sides.length == 1)) {
      throw MathIssue.syntax;
    }
    final reader = _Reader(sides.first, log);
    final left = reader.read();
    if (sides.length == 1) {
      if (log.isEmpty) throw MathIssue.syntax;
      return Worked(
        '$left',
        log,
        note: pct != null
            ? say(
                'Multiply by the percentage, then divide by 100.',
                'عدد را در مقدار فیصد ضرب کن و بر ۱۰۰ تقسیم کن.',
                'عدد د سلنې په شمېر ضرب کړئ او پر ۱۰۰ یې ووېشئ.',
              )
            : reader.commonDenominator
            ? say(
                'Find a common denominator. Add or subtract the numerators, then simplify.',
                'مخرج مشترک پیدا کن. صورت‌ها را جمع یا تفریق کن و کسر را ساده بساز.',
                'ګډ مخرج پیدا کړئ. صورتونه جمع یا تفریق کړئ او کسر ساده کړئ.',
              )
            : say(
                'Start inside parentheses. Multiply and divide before adding and subtracting.',
                'اول قوس‌ها را حل کن. ضرب و تقسیم پیش از جمع و تفریق انجام می‌شوند.',
                'لومړی قوسونه حل کړئ. ضرب او تقسیم تر جمع او تفریق مخکې کېږي.',
              ),
      );
    }
    final right = _Reader(sides.last, log).read();
    final a = left.a - right.a, b = right.b - left.b;
    log.add('$left = $right');
    if (!left.b.zero || !right.a.zero) {
      String subtract(String x, _Q v, {bool variable = false}) {
        if (v.zero) return x;
        final n = _Q(v.n.abs(), v.d);
        final amount = variable ? _Linear(n, _Q(0)).toString() : '$n';
        return '$x ${v.n < 0 ? "+" : "−"} $amount';
      }

      final lhs = subtract(
        '${_Linear(left.a, _Q(0))}',
        right.a,
        variable: true,
      );
      final rhs = subtract('${right.b}', left.b);
      log.add('$lhs = $rhs');
    }
    if (a.zero) {
      log.add('0 = $b');
      return Worked(
        b.zero
            ? say('Always true', 'همیشه درست است', 'تل سمه ده')
            : say('No solution', 'جواب ندارد', 'حل نه لري'),
        log,
      );
    }
    if (!left.b.zero || !right.a.zero) {
      log.add('${_Linear(a, _Q(0))} = $b');
    }
    final answer = b / a;
    if (a.n != a.d) log.add('x = ($b) ÷ ($a)');
    if (log.last != 'x = $answer') log.add('x = $answer');
    final check = left.a * answer + left.b;
    log.add('$check = ${right.a * answer + right.b}');
    return Worked(
      'x = $answer',
      log,
      note: say(
        'Collect the x terms on one side and constants on the other. Divide by the coefficient of x, then check both sides.',
        'جمله‌های دارای x را یک طرف و عددهای ثابت را طرف دیگر جمع کن. دو طرف را بر ضریب x تقسیم کن و جواب را امتحان کن.',
        'د x لرونکي حدونه یوې خوا او ثابت عددونه بلې خوا ته یوسئ. دواړه خواوې د x پر ضریب ووېشئ او ځواب وازمویئ.',
      ),
    );
  } on MathIssue catch (e) {
    return Worked(
      switch (e) {
        MathIssue.zero => say(
          'Division by zero is undefined.',
          'تقسیم بر صفر تعریف نشده است.',
          'پر صفر وېش تعریف شوی نه دی.',
        ),
        MathIssue.complex => say(
          'Try a linear equation in x.',
          'یک معادلهٔ خطی با x بنویس.',
          'په x کې خطي معادله ولیکئ.',
        ),
        MathIssue.large => say(
          'Try smaller numbers or a shorter expression.',
          'عدد کوچک‌تر یا عبارت کوتاه‌تری بنویس.',
          'کوچني عددونه یا لنډ عبارت ولیکئ.',
        ),
        MathIssue.syntax => say(
          'Check the numbers, signs and parentheses.',
          'عددها، علامت‌ها و قوس‌ها را بررسی کن.',
          'عددونه، نښې او قوسونه وګورئ.',
        ),
      },
      const [],
      error: e,
    );
  }
}
