import 'package:flutter/widgets.dart';

import '../models/planner.dart';
import '../models/calendar.dart';

class CalendarScope extends InheritedWidget {
  const CalendarScope({
    super.key,
    required this.value,
    required this.change,
    required super.child,
  });
  final DaySystem value;
  final Future<void> Function(DaySystem) change;
  static CalendarScope? of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<CalendarScope>();
  @override
  bool updateShouldNotify(CalendarScope oldWidget) => value != oldWidget.value;
}

class DeviceOptions extends InheritedWidget {
  const DeviceOptions({
    super.key,
    required this.twelve,
    required this.lockOnLeave,
    required this.change,
    required super.child,
  });
  final bool twelve, lockOnLeave;
  final Future<void> Function(String, bool) change;
  static DeviceOptions? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DeviceOptions>();
  @override
  bool updateShouldNotify(DeviceOptions oldWidget) =>
      oldWidget.twelve != twelve || oldWidget.lockOnLeave != lockOnLeave;
}

extension AgahText on BuildContext {
  Strings get t => Strings(
    Language.values.byName(Localizations.localeOf(this).languageCode),
    CalendarScope.of(this)?.value,
    DeviceOptions.of(this)?.twelve ?? true,
  );
}

class Strings {
  const Strings(this.lang, [this.preference, this.twelve = true]);
  final bool twelve;
  String get timeAndLock => say('Time and lock', 'ساعت و قفل', 'وخت او قلف');
  String get endOfDay => say(
    'Midnight at the end of this day',
    'نیمه‌شب در پایان همین روز',
    'د همدې ورځې په پای کې نیمه شپه',
  );
  String period(bool pm) => pm
      ? say('PM', 'بعد از ظهر', 'له غرمې وروسته')
      : say('AM', 'قبل از ظهر', 'له غرمې مخکې');
  String time(int n) {
    if (!twelve) return '\u2066${number(clock(n))}\u2069';
    final h = (n ~/ 60 + 11) % 12 + 1;
    final digits = number(
      '${h.toString().padLeft(2, "0")}:${(n % 60).toString().padLeft(2, "0")}',
    );
    final pm = n % 1440 >= 720;
    final suffix = pm ? say('PM', 'ب.ظ', 'PM') : say('AM', 'ق.ظ', 'AM');
    return '\u2066$digits\u00a0$suffix\u2069';
  }

  String span(int a, int b) => '\u2066${time(a)} – ${time(b)}\u2069';
  String get checkTime => say(
    'Enter a valid hour and two digits for minutes.',
    'ساعت درست و دقیقهٔ دو رقمی بنویس.',
    'سم ساعت او د دقیقو لپاره دوه شمېرې ولیکئ.',
  );
  final DaySystem? preference;
  DaySystem get calendar =>
      preference ??
      (lang == Language.en ? DaySystem.gregorian : DaySystem.solar);

  final Language lang;

