/// Calendar conversions for the supported planner interval 1900–2200.
/// Wall dates alone are converted. UTC arithmetic avoids DST transitions.
enum DaySystem {
  solar,
  gregorian,
  lunar;

  static DateTime _civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  DateTime _newYear(int y) {
    if (this == gregorian) return DateTime.utc(y);
    if (this == lunar) {
      // Tabular civil Hijri, Friday epoch, Gregorian 19 July 622.
      return DateTime.utc(
        622,
        7,
        19,
      ).add(Duration(days: 354 * (y - 1) + (11 * y + 3) ~/ 30));
    }
    // Borkowski, 1996. For this range, the only relevant break interval
    // is [1210, 1635). 294 leap years accumulated at its beginning.
    if (y < 1210 || y >= 1635) throw RangeError.range(y, 1210, 1634);
    final elapsed = y - 1210, g = y + 621;
    final solarLeaps = 294 + 8 * (elapsed ~/ 33) + (elapsed % 33 + 3) ~/ 4;
    final leapDays = g ~/ 4 - ((g ~/ 100 + 1) * 3) ~/ 4 - 150;
    return DateTime.utc(g, 3, 20 + solarLeaps - leapDays);
  }

  DateTime _start(int y, int m) {
    if (m == 13) return _newYear(y + 1);
    if (this == gregorian) return DateTime.utc(y, m);
    final n = m - 1;
    final offset = this == solar ? n * 30 + (n < 6 ? n : 6) : n * 29 + m ~/ 2;
    return _newYear(y).add(Duration(days: offset));
  }

  int length(int y, int m) => _start(y, m + 1).difference(_start(y, m)).inDays;

  DateTime date(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > length(year, month)) {
      throw ArgumentError('Invalid date');
    }
    final raw = _start(year, month).add(Duration(days: day - 1));
    return DateTime(raw.year, raw.month, raw.day);
  }

  ({int year, int month, int day}) parts(DateTime date) {
    final d = _civil(date);
    if (this == gregorian) return (year: d.year, month: d.month, day: d.day);
    int y = this == solar
        ? d.year - 621
        : 1 + (d.difference(DateTime.utc(622, 7, 19)).inDays * 30) ~/ 10631;
    if (d.isBefore(_newYear(y))) y--;
    if (!d.isBefore(_newYear(y + 1))) y++;
    var m = 1;
    while (m < 12 && !d.isBefore(_start(y, m + 1))) {
      m++;
    }
    return (year: y, month: m, day: d.difference(_start(y, m)).inDays + 1);
  }
}
