import 'package:material_ui/material_ui.dart';

import '../core/localization/strings.dart';

class AboutAgah extends StatelessWidget {
  const AboutAgah({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final title = t.say('About Agah', 'دربارهٔ آگاه', 'د آګاه په اړه');
    return TextButton.icon(
      key: const Key('about-agah'),
      icon: const Icon(Icons.info_outline_rounded, size: 18),
      label: Text(title),
      onPressed: () =>
          Navigator.of(context)
              .push<void>(MaterialPageRoute(builder: (c) => _AboutPage(title))),
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage(this.title);
  final String title;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final items = [
      (
        Icons.calendar_month_rounded,
        t.say('Plan your day', 'برنامهٔ روزانه', 'ورځنی پلان'),
        t.say(
          'Choose your calendar, plan a week and see today’s tasks and sessions offline.',
          'تقویمت را انتخاب کن، تقسیم اوقات هفته را بساز و هر روز جلسه‌ها و کارهایت را بدون اینترنت ببین.',
          'خپله جنتري وټاکئ، د اوونۍ مهالوېش جوړ کړئ او هره ورځ خپلې ناستې او دندې له انټرنېټ پرته وګورئ.',
        ),
      ),
      (
        Icons.menu_book_rounded,
        t.say('Study and teach', 'یادگیری و تدریس', 'زده کړه او تدریس'),
        t.say(
          'Students can keep books, notes and exams together. Teachers can record attendance and grades by class.',
          'شاگردان و محصلان می‌توانند کتاب‌ها، یادداشت‌ها و تاریخ امتحان‌ها را یک‌جا نگه دارند. استادان می‌توانند حاضری و نمرات هر صنف را جداگانه ثبت کنند.',
          'زده‌کوونکي او محصلان کتابونه، یادښتونه او ازموینې یو ځای ساتلی شي. ښوونکي د هر ټولګي حاضري او نمرې ثبتولی شي.',
        ),
      ),
      (
        Icons.work_outline_rounded,
        t.say('For other work', 'برای کارهای دیگر', 'د نورو کارونو لپاره'),
        t.say(
          'Choose general management for groups or a personal profile for your own schedule. Add your title and workplace.',
          'برای تنظیم کارهای گروهی «مدیریت عمومی» و برای کارهای خودت «پروفایل شخصی» را انتخاب کن. سمت و نام اداره‌ات را خودت بنویس.',
          'د ډلو لپاره عمومي مدیریت او د خپلو کارونو لپاره شخصي پېژندڅېره وټاکئ. خپله دنده او اداره ولیکئ.',
        ),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 630),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.auto_stories_rounded,
                          color: c.primary,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'آگاه | Agah',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 23,
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          t.say(
                            'Offline planner for Afghanistan',
                            'برنامه‌ریز آفلاین برای افغانستان',
                            'د افغانستان لپاره افلاین مهالوېش',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                for (final (icon, label, body) in items)
                  Padding(
                    padding: const EdgeInsets.only(top: 19),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: c.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                body,
                                style: TextStyle(
                                  color: c.onSurfaceVariant,
                                  height: 1.65,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 38),
                Text(
                  t.say('Developer', 'سازندهٔ اپلیکیشن', 'جوړوونکی'),
                  style: TextStyle(
                    color: c.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const _DeveloperPortrait(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.say(
                              'Mohammad Jawad Frogh',
                              'محمدجواد فروغ',
                              'محمدجواد فروغ',
                            ),
                            key: const Key('creator'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            t.say(
                              'Second-year Computer Science student',
                              'محصل سال دوم رشتهٔ کمپیوتر ساینس',
                              'د کمپیوټر ساینس د دویم کال محصل',
                            ),
                          ),
                          const Text(
                            'Astana IT University (AITU)',
                            textDirection: TextDirection.ltr,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Match the original 58-pixel badge. The portrait is part of the bundle so
// it also renders at first launch offline. Only this row displays it.
class _DeveloperPortrait extends StatelessWidget {
  const _DeveloperPortrait();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox.square(
      key: const Key('developer-portrait'),
      dimension: 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.secondary,
        ),
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          child: ClipOval(
            child: FittedBox(
              fit: BoxFit.cover,
              child: Align(
                // The full 1865 × 1351 asset stays intact. The upper-left
                // square includes hair, shoulders and headphones in both
                // writing directions. Keep the badge the same size.
                alignment: Alignment.topLeft,
                widthFactor: 1200 / 1865,
                heightFactor: 1200 / 1351,
                child: Image.asset(
                  'assets/about/developer.webp',
                  width: 1865,
                  height: 1351,
                  cacheWidth: 640,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
