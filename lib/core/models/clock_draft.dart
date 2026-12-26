import 'package:flutter/widgets.dart';

import 'planner.dart';

String normalizedDigits(String value) => value.replaceAllMapped(
  RegExp('[۰-۹٠-٩]'),
  (m) => (m[0]!.codeUnitAt(0) & 15).toString(),
);

// Time is only converted for editing. Stored values stay in minutes from midnight.
class ClockDraft {
  ClockDraft([int? initial, this.endOfDay = false]) {
    if (initial != null) setMinutes(initial);
  }
  final hour = TextEditingController();
  final minute = TextEditingController();
  final bool endOfDay;
  bool _twelve = false;
  bool pm = false;
  bool get empty => hour.text.isEmpty && minute.text.isEmpty;
  int? get value {
    final h = int.tryParse(normalizedDigits(hour.text));
    final m = int.tryParse(normalizedDigits(minute.text));
    if (h == null ||
        h < 0 ||
        hour.text.length > 2 ||
        m == null ||
        m < 0 ||
        m > 59 ||
        minute.text.length != 2) {
      return null;
    }
    if (!_twelve) {
      return parseClock('${hour.text}:${minute.text}', allowEndOfDay: endOfDay);
    }
    if (h < 1 || h > 12) return null;
    final n = (h % 12 + (pm ? 12 : 0)) * 60 + m;
    return endOfDay && n == 0 ? 1440 : n;
  }

  void format(bool twelve) {
    if (_twelve == twelve) return;
    final n = value;
    _twelve = twelve;
    if (n != null) setMinutes(n);
  }

  void setMinutes(int n) {
    assert(n >= 0 && (n < 1440 || (endOfDay && n == 1440)));
    pm = n % 1440 >= 720;
    final h = n ~/ 60;
    hour.text = (_twelve ? (h + 11) % 12 + 1 : h).toString().padLeft(2, '0');
    minute.text = (n % 60).toString().padLeft(2, '0');
  }

  bool paste(String text) {
    final match = RegExp(r'^([0-9]{1,2}):?([0-9]{2})$')
        .firstMatch(normalizedDigits(text));
    if (match == null) return false;
    final h = int.parse(match[1]!);
    final n = parseClock(text, allowEndOfDay: endOfDay);
    if (_twelve && (h == 0 || h > 12) && n != null) {
      setMinutes(n);
    } else {
      hour.text = match[1]!;
      minute.text = match[2]!;
    }
    return true;
  }

  void clear() {
    hour.clear();
    minute.clear();
    pm = false;
  }

  void dispose() {
    hour.dispose();
    minute.dispose();
  }
}
