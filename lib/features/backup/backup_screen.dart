import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';
import '../../core/storage/backup_store.dart';
import '../../core/storage/backup_cipher.dart';
import '../daily/labels.dart';
import 'files.dart';
import 'labels.dart';

part 'panels.dart';

enum _Step { home, create, unlock, review }

class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    required this.store,
    required this.language,
    this.files = const BackupFiles(),
  });
  final BackupStore store;
  final BackupFiles files;
  final Language language;
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final password = TextEditingController(), repeat = TextEditingController();
  late Language language = widget.language;
  _Step step = _Step.home;
  BackupSummary? local;
  BackupReview? review;
  Uint8List? encrypted;
  bool books = true, busy = false, exportFirst = false;
  String? error, notice;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    password.dispose();
    repeat.dispose();
    scroll.dispose();
    super.dispose();
  }

  void revealError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && error != null && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void top() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void go(_Step next, {String? message}) {
    FocusManager.instance.primaryFocus?.unfocus();
    password.clear();
    repeat.clear();
    top();
    setState(() {
      step = next;
      notice = message;
      error = null;
      if (next != _Step.unlock) encrypted = null;
      if (next == _Step.home) {
        review = null;
        exportFirst = false;
        books = true;
      }
    });
  }

  void back() {
    if (busy) return;
    if (step == _Step.home) {
      Navigator.pop(context);
    } else if (step == _Step.create && exportFirst) {
      exportFirst = false;
      go(_Step.review);
    } else {
      go(_Step.home);
    }
  }

  Future<void> attempt(Future<void> Function() action) async {
    if (busy) return;
    final t = Strings(language);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        if (e == BackupProblem.stale) {
          go(_Step.home);
          try {
            local = await widget.store.summary();
          } catch (_) {
            local = null;
          }
        }
        if (mounted) {
          setState(() => error = t.issue(e));
          revealError();
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() => attempt(() async {
    final data = await widget.store.summary();
    if (mounted) setState(() => local = data);
  });
  Future<void> choose() => attempt(() async {
    final file = await widget.files.pick();
    if (file == null || !mounted) return;
    checkHeader(file);
    encrypted = file;
    go(_Step.unlock);
  });
  Future<void> unlock() => attempt(() async {
    if (!validPassphrase(password.text)) throw BackupProblem.password;
    final info = await widget.store.review(encrypted!, password.text);
    if (!mounted) return;
    review = info;
    local = info.local;
    go(_Step.review);
  });
  Future<void> save() async {
    final t = Strings(language);
    if (!validPassphrase(password.text) || repeat.text != password.text) {
      setState(
        () => error = !validPassphrase(password.text)
            ? t.issue(BackupProblem.password)
            : t.differentPass,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      revealError();
      return;
    }
    await attempt(() async {
      final bytes = await widget.store.export(password.text, withBooks: books);
      if (!mounted) return;
      final now = DateTime.now();
      final timestamp = now
          .toIso8601String()
          .split('.')
          .first
          .replaceAll(':', '')
          .replaceAll('-', '');
      final path = 'Agah-${books ? "Full" : "Study"}-$timestamp.agah';
      final saved = await widget.files.save(path, bytes);
      if (!mounted || !saved) return;
      go(
        exportFirst ? _Step.review : _Step.home,
        message: kIsWeb ? t.sent : t.savedBackup,
      );
      exportFirst = false;
    });
  }

  String _warning(Strings t, BackupReview info) {
    return [
      if (info.local.name != null) t.beforeRestore,
      if (!info.withBooks)
        t.libraryOff
      else if (info.local.name != null)
        t.replaceBooks,
    ].join('\n');
  }

  Future<void> confirm(BuildContext ctx) async {
    final info = review!;
    final t = ctx.t;
    final replace = info.local.name != null;
    final caption = replace ? t.replaceBackup : t.restoreNow;
    final result = await showDialog<bool>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialog) => Localizations.override(
        context: dialog,
        locale: Locale(language.name),
        child: AlertDialog(
          scrollable: true,
          title: Text(caption),
          content: Text(
            [
              info.incoming.name!,
              if (replace || !info.withBooks) _warning(t, info),
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              key: const Key('cancel-restore'),
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              key: const Key('confirm-restore'),
              style: replace
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(dialog).colorScheme.error,
                    )
                  : null,
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(caption),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result != true) return;
    await attempt(() async {
      await widget.store.restore(info);
      if (mounted) Navigator.pop(context, true);
    });
  }

  List<Widget> contents(BuildContext ctx) {
    final t = ctx.t;
    final c = Theme.of(ctx).colorScheme;
    final data = local!;
    final info = review;
    const gap = SizedBox(height: 16);
    final fresh = data.name == null;
    final fileButton = OutlinedButton.icon(
      key: const Key('pick-backup'),
      onPressed: choose,
      icon: const Icon(Icons.drive_folder_upload_outlined),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      label: Text(fresh ? t.chooseBackup : t.restoreFile),
    );
    switch (step) {
      case _Step.home:
        return [
          if (fresh) ...[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final (l, text) in [
                  (Language.fa, 'فارسی (دری)'),
                  (Language.ps, 'پښتو'),
                  (Language.en, 'English'),
                ])
                  ChoiceChip(
                    key: Key('backup-${l.name}'),
                    selected: language == l,
                    label: Text(text),
                    onSelected: (_) => setState(() {
                      language = l;
                      error = null;
                    }),
                  ),
              ],
            ),
            gap,
            Surface(
              child: Column(
                children: [
                  Icon(Icons.folder_open_rounded, color: c.primary, size: 52),
                  gap,
                  Text(t.restoreFile, style: _heading),
                  gap,
                  Caption(t.pickHelp, center: true),
                ],
              ),
            ),
          ] else ...[
            _Inventory(data),
            gap,
            FilledButton.icon(
              key: const Key('new-backup'),
              onPressed: () {
                books = true;
                go(_Step.create);
              },
              icon: const Icon(Icons.file_download_outlined),
              label: Text(t.makeBackup),
            ),
          ],
          const SizedBox(height: 12),
          fileButton,
          gap,
          _Hint(t.moveHelp, title: t.portable, icon: Icons.swap_horiz_rounded),
        ];
      case _Step.create:
        return [
          Surface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.folder_copy_outlined, color: c.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        books ? t.fullFile : t.lightFile,
                        style: _heading,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Caption(t.allRoles),
                const Divider(height: 24),
                SwitchListTile.adaptive(
                  key: const Key('include-books'),
                  contentPadding: EdgeInsets.zero,
                  value: books,
                  onChanged: (v) => setState(() {
                    books = v;
                    error = null;
                  }),
                  title: Text(
                    t.includeBooks,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${t.number(data.books)} · ${_size(t, data.pdfBytes)}',
                    textDirection: TextDirection.ltr,
                    textAlign: language == Language.en
                        ? TextAlign.left
                        : TextAlign.right,
                  ),
                ),
                Caption(books ? t.libraryOn : t.libraryOff),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Password(password, t.newPassword, 'backup-password', next: true),
          gap,
          _Password(repeat, t.repeatPass, 'repeat-password'),
          gap,
          _Hint(t.noRecovery, icon: Icons.key_rounded),
          gap,
          FilledButton.icon(
            key: const Key('export-backup'),
            onPressed: save,
            icon: const Icon(Icons.file_download_outlined),
            label: Text(t.saveFile),
          ),
        ];
      case _Step.unlock:
        return [
          Surface(
            child: Column(
              children: [
                Icon(Icons.lock_person_outlined, size: 44, color: c.primary),
                gap,
                Text(t.lockLabel, style: _heading),
                const SizedBox(height: 5),
                Caption(_size(t, encrypted!.length), center: true),
                gap,
                Caption(t.verifyHint, center: true),
              ],
            ),
          ),
          gap,
          _Password(password, t.passwordLabel, 'unlock-password'),
          gap,
          FilledButton.icon(
            key: const Key('unlock-backup'),
            onPressed: unlock,
            icon: const Icon(Icons.lock_open_outlined),
            label: Text(t.verifyFile),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: choose, child: Text(t.chooseBackup)),
          gap,
          Caption(t.noChanges, center: true),
        ];
      case _Step.review:
        return [
          _Inventory(
            info!.incoming,
            created: info.created,
            withBooks: info.withBooks,
          ),
          gap,
          if (!fresh) ...[
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.devices_rounded),
              title: Text(t.onDevice),
              subtitle: Text(
                data.name!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              children: [_Inventory(data)],
            ),
            gap,
          ],
          if (!fresh || !info.withBooks) ...[
            _Hint(
              _warning(t, info),
              warning: !fresh,
              icon: Icons.info_outline_rounded,
            ),
            gap,
          ],
          if (!fresh) ...[
            OutlinedButton(
              key: const Key('save-before'),
              onPressed: () {
                exportFirst = true;
                books = true;
                go(_Step.create);
              },
              child: Text(t.copyFirst, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            key: const Key('restore-backup'),
            onPressed: () => confirm(ctx),
            icon: const Icon(Icons.restore_rounded),
            label: Text(fresh ? t.restoreNow : t.replaceBackup),
          ),
          TextButton(
            key: const Key('discard-backup'),
            onPressed: back,
            child: Text(t.cancel),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    locale: Locale(language.name),
    child: Builder(
      builder: (ctx) {
        final t = ctx.t;
        final title = switch (step) {
          _Step.home => t.backups,
          _Step.create => t.makeBackup,
          _Step.unlock => t.restoreFile,
          _Step.review => t.previewBackup,
        };
        return PopScope(
          canPop: !busy && step == _Step.home,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && !busy) back();
          },
          child: Scaffold(
            appBar: AppBar(
              leading: BackButton(onPressed: busy ? () {} : back),
              title: Text(title, style: _heading, maxLines: 2),
            ),
            body: SafeArea(
              child: Stack(
                children: [
                  AbsorbPointer(
                    absorbing: busy,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SingleChildScrollView(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (notice != null) ...[
                                  Semantics(
                                    liveRegion: true,
                                    child: _Hint(
                                      notice!,
                                      icon: Icons.check_circle_outline,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                if (local != null) ...contents(ctx),
                                if (error != null) ...[
                                  const SizedBox(height: 12),
                                  Semantics(
                                    liveRegion: true,
                                    child: _Hint(error!, warning: true),
                                  ),
                                  if (local == null)
                                    TextButton(
                                      onPressed: load,
                                      child: Text(t.retry),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (busy)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Theme.of(ctx).colorScheme.surface
                            .withValues(alpha: .94),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 22),
                              Text(switch (step) {
                                _Step.create => t.savingFile,
                                _Step.review => t.restoring,
                                _ => t.checking,
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
