import '../../app/about.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';
import '../../app/landscape.dart';
import '../../app/theme.dart';
import '../../app/privacy.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onStart,
    required this.restore,
    required this.onLanguage,
  });
  final VoidCallback onStart, restore;
  final ValueChanged<Language> onLanguage;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = context.t;
    final width = MediaQuery.sizeOf(context).width;
    final wide =
        width >= 820 && MediaQuery.textScalerOf(context).scale(16) < 22;
    final night = Theme.of(context).brightness == Brightness.dark;
    final intro = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? (width >= 990 ? 44 : 26) : 6,
        vertical: wide ? 34 : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.wifi_off_rounded, size: 17, color: c.secondary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  t.say(
                    'Works offline',
                    'قابل استفاده به‌صورت آفلاین',
                    'له انټرنېټ پرته کار کوي',
                  ),
                  style: TextStyle(
                    color: c.secondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: t.say(
                    'Your school day,\n',
                    'روز درسی تو،\n',
                    'ستاسو درسي ورځ،\n',
                  ),
                ),
                TextSpan(
                  text: t.say(
                    'in one place.',
                    'همه در یک جا',
                    'ټوله په یوه ځای کې',
                  ),
                  style: TextStyle(color: c.primary),
                ),
              ],
            ),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              height: t.lang == Language.en ? 1.16 : 1.4,
              letterSpacing: t.lang == Language.en ? -.8 : 0,
              fontSize: wide
                  ? (width >= 990 ? 40 : 34)
                  : width >= 360
                  ? 34
                  : 29,
            ),
            semanticsLabel: t.say(
              'Your school day, in one place.',
              'روز درسی تو، همه در یک جا',
              'ستاسو درسي ورځ، ټوله په یوه ځای کې',
            ),
          ),
          const SizedBox(height: 13),
          Text(
            t.say(
              'Plan your classes, read your books and keep track of assignments with Agah.',
              'با آگاه تقسیم اوقاتت را بساز، کتاب‌هایت را بخوان و وظایفت را پیگیری کن.',
              'له آګاه سره خپل مهالوېش جوړ کړئ، کتابونه ولولئ او خپلې دندې تعقیب کړئ.',
            ),
            style: TextStyle(
              fontSize: 16,
              height: 1.55,
              color: c.onSurfaceVariant,
            ),
          ),
          SizedBox(height: wide ? 28 : 19),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              alignment: t.lang == Language.en
                  ? WrapAlignment.start
                  : WrapAlignment.end,
              spacing: 8,
              runSpacing: 5,
              children: [
                for (final (language, title) in [
                  (Language.fa, 'فارسی (دری)'),
                  (Language.ps, 'پښتو'),
                  (Language.en, 'English'),
                ])
                  Semantics(
                    selected: t.lang == language,
                    button: true,
                    child: Material(
                      color: language == t.lang
                          ? c.primaryContainer
                          : c.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: language == t.lang
                              ? c.primary
                              : c.outlineVariant,
                        ),
                      ),
                      child: InkWell(
                        key: Key('welcome-${language.name}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onLanguage(language),
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 64,
                            minHeight: 45,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                title,
                                textDirection: language == Language.en
                                    ? TextDirection.ltr
                                    : TextDirection.rtl,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: t.lang == language
                                      ? c.onPrimaryContainer
                                      : c.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: wide ? 26 : 18),
          FilledButton.icon(
            key: const Key('start'),
            onPressed: onStart,
            label: Text(t.say('Get Started', 'شروع کنیم', 'پیل کړئ')),
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            key: const Key('welcome-restore'),
            onPressed: restore,
            icon: const Icon(Icons.restore_rounded),
            label: Text(
              t.say(
                'Restore backup',
                'بازیابی از پشتیبان',
                'شاتړ بېرته راوستل',
              ),
            ),
          ),
        ],
      ),
    );
    final hero = ClipRRect(
      borderRadius: BorderRadius.circular(wide ? 24 : 22),
      child: const Valley(),
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 28 : 18,
              vertical: wide ? 20 : 10,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1080 : 490),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Wordmark(paired: true, size: 42),
                          ),
                        ),
                        const DisplayMenu(),
                      ],
                    ),
                  ),
                  SizedBox(height: wide ? 20 : 12),
                  if (wide)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(35),
                        border: Border.all(color: c.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xff193b73)
                                .withValues(alpha: night ? .08 : .065),
                            blurRadius: 44,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 52,
                              child: AspectRatio(
                                aspectRatio: 1.03,
                                child: hero,
                              ),
                            ),
                            Expanded(flex: 48, child: intro),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: (MediaQuery.sizeOf(context).height * .32).clamp(
                        176.0,
                        308.0,
                      ),
                      child: hero,
                    ),
                    const SizedBox(height: 21),
                    intro,
                  ],
                  SizedBox(height: wide ? 24 : 8),
                  const Wrap(
                    alignment: WrapAlignment.center,
                    children: [PrivacyLink(), AboutAgah()],
                  ),
                  Caption(
                    t.say(
                      'Built for Afghanistan',
                      'ساخته‌شده برای افغانستان',
                      'د افغانستان لپاره جوړ شوی',
                    ),
                    center: true,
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
