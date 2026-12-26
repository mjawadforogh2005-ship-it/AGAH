import '../../core/models/calendar.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';

extension DailyText on Strings {
  String get tasks => say('Tasks', 'وظایف', 'دندې');
  String get todayTasks =>
      say('Today’s tasks', 'وظایف امروز', 'د نن ورځې دندې');
  String get newTask => say('Add task', 'افزودن وظیفه', 'دنده زیاتول');
  String get editTask => say('Edit task', 'ویرایش وظیفه', 'دنده بدلول');
  String get removeTask => say('Delete task', 'حذف وظیفه', 'دنده ړنګول');
  String get taskName => say('Task title', 'عنوان وظیفه', 'د دندې نوم');
  String placeholder(Role r) => r.teaches
      ? say(
          'Prepare the next lesson',
          'آماده‌سازی درس بعدی',
          'راتلونکی درس چمتو کول',
        )
      : r.flexible
      ? say('Review the timetable', 'بررسی تقسیم اوقات', 'مهالوېش کتل')
      : say(
          'Solve exercises 1–5',
          'حل تمرین‌های ۱ تا ۵',
          'له ۱ تر ۵ تمرینونه حل کول',
        );
  String get category => say(
    'Subject or group (optional)',
    'مضمون یا گروه (اختیاری)',
    'مضمون یا ډله (اختیاري)',
  );
  String get priority => say('Important', 'مهم', 'مهم');
  String get deadline => say('Due date', 'تاریخ انجام', 'د ترسره کولو نېټه');
  String get tomorrow => say('Tomorrow', 'فردا', 'سبا');
  String get dueTime =>
      say('Time (optional)', 'ساعت (اختیاری)', 'وخت (اختیاري)');
  String get dueHelp => say(
    'Use a 24-hour time or leave it blank.',
    'ساعت را به شکل ۲۴ ساعته بنویس یا خالی بگذار.',
    'وخت په ۲۴ ساعته بڼه ولیکئ یا یې تش پرېږدئ.',
  );
  String get lateHint => say(
    'This deadline has passed. The task will be overdue.',
    'این زمان گذشته است. وظیفه در فهرست عقب‌افتاده‌ها می‌آید.',
    'دا وخت تېر شوی. دنده به په ځنډېدلو کې ښکاره شي.',
  );
  String get seeAll => say('View all', 'دیدن همه', 'ټولې وګورئ');
  String get allDone => say(
    'All tasks for today are complete.',
    'همهٔ وظایف امروز انجام شد.',
    'د نن ټولې دندې بشپړې شوې.',
  );
  String get noToday => say(
    'No tasks due today.',
    'برای امروز وظیفه‌ای ثبت نکرده‌ای.',
    'نن کومه دنده نه لرئ.',
  );
  String get none =>
      say('No tasks in this list.', 'این فهرست خالی است.', 'دا لړلیک تش دی.');
  String get finishTask => say('Mark complete', 'انجام شد', 'بشپړه شوه');
  String get reopenTask =>
      say('Reopen task', 'بازگشت به وظایف باقی‌مانده', 'دنده بیا پرانیستل');
  String filter(TaskView v) => switch (v) {
    TaskView.open => say('Open', 'باقی‌مانده', 'پاتې'),
    TaskView.today => today,
    TaskView.later => say('Upcoming', 'آینده', 'راتلونکې'),
    TaskView.overdue => say('Overdue', 'عقب‌افتاده', 'ځنډېدلې'),
    TaskView.done => say('Completed', 'انجام‌شده', 'بشپړې شوې'),
  };
  String lateCount(int n) => say(
    '$n overdue',
    '${number(n)} وظیفهٔ عقب‌افتاده',
    '${number(n)} ځنډېدلې دندې',
  );
  String fraction(int a, int b) => say(
    '$a of $b complete',
    '${number(a)} از ${number(b)} انجام شد',
    'له ${number(b)} څخه ${number(a)} بشپړې شوې',
  );
  String systemName(DaySystem system) => switch (system) {
    DaySystem.solar => say('Solar Hijri', 'هجری شمسی', 'هجري لمریز'),
    DaySystem.gregorian => say('Gregorian', 'میلادی', 'میلادي'),
    DaySystem.lunar => say('Lunar Hijri', 'هجری قمری', 'هجري قمري'),
  };
  String get lunarNote => say(
    'Lunar dates are calculated and may differ from local moon sightings.',
    'تاریخ قمری محاسباتی است و ممکن است با رؤیت محلی ماه فرق کند.',
    'قمري نېټې حسابي دي او ښايي د سیمې د سپوږمۍ له لیدلو سره توپیر ولري.',
  );
  List<String> monthsOf(DaySystem system) => switch (system) {
    DaySystem.solar => say(
      'Hamal Sawr Jawza Saratan Asad Sonbola Mizan Aqrab Qaws Jadi Dalw Hut',
      'حمل ثور جوزا سرطان اسد سنبله میزان عقرب قوس جدی دلو حوت',
      'وری غویی غبرګولی چنګاښ زمری وږی تله لړم لیندۍ مرغومی سلواغه کب',
    ).split(' '),
    DaySystem.lunar => say(
      'Muharram|Safar|Rabi I|Rabi II|Jumada I|Jumada II|Rajab|Shaban|Ramadan|Shawwal|Dhu al-Qadah|Dhu al-Hijjah',
      'محرم|صفر|ربیع‌الاول|ربیع‌الثانی|جمادی‌الاول|جمادی‌الثانی|رجب|شعبان|رمضان|شوال|ذوالقعده|ذوالحجه',
      'محرم|صفر|ربیع الاول|ربیع الثاني|جمادی الاول|جمادی الثاني|رجب|شعبان|رمضان|شوال|ذوالقعده|ذوالحجه',
    ).split('|'),
    DaySystem.gregorian => say(
      'January February March April May June July August September October November December',
      'جنوری فبروری مارچ اپریل می جون جولای اگست سپتمبر اکتوبر نومبر دسمبر',
      'جنوري فبروري مارچ اپرېل مې جون جولای اګست سپتمبر اکتوبر نوامبر دسمبر',
    ).split(' '),
  };

