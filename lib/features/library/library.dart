import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/storage/library_store.dart';
import '../../core/models/planner.dart';
import '../../core/localization/strings.dart';
import '../../app/theme.dart';
import 'labels.dart';

part 'catalog.dart';
part 'reader.dart';
part 'marks.dart';
part 'tools.dart';

const maxPdfSize = 64 * 1024 * 1024;
typedef Details = ({String title, String subject, int grade});

Future<PdfDocument> openLocalPdf(Uint8List bytes) async {
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(bytes);
  if (doc.pages.isEmpty) {
    await doc.dispose();
    throw const FormatException();
  }
  return doc;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.store, required this.plan});
  final LibraryStore store;
  final Planner plan;
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final store = widget.store;
  late final profile = widget.plan.profile!;
  late int grade = profile.grades.firstOrNull ?? 1;
  late String lang = profile.language == Language.ps ? 'ps' : 'fa';
  List<Book>? books;
  int? gradeFilter;
  String? subjectFilter;
  bool loading = false, catalog = false, failed = false;
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    try {
      final result = await store.books();
      if (!mounted) return;
      setState(() {
        books = result;
        failed = false;
        if (!result.any((b) => b.subject == subjectFilter)) {
          subjectFilter = null;
        }
        if (!result.any((b) => b.grade == gradeFilter)) gradeFilter = null;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
      );
  }

  void resetFilters() {
    gradeFilter = null;
    subjectFilter = null;
    search.clear();
  }

  Future<void> read(Book book, {String? notice}) async {
    if (!mounted) return;
    if (notice != null) message(notice);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReaderScreen(plan: widget.plan, book: book, store: store),
      ),
    );
    if (mounted) await refresh();
  }

  Future<Details?> details(Details preset) async {
    return showDialog<Details>(
      context: context,
      builder: (_) => _DetailsDialog(preset: preset),
    );
  }

  Future<void> add({bool sample = false, Details? suggested}) async {
    if (loading) return;
    final t = context.t;
    setState(() => loading = true);
    Book? result;
    bool existed = false;
    bool writing = false;
    try {
      late Uint8List data;
      late Details info;
      if (sample) {
        final buffer = await rootBundle.load(
          'assets/books/algebra-${t.lang.name}.pdf',
        );
        data = Uint8List.sublistView(buffer);
        info = (title: t.sample, subject: t.math, grade: 10);
      } else {
        final file = await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(
              label: 'PDF',
              extensions: ['pdf'],
              mimeTypes: ['application/pdf'],
              uniformTypeIdentifiers: ['com.adobe.pdf'],
            ),
          ],
        );
        if (file == null || !mounted) return;
        if (await file.length() > maxPdfSize) {
          if (mounted) message(t.tooBig);
          return;
        }
        data = await file.readAsBytes();
        if (!mounted) return;
        if (data.length > maxPdfSize) {
          message(t.tooBig);
          return;
        }
        final filename = file.name
            .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
            .trim();
        info =
            suggested ??
            (
              title: filename,
              subject: profile.role.teaches ? profile.detail : '',
              grade:
                  gradeFilter ??
                  profile.grades.firstOrNull ??
                  (profile.role == Role.principal ? 1 : 0),
            );
      }
      // Read the actual PDF before persisting any metadata or binary data.
      final pdf = await openLocalPdf(data);
      final pages = pdf.pages.length;
      await pdf.dispose();
      if (!mounted) return;
      if (!sample) {
        final edited = await details(info);
        if (edited == null || !mounted) return;
        info = edited;
      }
      writing = true;
      final (book, added) = await store.add(
        title: info.title,
        subject: info.subject,
        grade: info.grade,
        pages: pages,
        data: data,
      );
      result = book;
      existed = !added;
      if (!mounted) return;
      setState(() {
        catalog = false;
        resetFilters();
      });
      await refresh();
    } catch (_) {
      if (mounted) message(writing ? t.fail : t.invalidFile);
    } finally {
      if (mounted) setState(() => loading = false);
    }
    if (mounted && result != null) {
      await read(result, notice: existed && !sample ? t.duplicate : null);
    }
  }

  Future<void> manage(Book b, String action) async {
    final t = context.t;
    try {
      if (action == 'edit') {
        final info = await details((
          title: b.title,
          subject: b.subject,
          grade: b.grade,
        ));
        if (info == null) return;
        await store.updateBook(b.id, info.title, info.subject, info.grade);
        if (mounted) resetFilters();
      } else {
        if (!await confirmEntry(context, t.removeBook, t.removeInfo)) return;
        await store.remove(b.id);
      }
      if (mounted) await refresh();
    } catch (_) {
      if (mounted) message(t.fail);
    }
  }

  Widget selectGrade({required bool remote}) {
    final t = context.t;
    return DropdownButtonFormField<int>(
      key: ValueKey('grade-$remote-${remote ? grade : gradeFilter}'),
      isExpanded: true,
      initialValue: remote ? grade : gradeFilter ?? -1,
      decoration: InputDecoration(
        labelText: remote ? t.say('Grade', 'صنف', 'ټولګی') : t.level,
      ),
      items: [
        if (!remote) DropdownMenuItem(value: -1, child: Text(t.allGrades)),
        for (int g = remote ? 1 : 0; g <= 12; g++)
          DropdownMenuItem(value: g, child: Text(t.gradeLabel(g))),
      ],
      onChanged: (v) => setState(() {
        if (remote) {
          grade = v!;
        } else {
          gradeFilter = v == -1 ? null : v;
        }
      }),
    );
  }

  Widget localPane() {
    final t = context.t;
    final entries = books;
    if (failed) {
      return Center(
        child: TextButton(onPressed: refresh, child: Text(t.retry)),
      );
    }
    if (entries == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final q = normalized(search.text);
    final subjects = entries.map((b) => b.subject).toSet().toList()..sort();
    final filtered = entries
        .where(
          (b) =>
              (gradeFilter == null || gradeFilter == b.grade) &&
              (subjectFilter == null || b.subject == subjectFilter) &&
              normalized('${b.title} ${b.subject}').contains(q),
        )
        .toList();
    final c = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (entries.isNotEmpty) ...[
          TextField(
            key: const Key('find-book'),
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: t.search,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(search.clear),
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: selectGrade(remote: false)),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('subject-${subjectFilter ?? ""}'),
                  initialValue: subjectFilter ?? '',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.subject),
                  items: [
                    DropdownMenuItem(value: '', child: Text(t.allSubjects)),
                    for (final s in subjects)
                      DropdownMenuItem(
                        value: s,
                        child: Text(
                          s,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) =>
                      setState(() => subjectFilter = v == '' ? null : v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Caption(t.empty),
                  TextButton(
                    onPressed: () => setState(resetFilters),
                    child: Text(t.allSubjects),
                  ),
                ],
              ),
            ),
          for (final b in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BookTile(
                book: b,
                onTap: () => read(b),
                onAction: (a) => manage(b, a),
              ),
            ),
        ],
        if (!entries.any((e) => e.title == t.sample) &&
            q.isEmpty &&
            subjectFilter == null &&
            (gradeFilter == null || gradeFilter == 10)) ...[
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: c.primary.withValues(alpha: .075),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.functions_rounded, color: c.primary),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        '${t.math}  ·  ${t.grade(10)}',
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  t.sample,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Caption(t.sampleIntro),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('read-sample'),
                  onPressed: () => add(sample: true),
                  icon: const Icon(Icons.auto_stories_outlined),
                  label: Text(t.trySample),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Caption(t.localHelpBooks),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return PopScope(
      canPop: !loading,
      child: Scaffold(
        appBar: AppBar(title: Text(t.library), centerTitle: true),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: SegmentedButton<bool>(
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: Theme.of(context)
                            .colorScheme
                            .primary,
                        selectedForegroundColor: Theme.of(context)
                            .colorScheme
                            .onPrimary,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: false, label: Text(t.mine)),
                        ButtonSegment(value: true, label: Text(t.official)),
                      ],
                      selected: {catalog},
                      onSelectionChanged: loading
                          ? null
                          : (s) => setState(() => catalog = s.first),
                    ),
                  ),
                  if (loading) const LinearProgressIndicator(),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: loading,
                      child: catalog
                          ? _Catalog(
                              gradeChooser: selectGrade(remote: true),
                              grade: grade,
                              lang: lang,
                              changeLanguage: (v) => setState(() => lang = v),
                              pick: add,
                            )
                          : localPane(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: FilledButton.icon(
                      key: const Key('import-file'),
                      onPressed: loading ? null : () => add(),
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(t.importing),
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

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.onTap,
    required this.onAction,
  });
  final Book book;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final b = book;
    final c = Theme.of(context).colorScheme;
    final ink = const [
      Color(0xff185aab),
      Color(0xff007662),
      Color(0xff6443aa),
      Color(0xffac4f1b),
    ][(b.id - 1) % 4];
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        key: Key('book-${b.id}'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 15, 5, 15),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadiusDirectional.horizontal(
                    start: Radius.circular(5),
                    end: Radius.circular(11),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(ink, Colors.white, .14)!,
                      ink,
                      Color.lerp(ink, Colors.black, .18)!,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ink.withValues(alpha: .13),
                      blurRadius: 9,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Stack(
                  children: [
                    PositionedDirectional(
                      start: 5,
                      top: 1,
                      bottom: 1,
                      width: 2,
                      child: ColoredBox(color: Colors.white24),
                    ),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book_rounded, color: Colors.white),
                            SizedBox(height: 7),
                            Text(
                              'PDF',
                              style: TextStyle(
                                fontSize: 12,
                                letterSpacing: 1,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Caption('${b.subject} · ${t.gradeLabel(b.grade)}'),
                    const SizedBox(height: 9),
                    LinearProgressIndicator(
                      value: b.opened == 0 ? 0 : b.page / b.pages,
                      borderRadius: BorderRadius.circular(6),
                      color: c.secondary,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      t.pageOf(b.page, b.pages),
                      style: TextStyle(color: c.onSurfaceVariant, fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: onAction,
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(t.editText)),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(t.removeBook, style: TextStyle(color: c.error)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailsDialog extends StatefulWidget {
  const _DetailsDialog({required this.preset});
  final Details preset;
  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<_DetailsDialog> {
  late final title = TextEditingController(
    text: widget.preset.title.characters.take(96).toString(),
  );
  late final subject = TextEditingController(text: widget.preset.subject);
  late int grade = widget.preset.grade;
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    title.dispose();
    subject.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    String? check(String? v) => (v ?? '').trim().isEmpty ? t.required : null;
    return AlertDialog(
      title: Text(t.bookDetails),
      scrollable: true,
      content: SizedBox(
        width: 350,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('book-title'),
                controller: title,
                validator: check,
                maxLength: 96,
                decoration: InputDecoration(labelText: t.title),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('book-subject'),
                controller: subject,
                validator: check,
                maxLength: 64,
                decoration: InputDecoration(labelText: t.subject),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: grade,
                isExpanded: true,
                decoration: InputDecoration(labelText: t.level),
                items: [
                  for (int g = 0; g <= 12; g++)
                    DropdownMenuItem(value: g, child: Text(t.gradeLabel(g))),
                ],
                onChanged: (v) => grade = v!,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const Key('book-save'),
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(context, (
                title: title.text.trim(),
                subject: subject.text.trim(),
                grade: grade,
              ));
            }
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}
