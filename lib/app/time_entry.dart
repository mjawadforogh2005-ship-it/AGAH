import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/models/clock_draft.dart';
import '../core/localization/strings.dart';
export '../core/models/clock_draft.dart';

class _Choices extends StatelessWidget {
  const _Choices(this.labels, this.keys, this.index, this.onChange);
  final List<String> labels, keys;
  final int index;
  final ValueChanged<int>? onChange;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (int i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  selected: index == i,
                  child: TextButton(
                    key: Key(keys[i]),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: index == i
                          ? c.primary
                          : Colors.transparent,
                      foregroundColor: index == i
                          ? c.onPrimary
                          : c.onSurfaceVariant,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: onChange == null ? null : () => onChange!(i),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TimeFormatSelector extends StatelessWidget {
  const TimeFormatSelector({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scope = DeviceOptions.of(context);
    if (scope == null) return const SizedBox.shrink();
    return _Choices(
      [
        t.say('12-hour', '۱۲ ساعته', '۱۲ ساعته'),
        t.say('24-hour', '۲۴ ساعته', '۲۴ ساعته'),
      ],
      const ['format-12', 'format-24'],
      t.twelve ? 0 : 1,
      (i) => scope.change('twelve', i == 0),
    );
  }
}

class TimeAndLockButton extends StatelessWidget {
  const TimeAndLockButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('time-lock'),
    icon: const Icon(Icons.schedule_rounded, size: 18),
    label: Text(context.t.timeAndLock),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (ctx) {
        final opts = DeviceOptions.of(ctx)!;
        final t = ctx.t;
        return AlertDialog(
          title: Text(t.timeAndLock),
          scrollable: true,
          content: SizedBox(
            width: 370,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TimeFormatSelector(),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  key: const Key('lock-on-leave'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    t.say(
                      'Lock in background',
                      'قفل در پس‌زمینه',
                      'په شالید کې قلف',
                    ),
                  ),
                  value: opts.lockOnLeave,
                  onChanged: (v) => opts.change('lockOnLeave', v),
                ),
                Text(
                  opts.lockOnLeave
                      ? t.say(
                          'Ask for the PIN every time I return to Agah.',
                          'هر بار که به آگاه برگردم، کد ورود بخواه.',
                          'هر ځل چې آګاه ته راشم، کوډ وغواړه.',
                        )
                      : t.say(
                          'Home keeps Agah unlocked while it stays in memory. A fresh start or manual lock requires the PIN.',
                          'بعد از زدن دکمهٔ خانه، تا وقتی آگاه در حافظه است، بدون کد برمی‌گردی. پس از قفل دستی یا شروع دوباره، کد لازم است.',
                          'تر څو چې آګاه په حافظه کې وي، له کورپاڼې بېرته بې له کوډه راګرځئ. د بیا پیل یا لاسي قلف وروسته کوډ اړین دی.',
                        ),
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const Key('time-done'),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(t.say('Done', 'تمام', 'بشپړ')),
            ),
          ],
        );
      },
    ),
  );
}

class TimeEntry extends StatefulWidget {
  const TimeEntry({
    super.key,
    required this.id,
    required this.label,
    required this.draft,
    this.optional = false,
    this.enabled = true,
    this.onChanged,
  });
  final String id, label;
  final ClockDraft draft;
  final bool enabled, optional;
  final VoidCallback? onChanged;
  @override
  State<TimeEntry> createState() => _TimeEntryState();
}

class _TimeEntryState extends State<TimeEntry> {
  final hourFocus = FocusNode(), minuteFocus = FocusNode();
  ClockDraft get draft => widget.draft;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    draft.format(context.t.twelve);
  }

  @override
  void dispose() {
    hourFocus.dispose();
    minuteFocus.dispose();
    super.dispose();
  }

  void changed() {
    setState(() {});
    widget.onChanged?.call();
  }

  void selectText(TextEditingController c) {
    c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
  }

  void advance() {
    if (draft.hour.text.isNotEmpty && draft.minute.text.isEmpty) {
      draft.minute.text = '00';
    }
    minuteFocus.requestFocus();
    selectText(draft.minute);
  }

  void editHour(String v) {
    if (!draft.paste(v)) {
      if (v.endsWith(':')) {
        draft.hour.text = v.substring(0, v.length - 1);
        advance();
      } else if (v.length == 2) {
        advance();
      }
    }
    changed();
  }

  Widget digit(bool hour) {
    final t = context.t;
    final label = hour
        ? t.say('Hour', 'ساعت', 'ساعت')
        : t.say('Minute', 'دقیقه', 'دقیقه');
    final c = hour ? draft.hour : draft.minute;
    return Expanded(
      child: Semantics(
        label: '${widget.label} · $label',
        child: TextField(
          key: Key(hour ? widget.id : '${widget.id}-minute'),
          controller: c,
          focusNode: hour ? hourFocus : minuteFocus,
          enabled: widget.enabled,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textInputAction: hour ? TextInputAction.next : TextInputAction.done,
          onEditingComplete: hour ? advance : () => minuteFocus.unfocus(),
          onTap: () => selectText(c),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              hour ? RegExp('[0-9۰-۹٠-٩:]') : RegExp('[0-9۰-۹٠-٩]'),
            ),
            LengthLimitingTextInputFormatter(hour ? 5 : 2),
          ],
          onChanged: hour ? editHour : (_) => changed(),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: label,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: hour ? (t.twelve ? '12' : '08') : '00',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final digits = Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          digit(true),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 5),
            child: Text(
              ':',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          digit(false),
        ],
      ),
    );
    final period = _Choices(
      [t.period(false), t.period(true)],
      ['${widget.id}-am', '${widget.id}-pm'],
      draft.pm ? 1 : 0,
      widget.enabled
          ? (i) {
              draft.pm = i == 1;
              changed();
            }
          : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: c.primary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (widget.optional && !draft.empty)
              IconButton(
                key: Key('${widget.id}-clear'),
                onPressed: widget.enabled
                    ? () {
                        draft.clear();
                        changed();
                      }
                    : null,
                tooltip: t.say('Clear time', 'پاک کردن ساعت', 'وخت پاک کړئ'),
                icon: const Icon(Icons.close_rounded, size: 19),
              ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            if (!t.twelve) return digits;
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (box.maxWidth < (t.lang.name == 'ps' ? 365 : 316) * scale) {
              return Column(
                children: [digits, const SizedBox(height: 10), period],
              );
            }
            return Row(
              children: [
                Expanded(flex: 46, child: digits),
                const SizedBox(width: 12),
                Expanded(flex: 54, child: period),
              ],
            );
          },
        ),
        if (draft.value == 1440 && t.twelve)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t.endOfDay),
          ),
      ],
    );
  }
}