  String calendarDay(DateTime d, [DaySystem? system]) {
    final cal = system ?? calendar;
    final value = cal.parts(d);
    return '${number(value.day)} ${monthsOf(cal)[value.month - 1]} ${number(value.year)}';
  }

  String shortDate(DateTime date, DateTime now) {
    if (dateKey(date) == dateKey(now)) return today;
    if (dateKey(date) == dateKey(onDate(now, 0, 1))) return tomorrow;
    return calendarDay(date);
  }

  String get remainingLabel => say('Time left', 'زمان باقی‌مانده', 'پاتې وخت');
  String until(int m) =>
      say('In ${duration(m)}', '${duration(m)} دیگر', '${duration(m)} وروسته');
  String get upNext => say('Up next', 'جلسهٔ بعدی', 'راتلونکې ناسته');
  String get freeToday =>
      say('No sessions today', 'امروز جلسه نداری', 'نن ناسته نشته');
  String get finished => say(
    'Today’s sessions are over',
    'جلسه‌های امروز تمام شد',
    'د نن ورځې ناستې پای ته ورسېدې',
  );
  String get reminders => say('Reminders', 'یادآوری‌ها', 'یادونې');
  String get lessonBell => say(
    'Session and exam reminders',
    'یادآوری جلسه‌ها و امتحان‌ها',
    'د ناستو او ازموینو یادونې',
  );
  String get taskBell =>
      say('Timed tasks', 'وظایف دارای ساعت', 'وخت لرونکې دندې');
  String get taskHelp => say(
    'Remind me at the due time.',
    'در ساعت تعیین‌شده یادآوری کن.',
    'په ټاکلي وخت کې یادونه وکړه.',
  );
  String get disabled => say('Off', 'خاموش', 'بند');
  String leadTitle(int value) => value < 0
      ? disabled
      : value == 0
      ? say('At the start', 'هنگام شروع', 'د پیل پر وخت')
      : say(
          '$value min before',
          '${number(value)} دقیقه پیش از شروع',
          'له پیل ${number(value)} دقیقې مخکې',
        );
  String get browserBell =>
      say('Browser notifications', 'اعلان‌های مرورگر', 'د براوزر خبرتیاوې');
  String get browserHelp => say(
    'Show titles on this device with your permission.',
    'با اجازهٔ تو عنوان درس یا وظیفه روی دستگاه نمایش داده می‌شود.',
    'ستاسو په اجازه د درس او دندې نومونه ښودل کېږي.',
  );
  String get running => say(
    'Keep Agah open. Alerts can be delayed if the device sleeps or the browser pauses this tab.',
    'آگاه را باز نگه دار. اگر دستگاه به خواب برود یا مرورگر این صفحه را متوقف کند، یادآوری ممکن است به تأخیر بیفتد.',
    'آګاه پرانیستی وساتئ. که وسیله ویده شي یا براوزر دا پاڼه ودروي، یادونه ښايي وځنډېږي.',
  );
  String get denied => say(
    'Browser permission unavailable. In-app reminders still work.',
    'اجازهٔ اعلان مرورگر در دسترس نیست. یادآوری داخل آگاه فعال می‌ماند.',
    'د براوزر اجازه نشته. د آګاه دننه یادونې لا هم کار کوي.',
  );
  String get exportTitle => say(
    'Save to calendar (.ics)',
    'دریافت فایل تقویم (.ics)',
    'د کلیزې فایل اخیستل (.ics)',
  );
  String get exportHint => say(
    'For reminders when Agah is closed, import this file into a calendar that supports alerts. It includes weekly sessions, exams and pending tasks. Changes do not sync.',
    'برای یادآوری هنگام بسته بودن آگاه، فایل را در تقویمی وارد کن که یادآور را پشتیبانی کند. فایل شامل جلسه‌های هفتگی، امتحان‌ها و وظایف پیش رو است. تغییرات بعدی خودکار منتقل نمی‌شود.',
    'کله چې آګاه بند وي، فایل په داسې کلیزه کې پرانیزئ چې یادونې لري. اوونیزې ناستې، ازموینې او راتلونکې دندې پکې دي. بدلونونه په اوتومات ډول نه لېږدول کېږي.',
  );
  String get emptyCalendar => say(
    'Add a session or an upcoming task first.',
    'اول یک جلسه یا وظیفه برای آینده ثبت کن.',
    'لومړی ناسته یا راتلونکې دنده ثبت کړئ.',
  );
  String get exported => say(
    'Calendar file prepared. Import it in your calendar.',
    'فایل آماده شد. آن را در تقویم خود وارد کن.',
    'فایل چمتو شو. خپلې کلیزې ته یې ورزیات کړئ.',
  );
  String get reminderExam =>
      say("Exam reminder", "یادآوری امتحان", "د ازموینې یادونه");
  String get reminderTask => say('Task due', 'وقت انجام وظیفه', 'د دندې وخت');
  String get reminderLesson =>
      say('Session reminder', 'یادآوری جلسه', 'د ناستې یادونه');
}
