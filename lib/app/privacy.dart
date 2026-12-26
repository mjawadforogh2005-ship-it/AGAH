import 'package:material_ui/material_ui.dart';

import '../core/localization/strings.dart';
import 'theme.dart';

String _title(Strings t) => t.say('Privacy', 'حریم خصوصی', 'محرمیت');

class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('privacy-open'),
    icon: const Icon(Icons.privacy_tip_outlined, size: 18),
    label: Text(_title(context.t)),
    onPressed: () => Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const _PrivacyScreen())),
  );
}

class _PrivacyScreen extends StatelessWidget {
  const _PrivacyScreen();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final items = [
      (
        Icons.phone_android_rounded,
        t.say('Your records', 'معلومات درسی تو', 'ستاسې درسي معلومات'),
        t.say(
          'AGAH keeps your profile, timetable, tasks, reminders, grades, attendance, notes and imported books on this device. In the web version they stay in this browser profile. The tutor works locally. There is no AGAH account, analytics service or ad network.',
          'آگاه پروفایل، تقسیم اوقات، وظایف، یادآوری‌ها، نمرات، حاضری، یادداشت‌ها و کتاب‌های واردشده را روی همین دستگاه نگه می‌دارد. در نسخهٔ وب این معلومات در پروفایل همین مرورگر می‌مانند. دستیار آفلاین است. آگاه حساب آنلاین، سرویس آمارگیری یا شبکهٔ تبلیغاتی ندارد.',
          'آګاه ستاسې پروفایل، مهالوېش، دندې، یادونې، نمرې، حاضري، یادښتونه او راوړل شوي کتابونه پر همدې وسیله ساتي. په وېب کې معلومات د همدې براوزر په پروفایل کې پاتې کېږي. مرستیال له انټرنېټ پرته کار کوي. آګاه انلاین حساب، د کارونې څارنه او اعلانونه نه لري.',
        ),
      ),
      (
        Icons.lock_outline_rounded,
        t.say('Shared devices', 'دستگاه مشترک', 'ګډه وسیله'),
        t.say(
          'If you share this device, enable background locking in Time and lock. The PIN locks the app screen. It does not encrypt the on-device database. Keep your device locked, use learner codes and store password-protected backups separately. The PIN is not in the backup.',
          'اگر دستگاهت مشترک است، در «ساعت و قفل» قفل در پس‌زمینه را فعال کن. کد ورود، صفحهٔ برنامه را قفل می‌کند. دیتابیس دستگاه با این کد رمزگذاری نمی‌شود. برای دستگاه هم قفل بگذار، از کد شاگردان استفاده کن و پشتیبان رمزدار را جدا نگه دار. کد ورود در پشتیبان نیست.',
          'په ګډه وسیله کې د «وخت او قلف» له لارې په شالید کې قلف فعال کړئ. کوډ د اپ پرده قلفوي. د وسیلې ډیټابېس په دې کوډ نه رمز کېږي. وسیله هم قلف کړئ، د زده کوونکو کوډونه وکاروئ او رمز شوی شاتړ جلا وساتئ. د ننوتلو کوډ په شاتړ کې نشته.',
        ),
      ),
      (
        Icons.file_open_outlined,
        t.say(
          'Backups and exports',
          'پشتیبان و فایل‌های خروجی',
          'شاتړ او صادر شوي فایلونه',
        ),
        t.say(
          'You choose where to save a password-protected .agah backup. Keep the password separate. Calendar and CSV exports are readable files. CSV can contain student data. Your selected storage provider or calendar may sync files or events to its own service.',
          'محل ذخیرهٔ پشتیبان رمزگذاری‌شدهٔ .agah را خودت انتخاب می‌کنی. رمز آن را جدا نگه دار. فایل‌های تقویم و CSV رمزگذاری نمی‌شوند. CSV می‌تواند شامل معلومات شاگردان باشد. برنامهٔ ذخیره‌سازی یا تقویمی که انتخاب می‌کنی ممکن است فایل یا رویداد را با سرویس خودش همگام سازد.',
          'د پټنوم لرونکي .agah شاتړ ځای تاسې ټاکئ. پټنوم جلا وساتئ. د کلیزې او CSV فایلونه رمز شوي نه دي. CSV د زده‌کوونکو معلومات لرلی شي. ټاکل شوی خدمت ښايي فایل یا د کلیزې پېښه له خپل سرور سره همغږې کړي.',
        ),
      ),
      (
        Icons.open_in_new_rounded,
        t.say('Book links', 'پیوند کتاب‌ها', 'د کتابونو لینکونه'),
        t.say(
          'Opening a ministry book link uses an external browser and internet access. The site receives the request under its own privacy policy. AGAH does not attach your school records to the link.',
          'باز کردن پیوند کتاب‌های معارف به مرورگر و اینترنت نیاز دارد. سایت مربوط درخواست را مطابق پالیسی خودش دریافت می‌کند. آگاه معلومات درسی‌ات را به این پیوند اضافه نمی‌کند.',
          'د پوهنې وزارت د کتاب لینک په بهرني براوزر کې پرانیستل کېږي او انټرنېټ غواړي. وېبپاڼه غوښتنه د خپلې تګلارې له مخې ترلاسه کوي. آګاه ستاسې درسي معلومات له لینک سره نه لېږي.',
        ),
      ),
      (
        Icons.delete_outline_rounded,
        t.say('Deleting records', 'حذف معلومات', 'د معلوماتو ړنګول'),
        t.say(
          'At the bottom of Today, choose “Delete local profile” and confirm to remove records for all roles. The display setting remains. Delete exported files, external calendar entries and original PDFs separately.',
          'در پایان صفحهٔ «امروز»، «حذف پروفایل محلی» را انتخاب و تأیید کن تا معلومات درسی تمام نقش‌ها پاک شود. تنظیم ظاهر باقی می‌ماند. فایل‌های خروجی، رویدادهای تقویم بیرونی و نسخه‌های اصلی PDF را جداگانه حذف کن.',
          'د نن ورځې د پاڼې په پای کې «ځايي پروفایل ړنګول» وټاکئ او تایید یې کړئ. د ټولو رولونو درسي معلومات ړنګېږي. د بڼې امستنه پاتې کېږي. صادر شوي فایلونه، د بهرنۍ کلیزې پېښې او اصلي PDF فایلونه جلا ړنګ کړئ.',
        ),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_title(t))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (icon, heading, text) in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Surface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(icon, color: c.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      heading,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(text, style: const TextStyle(height: 1.65)),
                          ],
                        ),
                      ),
                    ),
                  const Caption('آگاه | Agah · 1.3.0', center: true),
                  TextButton(
                    key: const Key('legal-notices'),
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'آگاه | Agah',
                      applicationVersion: '1.3.0',
                    ),
                    child: Text(
                      t.say(
                        'Software licenses',
                        'مجوزهای نرم‌افزار',
                        'د سافټویر جوازونه',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
