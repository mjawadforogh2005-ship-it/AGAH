import '../../core/localization/strings.dart';
import '../../core/storage/backup_cipher.dart';

extension BackupLabels on Strings {
  String get backups =>
      say('Backup & transfer', 'پشتیبان‌گیری و انتقال', 'شاتړ او لېږد');
  String get makeBackup => say('Create backup', 'ساخت پشتیبان', 'شاتړ جوړول');
  String get restoreFile =>
      say('Restore from file', 'بازیابی از فایل', 'له دوتنې بېرته راګرځول');
  String get chooseBackup =>
      say('Choose .agah file', 'انتخاب فایل ‎.agah', 'د ‎.agah دوتنه وټاکئ');
  String get onDevice =>
      say('On this device', 'روی این دستگاه', 'په دې وسیله کې');
  String get inFile =>
      say('Inside this backup', 'در این پشتیبان', 'په دې شاتړ کې');
  String get allRoles => say(
    'Includes every role, your timetable, tasks and reminders.',
    'تقسیم اوقات، وظایف، یادآوری‌ها و دفتر درسی همهٔ نقش‌ها شامل‌اند.',
    'مهالوېش، دندې، یادونې او د ټولو رولونو درسي کتابچې پکې دي.',
  );
  String get lessonsTotal => say('Sessions', 'جلسه‌های درسی', 'درسي ناستې');
  String get taskTotal => say('Tasks', 'وظایف', 'دندې');
  String get examsTotal => say('Exams', 'امتحان‌ها', 'ازموینې');
  String get rollsTotal =>
      say('Attendance sessions', 'جلسه‌های حاضری', 'د حاضرۍ ناستې');
  String get booksTotal => say('Books', 'کتاب‌ها', 'کتابونه');
  String get notesTotal =>
      say('Annotations', 'یادداشت و نشانه', 'یادښتونه او نښې');
  String get groupTotal => say('Classes', 'صنف‌ها', 'ټولګي');
  String get rosterTotal =>
      say('Class members', 'اعضای صنف‌ها', 'د ټولګیو غړي');
  String get portable => say(
    'Move to another device',
    'انتقال به دستگاه دیگر',
    'بلې وسیلې ته لېږد',
  );
  String get moveHelp => say(
    'Copy your .agah file to the other device. Open Agah, choose Restore from file and enter the password. No internet needed.',
    'فایل ‎.agah را به دستگاه دیگر کاپی کن. در آگاه «بازیابی از فایل» را بزن و رمزت را وارد کن. به اینترنت نیاز نداری.',
    'د ‎.agah دوتنه بلې وسیلې ته کاپي کړئ. په آګاه کې «له دوتنې بېرته راګرځول» وټاکئ او پټنوم ولیکئ. انټرنېټ ته اړتیا نشته.',
  );
  String get pickHelp => say(
    'Select a backup you trust. You can review its contents before restoring.',
    'یک پشتیبان مطمئن انتخاب کن. پیش از بازیابی می‌توانی محتویاتش را بررسی کنی.',
    'د باور وړ شاتړ وټاکئ. تر راګرځولو مخکې یې منځپانګه کتلی شئ.',
  );
  String get lockLabel => say('Encrypted file', 'فایل رمزدار', 'کوډ شوې دوتنه');
  String get includeBooks =>
      say('Include library', 'کتابخانه هم شامل شود', 'کتابتون هم ورزیات کړئ');
  String get libraryOn => say(
    'PDFs, notes, highlights and reading progress',
    'فایل‌های PDF، یادداشت‌ها، هایلایت و پیشرفت مطالعه',
    'PDF، یادښتونه، نښې او د لوست پرمختګ',
  );
  String get libraryOff => say(
    'The library is excluded. Existing books and notes on the other device will stay as they are.',
    'کتابخانه منتقل نمی‌شود. کتاب‌ها و یادداشت‌های روی دستگاه مقصد حفظ می‌شوند.',
    'کتابتون نه لېږدول کېږي. په بله وسیله کې کتابونه او یادښتونه هماغسې پاتې کېږي.',
  );
  String get fullFile => say('Full backup', 'پشتیبان کامل', 'بشپړ شاتړ');
  String get lightFile =>
      say('Without library', 'بدون کتابخانه', 'له کتابتون پرته');
  String get newPassword =>
      say('New backup password', 'رمز جدید پشتیبان', 'د شاتړ نوی پټنوم');
  String get passwordLabel =>
      say('Backup password', 'رمز پشتیبان', 'د شاتړ پټنوم');
  String get repeatPass =>
      say('Confirm password', 'تکرار رمز', 'پټنوم بیا ولیکئ');
  String get reveal => say('Show password', 'نمایش رمز', 'پټنوم ښودل');
  String get conceal => say('Hide password', 'پنهان کردن رمز', 'پټنوم پټول');
  String get differentPass => say(
    'Passwords do not match.',
    'دو رمز یکسان نیستند.',
    'پټنومونه یو شان نه دي.',
  );
  String get noRecovery => say(
    'Use 10 to 128 characters. Keep the password separately. Agah cannot recover it.',
    '۱۰ تا ۱۲۸ حرف یا رقم بنویس. رمز را جداگانه نگه دار. آگاه نمی‌تواند رمز فراموش‌شده را بازیابی کند.',
    'له ۱۰ تر ۱۲۸ پورې توري وکاروئ. پټنوم جلا وساتئ. آګاه هېر شوی پټنوم نه شي بېرته موندلی.',
  );
  String get saveFile => say(
    'Save encrypted file',
    'ذخیرهٔ فایل رمزدار',
    'کوډ شوې دوتنه خوندي کړئ',
  );
  String get verifyFile =>
      say('Unlock & review', 'باز کردن و بررسی', 'پرانیستل او کتل');
  String get verifyHint => say(
    'Use the password you set when you created this backup.',
    'رمزی را وارد کن که هنگام ساخت همین پشتیبان انتخاب کردی.',
    'هغه پټنوم ولیکئ چې د دې شاتړ د جوړولو پر مهال مو ټاکلی و.',
  );
  String get sent => say(
    'Download requested. Check your Downloads folder.',
    'درخواست دانلود فرستاده شد. پوشهٔ دانلودها را بررسی کن.',
    'د کښته کولو غوښتنه ولېږل شوه. د کښته شوو دوتنو پوښۍ وګورئ.',
  );
  String get savedBackup =>
      say('Backup saved.', 'پشتیبان ذخیره شد.', 'شاتړ خوندي شو.');
  String get previewBackup =>
      say('Review backup', 'بررسی پشتیبان', 'شاتړ وګورئ');
  String get replaceBackup =>
      say('Replace local data', 'جایگزینی اطلاعات فعلی', 'اوسني معلومات بدلول');
  String get restoreNow =>
      say('Restore backup', 'بازیابی پشتیبان', 'شاتړ راګرځول');
  String get successRestore =>
      say('Backup restored', 'پشتیبان بازیابی شد', 'شاتړ بېرته راوګرځېد');
  String get beforeRestore => say(
    'All roles on this device will be replaced, including grades and attendance. Save a backup first if you want to keep them.',
    'اطلاعات همهٔ نقش‌های این دستگاه، از جمله نمرات و حاضری، جایگزین می‌شود. اگر به آن‌ها نیاز داری، اول پشتیبان بگیر.',
    'د دې وسیلې د ټولو رولونو معلومات، نمرې او حاضري بدلېږي. که یې ساتئ، لومړی شاتړ جوړ کړئ.',
  );
  String get replaceBooks => say(
    'This will also replace this device’s library.',
    'کتابخانهٔ این دستگاه هم جایگزین می‌شود.',
    'د دې وسیلې کتابتون هم بدلېږي.',
  );
  String get copyFirst => say(
    'Back up current data first',
    'اول از اطلاعات فعلی پشتیبان بگیر',
    'لومړی له اوسنیو معلوماتو شاتړ جوړ کړئ',
  );
  String get checking =>
      say('Checking backup…', 'در حال بررسی پشتیبان…', 'شاتړ کتل کېږي…');
  String get savingFile =>
      say('Creating backup…', 'در حال ساخت پشتیبان…', 'شاتړ جوړېږي…');
  String get restoring =>
      say('Restoring…', 'در حال بازیابی…', 'معلومات بېرته راګرځول کېږي…');
  String get noChanges => say(
    'No changes have been made.',
    'هنوز چیزی تغییر نکرده است.',
    'لا بدلون نه دی راغلی.',
  );
  String issue(Object code) => switch (code) {
    BackupProblem.invalid => say(
      'This is not a valid Agah backup.',
      'این فایل پشتیبان معتبر آگاه نیست.',
      'دا د آګاه معتبر شاتړ نه دی.',
    ),
    BackupProblem.version => say(
      'This backup needs a different version of Agah.',
      'این پشتیبان با این نسخهٔ آگاه سازگار نیست.',
      'دا شاتړ د آګاه له دې بڼې سره نه سمون خوري.',
    ),
    BackupProblem.locked => say(
      'Incorrect password or damaged file. Try again.',
      'رمز نادرست است یا فایل آسیب دیده است. دوباره کوشش کن.',
      'پټنوم ناسم دی یا دوتنه خرابه ده. بیا هڅه وکړئ.',
    ),
    BackupProblem.limit => say(
      'Limit of 128 MiB per file or 16 MiB of records exceeded. Try a backup without the library.',
      'حد هر فایل ۱۲۸ مگابایت و حد اطلاعات متنی ۱۶ مگابایت است. پشتیبان بدون کتابخانه را امتحان کن.',
      'د دوتنې حد ۱۲۸ او د لیکلي معلوماتو حد ۱۶ مېګابایټه دی. له کتابتون پرته شاتړ وازمویئ.',
    ),
    BackupProblem.password => say(
      'Use 10 to 128 characters.',
      'رمز باید بین ۱۰ تا ۱۲۸ حرف یا رقم داشته باشد.',
      'له ۱۰ تر ۱۲۸ پورې توري وکاروئ.',
    ),
    BackupProblem.stale => say(
      'Local data changed. Reopen the file to review it again.',
      'اطلاعات دستگاه تغییر کرده است. فایل را دوباره باز و بررسی کن.',
      'د وسیلې معلومات بدل شوي. دوتنه بیا پرانیزئ او وګورئ.',
    ),
    BackupProblem.empty => say(
      'Create a profile first.',
      'اول یک پروفایل بساز.',
      'لومړی پروفایل جوړ کړئ.',
    ),
    _ => say(
      'Could not complete this step. Check the file and free space.',
      'عملیات تکمیل نشد. فایل و فضای خالی دستگاه را بررسی کن.',
      'دا کار بشپړ نه شو. دوتنه او تش ځای وګورئ.',
    ),
  };
}
