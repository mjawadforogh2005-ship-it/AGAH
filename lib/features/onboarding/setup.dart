import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/access.dart';
import '../../app/appearance.dart';
import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.previous,
    required this.language,
    required this.onLanguage,
    required this.onSave,
    required this.onLeave,
  });
  final Profile? previous;
  final Language language;
  final ValueChanged<Language> onLanguage;
  final Future<void> Function(Profile, String?) onSave;
  final VoidCallback onLeave;
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final form = GlobalKey<FormState>();
  final pin = TextEditingController(), confirmation = TextEditingController();
  final scroll = ScrollController();
  late final name = TextEditingController(text: widget.previous?.name);
  late final detail = TextEditingController(text: widget.previous?.affiliation);
  late final position = TextEditingController(text: widget.previous?.position);
  late Role? role = widget.previous?.role;
  late final grades = {...?widget.previous?.grades};
  int step = 1;
  bool saving = false, missingGrade = false, error = false;

  @override
  void dispose() {
    scroll.dispose();
    pin.dispose();
    confirmation.dispose();
    name.dispose();
    detail.dispose();
    position.dispose();
    super.dispose();
  }

  void move(int by) {
    if (saving) return;
    if (step + by < 1) {
      widget.onLeave();
      return;
    }
    if (step == 3) {
      pin.clear();
      confirmation.clear();
    }
    if (scroll.hasClients) scroll.jumpTo(0);
    FocusScope.of(context).unfocus();
    setState(() {
      step += by;
      error = false;
      missingGrade = false;
    });
  }

  bool get needsGrade => role == Role.pupil || role == Role.teacher;

  Future<void> submit() async {
    if (saving) return;
    if (step < 3) {
      move(1);
      return;
    }
    final valid = form.currentState!.validate();
    setState(() {
      missingGrade = needsGrade && grades.isEmpty;
      error = false;
    });
    if (!valid || missingGrade) return;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await widget.onSave(
        Profile(
          name: name.text.trim(),
          language: widget.language,
          role: role!,
          detail: role!.flexible
              ? Profile.workplace(position.text, detail.text)
              : detail.text.trim(),
          grades: grades.toList()..sort(),
        ),
        widget.previous == null ? pin.text : null,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = true;
        });
      }
    }
  }

  List<Widget> languages() => [
    for (final (lang, title, subtitle) in [
      (Language.fa, 'فارسی (دری)', 'Persian (Dari)'),
      (Language.ps, 'پښتو', 'Pashto'),
      (Language.en, 'English', 'English'),
    ])
      _Choice(
        key: Key('lang-${lang.name}'),
        selected: lang == widget.language,
        icon: Icons.translate_rounded,
        title: title,
        subtitle: subtitle == title ? null : subtitle,
        direction: lang == Language.en ? TextDirection.ltr : TextDirection.rtl,
        onTap: () => widget.onLanguage(lang),
      ),
  ];

  List<Widget> roles() {
    final t = context.t;
    return [
      for (final r in Role.values)
        _Choice(
          key: Key('role-${r.name}'),
          selected: role == r,
          icon: iconFor(r),
          title: t.role(r),
          subtitle: t.roleHelp(r),
          onTap: () {
            if (role == r) return;
            setState(() {
              role = r;
              final prev = widget.previous;
              final restore = prev != null && prev.role == r;
              detail.text = restore ? prev.affiliation : '';
              position.text = restore ? prev.position : '';
              grades.clear();
              if (restore) grades.addAll(prev.grades);
            });
          },
        ),
      if (widget.previous != null) Caption(t.changeNote),
    ];
  }

  Widget fields() {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(iconFor(role!), color: c.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.role(role!),
                  style: TextStyle(
                    color: c.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          TextFormField(
            key: const Key('name'),
            controller: name,
            maxLength: 40,
            enabled: !saving,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: t.name,
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
            validator: (s) => (s ?? '').trim().isEmpty ? t.required : null,
          ),
          const SizedBox(height: 8),
          if (role!.flexible) ...[
            TextFormField(
              key: const Key('job-title'),
              controller: position,
              maxLength: 64,
              enabled: !saving,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: t.say(
                  'Role or title (optional)',
                  'سمت یا عنوان دلخواه (اختیاری)',
                  'دنده یا عنوان (اختیاري)',
                ),
                hintText: role == Role.principal
                    ? t.say(
                        'Hospital director',
                        'مدیر شفاخانه',
                        'د روغتون مدیر',
                      )
                    : t.say('Designer', 'طراح', 'ډیزاینر'),
                prefixIcon: const Icon(Icons.work_outline_rounded),
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            key: const Key('detail'),
            controller: detail,
            maxLength: 64,
            enabled: !saving,
            decoration: InputDecoration(
              labelText: t.detail(role!),
              prefixIcon: Icon(
                role!.teaches
                    ? Icons.menu_book_rounded
                    : Icons.account_balance_outlined,
              ),
            ),
            validator: (s) => role == Role.teacher && (s ?? '').trim().isEmpty
                ? t.required
                : null,
          ),
          if (needsGrade) ...[
            const SizedBox(height: 8),
            Text(
              role == Role.teacher ? t.grades : t.gradeOne,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            if (role == Role.teacher) Caption(t.pickMany),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (int i = 1; i <= 12; i++)
                  Semantics(
                    label: t.grade(i),
                    child: ChoiceChip(
                      key: Key('grade-$i'),
                      label: Text(t.number(i)),
                      showCheckmark: false,
                      selectedColor: c.primary,
                      labelStyle: TextStyle(
                        color: grades.contains(i) ? c.onPrimary : c.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      selected: grades.contains(i),
                      onSelected: saving
                          ? null
                          : (v) => setState(() {
                              if (role == Role.pupil) grades.clear();
                              if (v || role == Role.pupil) {
                                grades.add(i);
                              } else {
                                grades.remove(i);
                              }
                              missingGrade = grades.isEmpty;
                            }),
                    ),
                  ),
              ],
            ),
            if (missingGrade)
              Text(t.selectGrade, style: TextStyle(color: c.error)),
          ],
          if (widget.previous == null) ...[
            const SizedBox(height: 18),
            Text(
              t.choosePin,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Caption(t.pinHint),
            const SizedBox(height: 14),
            PinField(
              key: const Key('profile-pin'),
              controller: pin,
              enabled: !saving,
              label: t.pinLabel,
              next: true,
            ),
            const SizedBox(height: 14),
            PinField(
              key: const Key('profile-confirm'),
              controller: confirmation,
              match: pin,
              enabled: !saving,
              label: t.repeatPin,
              submit: submit,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.phone_android_outlined, size: 18, color: c.secondary),
              const SizedBox(width: 8),
              Expanded(child: Caption(t.localHelp)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final editing = widget.previous != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) move(-1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 510),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          key: const Key('back'),
                          tooltip: t.back,
                          onPressed: saving ? null : () => move(-1),
                          icon: const BackButtonIcon(),
                        ),
                        const Spacer(),
                        const Flexible(
                          flex: 5,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Wordmark(size: 35),
                          ),
                        ),
                        const Spacer(),
                        if (editing)
                          IconButton(
                            key: const Key('cancel-edit'),
                            tooltip: t.cancel,
                            onPressed: saving ? null : widget.onLeave,
                            icon: const Icon(Icons.close_rounded),
                          )
                        else
                          const DisplayMenu(),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Surface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t.step(step),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (int i = 1; i <= 3; i++)
                                Expanded(
                                  child: AnimatedContainer(
                                    duration:
                                        MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 230),
                                    margin: EdgeInsetsDirectional.only(
                                      end: i == 3 ? 0 : 6,
                                    ),
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: i <= step
                                          ? c.primary
                                          : c.outlineVariant,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Semantics(
                            header: true,
                            child: Text(
                              [t.language, t.chooseRole, t.about][step - 1],
                              style: const TextStyle(
                                fontSize: 25,
                                height: 1.35,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Caption(
                            [t.changeLater, t.roleInfo, t.private][step - 1],
                          ),
                          const SizedBox(height: 24),
                          Reveal(
                            key: ValueKey(step),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (step == 1)
                                  ...languages()
                                else if (step == 2)
                                  ...roles()
                                else
                                  fields(),
                              ],
                            ),
                          ),
                          if (error)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                t.fail,
                                style: TextStyle(color: c.error),
                              ),
                            ),
                          const SizedBox(height: 16),
                          FilledButton(
                            key: const Key('continue'),
                            onPressed: saving || (step == 2 && role == null)
                                ? null
                                : submit,
                            child: saving
                                ? const SizedBox.square(
                                    dimension: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    step == 3
                                        ? (editing ? t.save : t.create)
                                        : t.onward,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Caption(t.local, center: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.direction,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final TextDirection? direction;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(17);
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.primary.withValues(alpha: .08) : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? c.primary : c.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 13),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: selected ? c.primary : c.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        icon,
                        color: selected ? c.onPrimary : c.onSurfaceVariant,
                        size: 23,
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          textDirection: direction,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: selected ? c.primary : c.onSurface,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: selected ? c.primary : c.outline,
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
