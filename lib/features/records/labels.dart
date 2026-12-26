import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';

extension RecordWords on Strings {
  String get register => say('Academic records', 'دفتر درسی', 'درسي کتابچه');
  String tab(RegisterPage p) => switch (p) {
    RegisterPage.exams => say('Exams', 'امتحان‌ها', 'ازموینې'),
    RegisterPage.scores => say('Grades', 'نمرات', 'نمرې'),
    RegisterPage.attendance => say('Attendance', 'حاضری', 'حاضري'),
  };
  String get nextExam => say('Next exam', 'امتحان بعدی', 'راتلونکې ازموینه');
  String get newGroup => say('Add class', 'افزودن صنف', 'ټولګی زیاتول');
  String get classList => say('Class list', 'فهرست صنف', 'د ټولګي لست');
  String get className =>
      say('Class or section', 'صنف یا شعبه', 'ټولګی یا څانګه');
  String get exampleGroup => say('Grade 10 A', 'دهم الف', 'لسم الف');
  String get classHelp => say(
    'Create a class to schedule exams, record grades and take attendance.',
    'اول یک صنف بساز تا امتحان، نمرات و حاضری همان صنف را ثبت کنی.',
    'لومړی ټولګی جوړ کړئ، بیا ازموینې، نمرې او حاضري ثبت کړئ.',
  );
  String get privacyTip => say(
    'Stored on this device. Use unique codes or nicknames.',
    'اطلاعات روی همین دستگاه می‌ماند. از کد یا نام مستعار جداگانه برای هر نفر استفاده کن.',
    'معلومات په همدې وسیله پاتې کېږي. د هر کس لپاره جلا کوډ یا مستعار نوم وکاروئ.',
  );
  String get personName => say('Name or code', 'نام یا کد', 'نوم یا کوډ');
  String get names => say(
    'One new name or code per line',
    'در هر سطر یک نام یا کد جدید',
    'په هره کرښه یو نوی نوم یا کوډ',
  );
  String get activeHint => say(
    'Switch off to exclude a learner from new records. Past entries stay intact.',
    'با خاموش کردن دکمهٔ کنار نام، شاگرد از ثبت‌های جدید کنار می‌رود. سوابق قبلی حفظ می‌شود.',
    'د نوي ثبت لپاره د نوم تڼۍ بنده کړئ. پخواني معلومات ساتل کېږي.',
  );
  String get addMissing => say(
    'Include new learners',
    'افزودن شاگردان تازه به این ثبت',
    'نوي زده‌کوونکي زیاتول',
  );
  String get archived => say('Inactive', 'غیرفعال', 'غیرفعال');
  String people(int n) => say(
    n == 1 ? '1 learner' : '$n learners',
    '${number(n)} نفر',
    '${number(n)} کسان',
  );
  String get deleteClass =>
      say('Delete this class?', 'این صنف حذف شود؟', 'دا ټولګی ړنګ شي؟');
  String get eraseAll => say(
    'This removes its entire roster, exams, grades and attendance history permanently.',
    'فهرست شاگردان، امتحان‌ها، نمرات و تمام سوابق حاضری این صنف برای همیشه حذف می‌شوند.',
    'د دې ټولګي لست، ازموینې، نمرې او حاضري به د تل لپاره ړنګ شي.',
  );
  String get duplicateName => say(
    'Use a unique class name and distinct learner codes, including inactive learners.',
    'نام صنف یا کد شاگرد تکراری است. کد شاگردان غیرفعال را هم بررسی کن.',
    'د ټولګي نوم یا کوډ تکراري دی. د غیرفعالو کسانو کوډونه هم وګورئ.',
  );
  String get needPeople => say(
    'Add at least one active learner.',
    'حداقل یک نفر فعال لازم است.',
    'لږ تر لږه یو فعال کس زیات کړئ.',
  );
  String get duplicateRecord => say(
    'This entry exists. Edit it or check its date and start time.',
    'این مورد قبلاً ثبت شده است. آن را ویرایش کن یا تاریخ و ساعت را بررسی کن.',
    'دا ثبت شته. هغه بدل کړئ یا نېټه او وخت وګورئ.',
  );
  String get staleRecord => say(
    'Records changed. Reopen this page.',
    'اطلاعات تغییر کرده است. صفحه را دوباره باز کن.',
    'معلومات بدل شوي. پاڼه بیا پرانیزئ.',
  );
  String get newExam => say('Add exam', 'افزودن امتحان', 'ازموینه زیاتول');
  String get markHere => say('Take attendance', 'ثبت حاضری', 'حاضري ثبتول');
  String get editExam =>
      say('Exam and grades', 'امتحان و نمرات', 'ازموینه او نمرې');
  String get examName => say('Exam title', 'نام امتحان', 'د ازموینې نوم');
  String get midterm => say('Midterm', 'امتحان وسط سمستر', 'منځنۍ ازموینه');
  String get maxScore => say('Maximum points', 'نمرهٔ کامل', 'ټولې نمرې');
  String get earned =>
      say('Points earned', 'نمرهٔ گرفته‌شده', 'ترلاسه شوې نمرې');
  String get marksHelp => say(
    'Leave ungraded results blank. Zero counts as a grade.',
    'نمرهٔ نامعلوم را خالی بگذار. صفر در اوسط حساب می‌شود.',
    'نامعلومه نمره تشه پرېږدئ. صفر په اوسط کې شمېرل کېږي.',
  );
  String get range => say(
    'Use 0 to the maximum, up to two decimals.',
    'از صفر تا نمرهٔ کامل، با حداکثر دو رقم اعشار.',
    'له صفره تر بشپړې نمرې، تر دوو اعشاري ځایونو پورې.',
  );
  String get ceiling => say(
    'Enter 0.01 to 10000, up to two decimals.',
    'بین ۰٫۰۱ و ۱۰۰۰۰ با حداکثر دو رقم اعشار.',
    'له ۰٫۰۱ تر ۱۰۰۰۰، تر دوو اعشاري ځایونو پورې.',
  );
  String get when => say('Date', 'تاریخ', 'نېټه');
  String get everyone => say('All learners', 'همهٔ افراد', 'ټول کسان');
  String get allCourses => say('All subjects', 'همهٔ مضامین', 'ټول مضمونونه');
  String get previousExams =>
      say('Earlier exams', 'امتحان‌های گذشته', 'تېرې ازموینې');
  String get coming =>
      say('Upcoming exams', 'امتحان‌های پیش رو', 'راتلونکې ازموینې');
  String get noExams => say(
    'No exams here yet. Add an exam to enter marks.',
    'هنوز امتحانی در این فهرست نیست. برای ثبت نمره یک امتحان اضافه کن.',
    'دلته ازموینه نشته. د نمرو لپاره ازموینه زیاته کړئ.',
  );
  String get noRoll => say(
    'No attendance recorded yet.',
    'هنوز حاضری ثبت نشده است.',
    'لا حاضري نه ده ثبت شوې.',
  );
  String get summary => say('Results', 'نتایج', 'پایلې');
  String get average => say('Grade average', 'اوسط نمرات', 'د نمرو اوسط');
  String get rate => say('Attendance rate', 'فیصدی حاضری', 'د حاضرۍ سلنه');
  String outOf(int units) {
    final value = number(points(units));
    return say('out of $value', 'از $value', 'له $value څخه');
  }

