import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';
import '../../app/theme.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import '../daily/labels.dart';
import '../backup/labels.dart';
import '../library/labels.dart';
import '../assistant/intent.dart';

class DashboardFrame extends StatelessWidget {
  const DashboardFrame({
    super.key,
    required this.schedule,
    required this.alerts,
    required this.navigate,
    required this.reminders,
    required this.backup,
    required this.edit,
    required this.body,
  });
  final bool schedule, alerts;
  final ValueChanged<int> navigate;
  final VoidCallback reminders, backup, edit;
  final Widget body;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = context.t;
    final desktop =
        MediaQuery.sizeOf(context).width >= 1010 &&
        MediaQuery.textScalerOf(context).scale(14) <= 16;
    final destinations = [
      ('nav-today', Icons.home_outlined, Icons.home_rounded, t.today),
      (
        'nav-week',
        Icons.calendar_month_outlined,
        Icons.calendar_month_rounded,
        t.say('Week', 'هفته', 'اوونۍ'),
      ),
      ('nav-tasks', Icons.check_box_outlined, Icons.check_box_rounded, t.tasks),
      (
        'library',
        Icons.auto_stories_outlined,
        Icons.auto_stories_rounded,
        t.library,
      ),
      (
        'assistant',
        Icons.auto_awesome_outlined,
        Icons.auto_awesome_rounded,
        t.say('Tutor', 'دستیار', 'مرستیال'),
      ),
    ];
    Widget bar() {
      return Row(
        mainAxisSize: desktop ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (final (i, item) in destinations.indexed)
            _Tab(
              id: item.$1,
              active: i == (schedule ? 1 : 0),
              title: item.$4,
              icon: i == (schedule ? 1 : 0) ? item.$3 : item.$2,
              wide: desktop,
              onTap: () => navigate(i),
            ),
        ],
      );
    }

    return PopScope(
      canPop: !schedule,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && schedule) navigate(0);
      },
      child: Scaffold(
        body: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(bottom: BorderSide(color: c.outlineVariant)),
              ),
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1170),
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        desktop ? 24 : 15,
                        desktop ? 12 : 7,
                        desktop ? 20 : 9,
                        desktop ? 12 : 7,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Wordmark(
                                  size: desktop ? 39 : 35,
                                  paired:
                                      MediaQuery.sizeOf(context).width > 1230,
                                ),
                              ),
                            ),
                          ),
                          if (desktop) ...[bar(), const Spacer()],
                          const DisplayMenu(),
                          IconButton(
                            key: const Key('backups'),
                            tooltip: t.backups,
                            onPressed: backup,
                            icon: const Icon(Icons.swap_horiz_rounded),
                          ),
                          IconButton(
                            key: const Key('reminders'),
                            tooltip: t.reminders,
                            onPressed: reminders,
                            icon: Icon(
                              alerts
                                  ? Icons.notifications_outlined
                                  : Icons.notifications_off_outlined,
                            ),
                          ),
                          IconButton.filledTonal(
                            key: const Key('edit-profile'),
                            onPressed: edit,
                            tooltip: t.edit,
                            icon: const Icon(Icons.manage_accounts_outlined),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: body),
          ],
        ),
        bottomNavigationBar: desktop
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.outlineVariant)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 5,
                    ),
                    child: bar(),
                  ),
                ),
              ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.id,
    required this.title,
    required this.active,
    required this.wide,
    required this.onTap,
    required this.icon,
  });
  final String id, title;
  final bool active, wide;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = active ? c.primary : c.onSurfaceVariant;
    final label = Text(
      title,
      style: TextStyle(
        fontSize: wide ? 15 : 12.5,
        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
        color: color,
      ),
    );
    final mark = Icon(icon, color: color, size: wide ? 21 : 23);
    final button = Semantics(
      button: true,
      selected: active,
      label: title,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key(id),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 185),
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 14 : 2,
                vertical: wide ? 11 : 6,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: active
                    ? c.primary.withValues(alpha: .095)
                    : Colors.transparent,
              ),
              child: wide
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [mark, const SizedBox(width: 7), label],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        mark,
                        const SizedBox(height: 3),
                        FittedBox(fit: BoxFit.scaleDown, child: label),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
    return wide ? button : Expanded(child: button);
  }
}

class RoleTool extends StatelessWidget {
  const RoleTool({super.key, required this.profile, required this.ask});
  final Profile profile;
  final ValueChanged<Topic> ask;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final (topic, title, detail) = switch (profile.role) {
      Role.teacher => (
        Topic.prepare,
        t.say('Prepare a lesson', 'آمادگی برای تدریس', 'درس ته چمتووالی'),
        t.say(
          'Plan the next lesson in four steps.',
          'جلسهٔ بعدی را در چهار بخش تنظیم کن.',
          'راتلونکی درس په څلورو برخو کې پلان کړئ.',
        ),
      ),
      Role.pupil => (
        Topic.practice,
        t.say('Quick practice', 'تمرین کوتاه', 'لنډ تمرین'),
        t.say(
          'Try five maths or English questions.',
          'به پنج سوال ریاضی یا انگلیسی جواب بده.',
          'پنځو ریاضي یا انګلیسي پوښتنو ته ځواب ورکړئ.',
        ),
      ),
      Role.student => (
        Topic.plan,
        t.say('Study planner', 'برنامهٔ مطالعه', 'د مطالعې پلان'),
        t.say(
          'Find a free 25-minute study period.',
          'برای ۲۵ دقیقه مطالعه وقت خالی پیدا کن.',
          'د مطالعې لپاره ۲۵ دقیقې خالي وخت ومومئ.',
        ),
      ),
      Role.lecturer => (
        Topic.scores,
        t.say('Course results', 'نتایج مضامین', 'د مضمونونو پایلې'),
        t.say(
          'Compare marks by course and group.',
          'نمرات را به تفکیک مضمون و گروه مقایسه کن.',
          'د مضمون او ډلې له مخې نمرې پرتله کړئ.',
        ),
      ),
      Role.custom => (
        Topic.plan,
        t.say('Daily plan', 'برنامهٔ روزانه', 'ورځنی پلان'),
        t.say(
          'Find time for a task.',
          'برای کارهایت وقت آزاد پیدا کن.',
          'د کارونو لپاره وخت ومومئ.',
        ),
      ),
      Role.principal => (
        Topic.attendance,
        t.say('Class attendance', 'حاضری صنف‌ها', 'د ټولګیو حاضري'),
        t.say(
          'Review attendance across your classes.',
          'فیصدی حاضری صنف‌های ثبت‌شده را ببین.',
          'د ثبت شویو ټولګیو حاضري وګورئ.',
        ),
      ),
    };
    final ink = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xffc7bcff)
        : const Color(0xff5337b6);
    return Material(
      color: Color.alphaBlend(ink.withValues(alpha: .068), c.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(color: ink.withValues(alpha: .14)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('role-tool'),
        onTap: () => ask(topic),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 15),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(Icons.auto_awesome_rounded, color: ink, size: 23),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: TextStyle(
                        color: c.onSurfaceVariant,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Icon(Icons.arrow_forward_rounded, size: 20, color: ink),
            ],
          ),
        ),
      ),
    );
  }
}
