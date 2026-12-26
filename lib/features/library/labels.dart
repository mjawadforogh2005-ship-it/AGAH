import '../../core/localization/strings.dart';

extension BookText on Strings {
  String get library => say('Library', 'کتابخانه', 'کتابتون');
  String get mine => say('My books', 'کتاب‌های من', 'زما کتابونه');
  String get official =>
      say('School catalog', 'کتاب‌های معارف', 'د پوهنې کتابونه');
  String get openOnline => say(
    'Open on moe.gov.af',
    'باز کردن در سایت معارف',
    'د پوهنې پر وېبپاڼه پرانیستل',
  );
  String get linkInfo => say(
    'Ministry of Education • Internet needed to open a PDF. Download it in your browser, then import it here for offline reading.',
    'وزارت معارف افغانستان • برای باز کردن لینک به اینترنت نیاز داری. فایل را در مرورگر دانلود و سپس اینجا وارد کن تا آفلاین بخوانی.',
    'د افغانستان د پوهنې وزارت • د لینک پرانیستلو ته انټرنېټ پکار دی. فایل په براوزر کې ډاونلوډ او بیا دلته ورزیات کړئ.',
  );
  String get linkError => say(
    'Could not open the link. Check your browser.',
    'لینک باز نشد. مرورگر را بررسی کن.',
    'لینک خلاص نه شو. براوزر وګورئ.',
  );
  String get importing => say('Import PDF', 'وارد کردن PDF', 'PDF زیاتول');
  String get search => say(
    'Search titles and subjects',
    'جستجوی عنوان و مضمون',
    'سرلیک او مضمون ولټوئ',
  );
  String get allGrades => say('All grades', 'همهٔ صنف‌ها', 'ټول ټولګي');
  String get allSubjects => say('All subjects', 'همهٔ مضامین', 'ټول مضمونونه');
  String get empty => say(
    'No books match these filters.',
    'با این جستجو کتابی پیدا نشد.',
    'کوم کتاب ونه موندل شو.',
  );
  String get title => say('Title', 'عنوان کتاب', 'د کتاب نوم');
  String get bookDetails =>
      say('Book details', 'مشخصات کتاب', 'د کتاب معلومات');
  String get level =>
      say('Grade or university', 'صنف یا دانشگاه', 'ټولګی یا پوهنتون');
  String gradeLabel(int gradeNumber) => gradeNumber == 0
      ? say('University / other', 'دانشگاه / سایر', 'پوهنتون یا نور')
      : grade(gradeNumber);
  String get sample =>
      say('Quadratic equations', 'معادلات درجه دوم', 'د دویمې درجې معادلې');
  String get math => say('Mathematics', 'ریاضی', 'ریاضي');
  String get sampleIntro => say(
    'Try a three-page exercise by Agah. No download needed.',
    'تمرین سه‌صفحه‌ای آگاه را بدون دانلود امتحان کن.',
    'د آګاه د درې مخونو تمرین له ډاونلوډ پرته وازمویئ.',
  );
  String get trySample => say('Read sample', 'مطالعهٔ نمونه', 'بېلګه ولولئ');
  String get invalidFile => say(
    'This PDF cannot be read. Select an unlocked, valid PDF.',
    'فایل باز نشد. یک PDF سالم و بدون رمز انتخاب کن.',
    'فایل خلاص نه شو. سالم او بې پاسورډه PDF وټاکئ.',
  );
  String get tooBig => say(
    'Select a PDF up to 64 MB.',
    'یک PDF تا ۶۴ مگابایت انتخاب کن.',
    'تر ۶۴ مېګابایټو پورې PDF وټاکئ.',
  );
  String get duplicate => say(
    'You already have this PDF. Opening your copy.',
    'این فایل قبلاً ذخیره شده است. نسخهٔ موجود باز می‌شود.',
    'دا فایل شته. پخوانۍ کاپي پرانیستل کېږي.',
  );
  String get removeBook => say('Remove book', 'حذف کتاب', 'کتاب ړنګول');
  String get removeInfo => say(
    'This also removes its notes, highlights and teaching history. The original file stays untouched.',
    'یادداشت‌ها، هایلایت‌ها و سابقهٔ تدریس این کتاب هم حذف می‌شوند. فایل اصلی روی دستگاه باقی می‌ماند.',
    'یادښتونه، نښې او د تدریس مخینه هم ړنګېږي. اصلي فایل خوندي پاتې کېږي.',
  );
  String pageOf(int p, int all) => say(
    'Page $p of $all',
    'صفحهٔ ${number(p)} از ${number(all)}',
    'د ${number(all)} مخونو څخه ${number(p)} مخ',
  );
  String pageName(int p) =>
      say('Page $p', 'صفحهٔ ${number(p)}', 'مخ ${number(p)}');
  String get go => say('Go', 'برو', 'ورشه');
  String get jump => say('Go to page', 'رفتن به صفحه', 'مخ ته تلل');
  String get previous => say('Previous page', 'صفحهٔ قبلی', 'مخکینی مخ');
  String get nextPage => say('Next page', 'صفحهٔ بعدی', 'راتلونکی مخ');
  String get highlight => say('Highlight', 'هایلایت', 'رنګول');
  String get note => say('Note', 'یادداشت', 'یادښت');
  String get addNote =>
      say('New page note', 'یادداشت برای این صفحه', 'د مخ نوی یادښت');
  String get bookmark => say('Bookmark', 'نشانهٔ صفحه', 'د مخ نښه');
  String get unbookmark =>
      say('Remove bookmark', 'برداشتن نشانه', 'نښه لرې کول');
  String get annotations =>
      say('Notes and marks', 'یادداشت‌ها و نشانه‌ها', 'یادښتونه او نښې');
  String get noMarks => say(
    'No notes, bookmarks or highlights yet.',
    'هنوز یادداشت، نشانه یا هایلایت نداری.',
    'تر اوسه هېڅ یادښت یا نښه نشته.',
  );
  String get drag => say(
    'Drag over a line or an area.',
    'روی یک سطر یا بخش صفحه بکش.',
    'پر کرښه یا برخه ګوته راکاږئ.',
  );
  String get zoomReset => say('Fit page', 'نمایش کامل صفحه', 'بشپړ مخ');
  String get zoomIn => say('Zoom in', 'بزرگ‌نمایی', 'لویول');
  String get progress =>
      say('Teaching progress', 'پیشرفت تدریس', 'د تدریس پرمختګ');
  String get section =>
      say('Class or section', 'صنف یا شعبه', 'ټولګی یا څانګه');
  String get sectionHint => say('Example: 10 A', 'مثلاً ۱۰ الف', 'لکه ۱۰ الف');
  String taught(int p) => say(
    'Taught through page $p',
    'تا صفحهٔ ${number(p)} تدریس شد',
    'تر ${number(p)} مخ پورې تدریس شو',
  );
  String teachTo(int p) => say(
    'Record through page $p',
    'ثبت تدریس تا صفحهٔ ${number(p)}',
    'تر ${number(p)} مخ پورې ثبتول',
  );
  String resume(int p) =>
      say('Resume at $p', 'ادامه از ${number(p)}', 'له ${number(p)} بیا پیل');
  String get endBook =>
      say('Book completed', 'کتاب تمام شد', 'کتاب پای ته ورسېد');
  String get confirmRemove =>
      say('Delete this entry?', 'این مورد حذف شود؟', 'دا توکی ړنګ شي؟');
  String get selected => say(
    'This is the last page you opened.',
    'آخرین صفحهٔ مطالعه',
    'د لوستلو وروستی مخ',
  );
  String get editText => say('Edit', 'ویرایش', 'سمول');
  String get undo => say('Undo', 'برگردان', 'بېرته');
  String get saved => say('Saved', 'ذخیره شد', 'خوندي شو');
  String get failedRead => say(
    'Could not open this page.',
    'این صفحه باز نشد.',
    'دا مخ خلاص نه شو.',
  );
  String get localHelpBooks => say(
    'Keep a copy of your original PDFs. Clearing browser data also removes this library.',
    'فایل‌های اصلی را نگه دار. پاک کردن داده‌های برنامه یا مرورگر، کتابخانهٔ محلی را هم حذف می‌کند.',
    'اصلي فایلونه وساتئ. د براوزر یا اپ معلوماتو پاکول کتابتون هم ړنګوي.',
  );
}

String normalized(String s) => s
    .toLowerCase()
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(RegExp(r'[\u064B-\u065F\u200c\s]'), '')
    .trim();