  String say(String en, String fa, String ps) => switch (lang) {
    Language.en => en,
    Language.fa => fa,
    Language.ps => ps,
  };
  String number(Object value) {
    final text = value.toString();
    if (lang == Language.en) return text;
    return text.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
    );
  }

  String role(Role r) => switch (r) {
    Role.pupil => say('School pupil', 'شاگرد مکتب', 'د ښوونځي زده‌کوونکی'),
    Role.teacher => say('School teacher', 'معلم مکتب', 'د ښوونځي ښوونکی'),
    Role.principal => say('General management', 'مدیریت عمومی', 'عمومي مدیریت'),
    Role.custom => say('Personal profile', 'پروفایل شخصی', 'شخصي پېژندڅېره'),
    Role.student => say('University student', 'محصل دانشگاه', 'د پوهنتون محصل'),
    Role.lecturer => say(
      'University lecturer',
      'استاد دانشگاه',
      'د پوهنتون استاد',
    ),
  };
  String roleHelp(Role r) => switch (r) {
    Role.pupil => say(
      'My grade and lessons',
      'صنف و درس‌هایم',
      'زما ټولګی او درسونه',
    ),
    Role.teacher => say(
      'My subjects and teaching hours',
      'مضامین و ساعت‌های تدریسم',
      'زما مضمونونه او تدریسي ساعتونه',
    ),
    Role.principal => say(
      'My position, organisation and groups',
      'سمت، نام اداره و گروه‌هایم',
      'زما دنده، اداره او ډلې',
    ),
    Role.custom => say(
      'My own role and daily plan',
      'عنوان دلخواه و برنامهٔ روزانه‌ام',
      'زما خپل عنوان او ورځنی پلان',
    ),
    Role.student => say(
      'My field of study and classes',
      'رشته و درس‌هایم',
      'زما څانګه او درسونه',
    ),
    Role.lecturer => say(
      'My courses and teaching hours',
      'درس‌ها و ساعت‌های تدریسم',
      'زما درسونه او تدریسي ساعتونه',
    ),
  };
  String detail(Role r) => switch (r) {
    Role.teacher => say('Main subject', 'مضمون اصلی', 'اصلي مضمون'),
    Role.lecturer => say(
      'Main course (optional)',
      'مضمون اصلی (اختیاری)',
      'اصلي مضمون (اختیاري)',
    ),
    Role.student => say(
      'Field of study (optional)',
      'رشتهٔ تحصیلی (اختیاری)',
      'څانګه (اختیاري)',
    ),
    Role.principal || Role.custom => say(
      'Organisation (optional)',
      'نام اداره یا محل کار (اختیاری)',
      'اداره یا کاري ځای (اختیاري)',
    ),
    _ => say('School (optional)', 'نام مکتب (اختیاری)', 'ښوونځی (اختیاري)'),
  };
  String day(int i) => say(
    const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][i - 1],
    const [
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنجشنبه',
      'جمعه',
      'شنبه',
      'یکشنبه',
    ][i - 1],
    const ['دونۍ', 'درېنۍ', 'څلرنۍ', 'پینځنۍ', 'جمعه', 'اونۍ', 'یونۍ'][i - 1],
  );
  String shortDay(int i) => say(
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i - 1],
    const ['دو', 'سه', 'چهار', 'پنج', 'جمعه', 'شنبه', 'یک'][i - 1],
    day(i),
  );
  String grade(int g) =>
      say('Grade $g', 'صنف ${number(g)}', '${number(g)} ټولګی');
  String step(int i) =>
      say('Step $i of 3', 'گام ${number(i)} از ۳', 'له ۳ څخه ${number(i)} ګام');
  String greeting(String n) => say('Hi, $n', 'سلام، $n', 'سلام، $n');
  String get language =>
      say('Choose your language', 'زبانت را انتخاب کن', 'خپله ژبه وټاکئ');
  String get changeLater => say(
    'You can change this from your profile.',
    'بعداً می‌توانی زبان را در پروفایل تغییر بدهی.',
    'وروسته یې په خپل پروفایل کې بدلولای شئ.',
  );
  String get chooseRole =>
      say('How will you use Agah?', 'نقش تو در آگاه چیست؟', 'آګاه څنګه کاروئ؟');
  String get roleInfo => say(
    'Choose the role that fits your week.',
    'نقشی را انتخاب کن که با برنامه‌ات سازگار است.',
    'هغه رول وټاکئ چې له پلان سره مو سمون لري.',
  );
  String get about => say('Your profile', 'پروفایل تو', 'ستاسو پروفایل');
  String get private => say(
    'Use a nickname if you like. No phone number or email is needed.',
    'می‌توانی از نام مستعار استفاده کنی. شمارهٔ تماس و ایمیل لازم نیست.',
    'مستعار نوم هم کارولی شئ. ټیلیفون او برېښنالیک ته اړتیا نشته.',
  );
  String get name => say('Display name', 'نام نمایشی', 'د ښودلو نوم');
  String get gradeOne => say('Your grade', 'صنف تو', 'ستاسو ټولګی');
  String get grades =>
      say('Grades you teach', 'صنف‌های تدریسی', 'کومو ټولګیو ته درس ورکوئ؟');
  String get pickMany => say(
    'Select all that apply.',
    'می‌توانی چند صنف انتخاب کنی.',
    'څو ټولګي ټاکلی شئ.',
  );
  String get selectGrade => say(
    'Select a grade to continue.',
    'حداقل یک صنف را انتخاب کن.',
    'لږ تر لږه یو ټولګی وټاکئ.',
  );
  String get required => say(
    'Please fill in this field.',
    'این خانه را تکمیل کن.',
    'دا برخه ډکه کړئ.',
  );
  String get onward => say('Continue', 'ادامه', 'دوام');
  String get save => say('Save', 'ذخیره', 'خوندي کول');
  String get create => say('Create profile', 'ساخت پروفایل', 'پروفایل جوړول');
  String get cancel => say('Cancel', 'لغو', 'لغوه کول');
  String get back => say('Back', 'برگشت', 'شاته');
  String get edit => say('Edit profile', 'ویرایش پروفایل', 'پروفایل بدلول');
  String get changeNote => say(
    'Changing your role keeps your current timetable.',
    'با تغییر نقش، تقسیم اوقات فعلی‌ات باقی می‌ماند.',
    'د رول په بدلېدو سره اوسنی مهالوېش پاتې کېږي.',
  );
  String get local => say(
    'Saved on this device',
    'ذخیره در همین دستگاه',
    'په همدې وسیله کې خوندي کېږي',
  );
  String get localHelp => say(
    'One local profile per installation. The PIN is shared across its roles.',
    'در این دستگاه یک پروفایل داری. با تغییر نقش، کد ورود ثابت می‌ماند.',
    'په دې وسیله یو پروفایل لرئ. د رول له بدلون سره کوډ نه بدلېږي.',
  );
  String get fail => say(
    'Could not save. Check device storage and try again.',
    'ذخیره نشد. حافظهٔ دستگاه را بررسی کن و دوباره بکوش.',
    'خوندي نه شو. د وسیلې حافظه وګورئ او بیا هڅه وکړئ.',
  );
  String get retry => say('Try again', 'تلاش دوباره', 'بیا هڅه وکړئ');
  String get loadingError => say(
    'Cannot open your local data. Please try again.',
    'اطلاعات محلی باز نشد. دوباره تلاش کن.',
    'ځايي معلومات خلاص نه شول. بیا هڅه وکړئ.',
  );
  String get today => say('Today', 'امروز', 'نن');
  String get week => say('This week', 'این هفته', 'دا اوونۍ');
  String get weekly =>
      say('Weekly timetable', 'تقسیم اوقات هفتگی', 'اوونیز مهالوېش');
  String get now => say('Now', 'در جریان', 'اوس');
  String get next => say('Next', 'بعدی', 'راتلونکی');
  String get done => say('Ended', 'پایان‌یافته', 'پای ته ورسېد');
  String agenda(Role role) => role.teaches
      ? say('Teaching plan', 'برنامهٔ تدریس', 'تدریسي پلان')
      : role.flexible
      ? say('Activities', 'فعالیت‌ها', 'فعالیتونه')
      : say('My classes', 'درس‌های من', 'زما درسونه');
  String count(int n) => say(
    n == 1 ? '1 session' : '$n sessions',
    '${number(n)} جلسه',
    '${number(n)} ناستې',
  );
  String duration(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hour = say('${h}h', '${number(h)} ساعت', '${number(h)} ساعته');
    final minute = say('${m}m', '${number(m)} دقیقه', '${number(m)} دقیقې');
    if (h == 0) return minute;
    if (m == 0) return hour;
    return '$hour ${say("", "و", "او")} $minute'.replaceAll('  ', ' ');
  }

  String get nothing =>
      say('Nothing scheduled', 'برنامه‌ای ثبت نشده', 'مهالوېش تش دی');
  String get weeklyHint => say(
    'Add a session and it will repeat each week.',
    'یک جلسه اضافه کن تا هر هفته در همین روز تکرار شود.',
    'یوه ناسته ورزیاته کړئ چې هره اوونۍ تکرار شي.',
  );
  String get add => say('Add session', 'افزودن جلسه', 'ناسته زیاتول');
  String get editLesson => say('Edit session', 'ویرایش جلسه', 'ناسته بدلول');
  String get repeats =>
      say('Repeats every week', 'هر هفته تکرار می‌شود', 'هره اوونۍ تکرارېږي');
  String get group => say(
    'Class or room (optional)',
    'صنف یا اتاق (اختیاری)',
    'ټولګی یا خونه (اختیاري)',
  );
  String get subject => say('Subject', 'مضمون', 'مضمون');
  String get activity => say('Activity', 'فعالیت', 'فعالیت');
  String get weekday => say('Day of week', 'روز هفته', 'د اوونۍ ورځ');
  String get from => say('Start', 'شروع', 'پیل');
  String get to => say('End', 'پایان', 'پای');
  String get timeHelp => say(
    '24-hour time, for example 08:30',
    'زمان ۲۴ ساعته، مثلاً ۰۸:۳۰',
    '۲۴ ساعته وخت، لکه ۰۸:۳۰',
  );
  String get invalidTime => say(
    'Check both times. End must be after start.',
    'زمان پایان باید پس از شروع و در همان روز باشد.',
    'د پای وخت باید په هماغه ورځ له پیل وروسته وي.',
  );
  String conflict(Lesson s) => say(
    'Overlaps with ${s.title}',
    'با «${s.title}» تداخل دارد',
    'له «${s.title}» سره وخت ګډ دی',
  );
  String get remove => say('Delete session', 'حذف جلسه', 'ناسته ړنګول');
  String get delete => say('Delete', 'حذف', 'ړنګول');
  String get reset =>
      say('Delete local profile', 'حذف پروفایل محلی', 'ځايي پروفایل ړنګول');
  String get confirmReset => say(
    'Your profile, timetable, exams, grades, class lists, attendance, tasks, reminder settings, PDFs, notes and teaching progress will be permanently removed from this device.',
    'پروفایل، تقسیم اوقات، امتحان‌ها، نمرات، فهرست صنف‌ها، حاضری، وظایف، تنظیمات یادآوری، فایل‌های کتابخانه، یادداشت‌ها و پیشرفت تدریس از این دستگاه حذف می‌شوند. بازگردانی ممکن نیست.',
    'پروفایل، مهالوېش، ازموینې، نمرې، د ټولګیو لستونه، حاضري، دندې، د یادونې تنظیمات، کتابونه، یادښتونه او د تدریس پرمختګ له دې وسیلې د تل لپاره ړنګېږي.',
  );
  String get confirmLesson => say(
    'Remove this recurring session from the weekly timetable?',
    'این جلسه از تقسیم اوقات تمام هفته‌ها حذف شود؟',
    'دا تکرارېدونکې ناسته له اوونیز مهالوېش څخه ړنګه شي؟',
  );
}
