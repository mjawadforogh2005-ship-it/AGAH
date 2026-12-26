import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/localization/strings.dart';
import '../../core/models/planner.dart';
import 'labels.dart';
import 'calendar.dart';
import 'browser_none.dart'
    if (dart.library.js_interop) 'browser_web.dart'
    as browser;

/// The host stays above all routes, including the PDF reader.
class ReminderHost extends StatefulWidget {
  const ReminderHost({
    super.key,
    required this.plan,
    required this.store,
    required this.child,
  });
  final Planner? plan;
  final PlannerStore store;
  final Widget child;
  @override
  State<ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends State<ReminderHost>
    with WidgetsBindingObserver {
  Timer? timer, dismiss;
  bool scanning = false, pending = false;
  List<AlertItem> visible = [];
  final seen = <String>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    reschedule();
  }

  @override
  void didUpdateWidget(ReminderHost old) {
    super.didUpdateWidget(old);
    if (old.plan != widget.plan || old.store != widget.store) {
      visible = [];
      if (widget.plan?.profile == null || old.store != widget.store) {
        seen.clear();
      }
      reschedule();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reschedule();
  }

  void reschedule() {
    timer?.cancel();
    if (widget.plan?.profile == null) return;
    final now = DateTime.now();
    timer = Timer(
      Duration(milliseconds: 60100 - now.second * 1000 - now.millisecond),
      reschedule,
    );
    unawaited(scan(now));
  }

  Future<void> scan(DateTime now) async {
    if (scanning) {
      pending = true;
      return;
    }
    scanning = true;
    final snapshot = widget.plan!;
    final t = context.t;
    try {
      final due = alertsDue(snapshot, now);
      seen.removeWhere((k) => !due.any((a) => a.key == k));
      final fresh = <AlertItem>[];
      for (final item in due) {
        if (seen.contains(item.key)) continue;
        final send = await widget.store.claimAlert(item.key, now);
        if (!mounted || widget.plan != snapshot) return;
        seen.add(item.key);
        if (!send) continue;
        fresh.add(item);
        if (snapshot.alerts.desktop) {
          browser.notify(
            'Agah · ${item.task
                ? t.reminderTask
                : item.exam
                ? t.reminderExam
                : t.reminderLesson}',
            line(item, t),
            item.key,
          );
        }
      }
      if (mounted && widget.plan == snapshot && fresh.isNotEmpty) {
        dismiss?.cancel();
        setState(() => visible = fresh);
        dismiss = Timer(const Duration(seconds: 30), hide);
      }
    } catch (_) {
      // A temporarily unavailable database will be checked again next minute.
    } finally {
      scanning = false;
      if (pending && mounted) {
        pending = false;
        reschedule();
      }
    }
  }

  String line(AlertItem item, Strings t) => [
    item.title,
    if (item.context.isNotEmpty) item.context,
    t.time(minuteOf(item.when)),
  ].join(' · ');
  void hide() {
    dismiss?.cancel();
    if (mounted) setState(() => visible = []);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    dismiss?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (visible.isNotEmpty)
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 520,
                    maxHeight: MediaQuery.sizeOf(context).height * .45,
                  ),
                  child: Material(
                    elevation: 8,
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(19),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            14,
                            16,
                            10,
                            12,
                          ),
                          child: Icon(Icons.notifications_active_outlined),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Semantics(
                              liveRegion: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final item in visible) ...[
                                    Text(
                                      item.task
                                          ? t.reminderTask
                                          : item.exam
                                          ? t.reminderExam
                                          : t.reminderLesson,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(line(item, t)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('dismiss-alert'),

                          onPressed: hide,
                          icon: Icon(
                            Icons.close_rounded,
                            semanticLabel: MaterialLocalizations.of(context)
                                .closeButtonTooltip,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key, required this.plan, required this.store});
  final Planner plan;
  final PlannerStore store;
  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings> {
  late var lead = widget.plan.alerts.lead;
  late var tasks = widget.plan.alerts.tasks;
  late var desktop = widget.plan.alerts.desktop && browser.granted;
  late var denied = widget.plan.alerts.desktop && !browser.granted;
  bool busy = false;
  AlertPrefs get settings =>
      AlertPrefs(lead: lead, tasks: tasks, desktop: desktop);
  bool get canSaveCalendar =>
      kIsWeb ||
      [
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.macOS,
      ].contains(defaultTargetPlatform);
  void message(String msg) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> export() async {
    final t = context.t;
    setState(() => busy = true);
    try {
      final input = Planner(
        lessons: widget.plan.lessons,
        exams: widget.plan.exams,
        tasks: widget.plan.tasks,
        alerts: settings,
      );
      final ics = calendarFile(input, DateTime.now());
      if (ics == null) {
        message(t.emptyCalendar);
        return;
      }
      const name = 'Agah.ics';
      final path = kIsWeb
          ? name
          : (await getSaveLocation(
              suggestedName: name,
              acceptedTypeGroups: const [
                XTypeGroup(label: 'Calendar', extensions: ['ics']),
              ],
            ))?.path;
      if (path == null) return;
      await XFile.fromData(
        Uint8List.fromList(utf8.encode(ics)),
        name: name,
        mimeType: 'text/calendar',
      ).saveTo(path);
      if (mounted) message(t.exported);
    } catch (_) {
      if (mounted) message(t.fail);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      await widget.store.saveAlerts(settings);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        message(context.t.fail);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t.reminders)),
      body: Panel(
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      key: const Key('lead'),
                      initialValue: lead,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: t.lessonBell),
                      items: [
                        for (final n in leadChoices)
                          DropdownMenuItem(
                            value: n,
                            child: Text(t.leadTitle(n)),
                          ),
                      ],
                      onChanged: (v) => setState(() => lead = v!),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      key: const Key('task-alerts'),
                      contentPadding: EdgeInsets.zero,
                      value: tasks,
                      title: Text(t.taskBell),
                      subtitle: Text(t.taskHelp),
                      onChanged: (v) => setState(() => tasks = v),
                    ),
                    if (kIsWeb)
                      SwitchListTile.adaptive(
                        key: const Key('browser-alerts'),
                        contentPadding: EdgeInsets.zero,
                        value: desktop,
                        title: Text(t.browserBell),
                        subtitle: Text(denied ? t.denied : t.browserHelp),
                        onChanged: (v) async {
                          setState(() => busy = true);
                          final ok = v && await browser.request();
                          if (mounted) {
                            setState(() {
                              desktop = ok;
                              denied = v && !ok;
                              busy = false;
                            });
                          }
                        },
                      ),
                    const Divider(height: 24),
                    Caption(t.running),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('save-alerts'),
                      onPressed: busy ? null : save,
                      child: Text(t.save),
                    ),
                  ],
                ),
              ),
              if (canSaveCalendar) ...[
                const SizedBox(height: 16),
                Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Caption(t.exportHint),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('calendar'),
                        onPressed: export,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(t.exportTitle),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