  String get gradeFormula => say(
    'Earned points divided by possible points on graded exams. Blank marks do not affect the average.',
    'مجموع نمرات گرفته‌شده بر مجموع نمرات کامل امتحان‌های نمره‌دار تقسیم می‌شود. خانهٔ خالی در اوسط حساب نمی‌شود.',
    'اوسط د اخیستل شویو نمرو مجموعه پر ټولو ثبت شویو ممکنه نمرو وېشي. تشې نمرې نه حسابېږي.',
  );
  String get attendanceFormula => say(
    'Late arrivals count as present. Excused and unmarked entries are excluded.',
    'تأخیر حضور حساب می‌شود. رخصتی و موارد ثبت‌نشده در فیصدی نمی‌آیند.',
    'ناوخته راتګ حاضر شمېرل کېږي. رخصتي او ناثبت شوي موارد نه حسابېږي.',
  );
  String get pending => say('Ungraded', 'بدون نمره', 'بې نمرې');
  String get blank => say('Unmarked', 'ثبت‌نشده', 'ناثبت');
  String presence(Presence p) => switch (p) {
    Presence.present => say('Present', 'حاضر', 'حاضر'),
    Presence.absent => say('Absent', 'غایب', 'غایب'),
    Presence.late => say('Late', 'تأخیر', 'ناوخته'),
    Presence.excused => say('Excused', 'رخصت', 'رخصت'),
  };
  String get markAll => say(
    'Mark remaining present',
    'ثبت باقی‌مانده‌ها به‌عنوان حاضر',
    'پاتې کسان حاضر کړئ',
  );
  String get noStatus => say(
    'Mark at least one person.',
    'وضعیت حداقل یک نفر را انتخاب کن.',
    'لږ تر لږه یو حالت وټاکئ.',
  );
  String recorded(int done, int n) => say(
    '$done of $n recorded',
    '${number(done)} از ${number(n)} ثبت شد',
    'له ${number(n)} څخه ${number(done)} ثبت شوي',
  );
  String get confirmEntryDelete => say(
    'Delete this entry and its marks?',
    'این ثبت و تمام نتایج آن حذف شود؟',
    'دا ثبت او پایلې یې ړنګې شي؟',
  );
  String get discard => say(
    'Discard unsaved changes?',
    'تغییرات ذخیره‌نشده کنار گذاشته شود؟',
    'ناخوندي بدلونونه پرېښودل شي؟',
  );
  String get leaveEdit => say('Discard', 'ذخیره نکن', 'پرېښودل');
  String get searchNames =>
      say('Find a learner', 'جستجوی نام یا کد', 'نوم یا کوډ ولټوئ');
  String get perMember =>
      say('Individual results', 'نتایج هر نفر', 'انفرادي پایلې');
  String get pastOnly => say(
    'Choose today or an earlier date.',
    'امروز یا تاریخ قبلی را انتخاب کن.',
    'نن یا پخوانۍ نېټه وټاکئ.',
  );
  String percent(double? value) => value == null
      ? '—'
      : number(
          '${(value * 100).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}%',
        );
  String problem(Object e, {bool roster = false}) => switch (e) {
    RecordProblem.duplicate => roster ? duplicateName : duplicateRecord,
    RecordProblem.noPeople => needPeople,
    RecordProblem.stale => staleRecord,
    RecordProblem.invalid => say(
      'Check the fields and shorten long names.',
      'خانه‌ها را بررسی و نام‌های طولانی را کوتاه کن.',
      'خونې وګورئ او اوږده نومونه لنډ کړئ.',
    ),
    _ => fail,
  };
}
