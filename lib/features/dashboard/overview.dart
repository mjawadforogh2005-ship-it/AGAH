import 'package:material_ui/material_ui.dart';

import '../../app/calendar_picker.dart';

import '../../app/theme.dart' show iconFor;

import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';
import '../daily/labels.dart';

class TodayOverview extends StatelessWidget {
  const TodayOverview({
    super.key,
    required this.plan,
    required this.now,
    required this.openLesson,
  });
  final Planner plan;
  final DateTime now;
  final ValueChanged<Lesson?> openLesson;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = Theme.of(context).colorScheme;
    final profile = plan.profile!;
    final today = plan.onDay(now.weekday);
    final current = plan.current(now);
    final next = plan.following(now);
    final focus = current ?? next?.lesson;
    final nextDay = next?.start;
    final nextToday = nextDay != null && dateKey(nextDay) == dateKey(now);
    final wait = nextDay?.difference(onDate(now, minuteOf(now))).inMinutes;
    final date =
        '${t.day(now.weekday)}${t.lang == Language.en ? "," : "،"} ${t.calendarDay(now)}';
    final detail = [
      profile.position.isEmpty ? t.role(profile.role) : profile.position,
      if (profile.affiliation.isNotEmpty) profile.affiliation,
      ...profile.grades.map(t.grade),
    ].join(' · ');
    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.greeting(profile.name),
          key: const Key('greeting'),
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(iconFor(profile.role), size: 18, color: colors.primary),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                detail,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final calendar = TextButton(
      key: const Key('calendar-settings'),
      onPressed: () => chooseCalendar(context, now),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today_rounded,
            color: colors.onSurfaceVariant,
            size: 17,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              date,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const Icon(Icons.expand_more_rounded, size: 20),
        ],
      ),
    );
    final caption = current != null
        ? '${t.remainingLabel} · ${t.duration(current.end - minuteOf(now))}'
        : next == null
        ? t.weeklyHint
        : nextToday
        ? t.until(wait!)
        : '${t.day(next.start.weekday)} · ${t.shortDate(next.start, now)}';
    final duration = today.fold<int>(0, (n, l) => n + l.minutes);
    final admin = profile.role.flexible;
    final add = admin
        ? t.say('Add activity', 'افزودن فعالیت', 'فعالیت زیاتول')
        : t.say('Add lesson', 'افزودن درس', 'درس زیاتول');
    final emptyHint = admin
        ? t.say(
            'Add your first weekly activity',
            'اولین فعالیت هفته را ثبت کن',
            'د اوونۍ لومړی فعالیت ثبت کړئ',
          )
        : t.say(
            'Add your first weekly lesson',
            'اولین درس هفته را ثبت کن',
            'د اوونۍ لومړی درس ثبت کړئ',
          );
    final title = t.say('My timetable', 'تقسیم اوقات من', 'زما مهالوېش');
    return LayoutBuilder(
      builder: (context, b) {
        final wide =
            b.maxWidth >= 620 &&
            MediaQuery.textScalerOf(context).scale(15) <= 19;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  Expanded(flex: 3, child: greeting),
                  const SizedBox(width: 18),
                  Flexible(
                    flex: 2,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: calendar,
                    ),
                  ),
                ],
              )
            else ...[
              calendar,
              const SizedBox(height: 6),
              greeting,
            ],
            const SizedBox(height: 15),
            _ScheduleSurface(
              wide: wide,
              child: focus == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: wide ? 28 : 23,
                            fontWeight: FontWeight.w900,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          emptyHint,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xffd8edff),
                          ),
                        ),
                        const SizedBox(height: 23),
                        FilledButton(
                          key: const Key('focus-session'),
                          onPressed: () => openLesson(null),
                          style: FilledButton.styleFrom(
                            backgroundColor: _seafoam,
                            foregroundColor: _ink,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            minimumSize: const Size(0, 49),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.add_rounded,
                                size: 23,
                                color: _ink,
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  add,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 5,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    current == null ? t.upNext : t.now,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: _seafoam,
                                    ),
                                  ),
                                  Text(
                                    caption,
                                    style: const TextStyle(
                                      color: Color(0xffd8edff),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const Key('focus-session'),
                              onPressed: () => openLesson(focus),
                              tooltip: t.editLesson,
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0x22ffffff),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 20),
                            ),
                          ],
                        ),
                        Text(
                          [
                            focus.title,
                            if (focus.group.isNotEmpty) focus.group,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: wide ? 28 : 21,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.span(focus.start, focus.end),
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: wide ? 18 : 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (current != null) ...[
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value:
                                (minuteOf(now) - current.start) /
                                current.minutes,
                            borderRadius: BorderRadius.circular(5),
                            minHeight: 5,
                            backgroundColor: Colors.white24,
                            color: _seafoam,
                          ),
                          if (next != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Text(
                                '${t.upNext} · ${next.lesson.title} · ${nextToday ? "" : t.shortDate(next.start, now)} ${t.time(next.lesson.start)}',
                              ),
                            ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          [
                            t.agenda(profile.role),
                            if (today.isEmpty)
                              t.freeToday
                            else
                              t.count(today.length),
                            if (duration > 0) t.duration(duration),
                            if (current == null &&
                                today.isNotEmpty &&
                                next != null &&
                                !nextToday)
                              t.finished,
                          ].join('  ·  '),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xffd8edff),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
              onTap: () => openLesson(focus),
            ),
          ],
        );
      },
    );
  }
}

const _seafoam = Color(0xff72f5d7);
const _ink = Color(0xff051d42);

class _ScheduleSurface extends StatelessWidget {
  const _ScheduleSurface({
    required this.child,
    required this.wide,
    required this.onTap,
  });
  final Widget child;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: _ink,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(23),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _Tide(rtl: rtl, night: night),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            // The visible add/edit control is the single keyboard and screen-reader target.
            child: InkWell(
              canRequestFocus: false,
              excludeFromSemantics: true,
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 26 : 17,
                  vertical: wide ? 22 : 17,
                ),
                child: DefaultTextStyle(
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.48,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft curves sit at the trailing edge, away from the start of the title.
class _Tide extends CustomPainter {
  const _Tide({required this.rtl, required this.night});
  final bool rtl;
  final bool night;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (!rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: night
              ? const [Color(0xff0c2052), Color(0xff02193b)]
              : const [Color(0xff153775), Color(0xff052855)],
        ).createShader(bounds),
    );
    final glow = Rect.fromCircle(
      center: Offset(0, size.height * .73),
      radius: size.width * .6,
    );
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xe3006566), Color(0x00006468)],
        ).createShader(glow),
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    for (var i = 0; i < 3; i++) {
      final start = size.height * (.19 + i * .148);
      final radius = size.width * (.44 - i * .075);
      pen.shader = LinearGradient(
        colors: [
          Color.fromARGB(163 - i * 32, 47, 232, 207),
          const Color(0x002fe8cf),
        ],
      ).createShader(Rect.fromLTWH(0, 0, radius, size.height));
      canvas.drawPath(
        Path()
          ..moveTo(0, start)
          ..cubicTo(
            radius * .46,
            start + size.height * .045,
            radius * .9,
            start + size.height * .26,
            radius,
            size.height * 1.1,
          ),
        pen,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Tide old) => rtl != old.rtl || night != old.night;
}
