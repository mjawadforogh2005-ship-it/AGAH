part of 'library.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.plan,
    required this.book,
    required this.store,
  });
  final Planner plan;
  final Book book;
  final LibraryStore store;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final book = widget.book;
  late final store = widget.store;
  late int page = book.page;
  int? shade;
  final transform = TransformationController();
  PdfDocument? doc;
  ui.Image? image;
  bool loading = true, failed = false, writing = false;
  List<BookMark> marks = [];
  @override
  void initState() {
    super.initState();
    init();
  }

  @override
  void dispose() {
    image?.dispose();
    transform.dispose();
    doc?.dispose();
    super.dispose();
  }

  void alert(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> init() async {
    try {
      final file = await openLocalPdf(await store.load(book.id));
      if (!mounted) {
        await file.dispose();
        return;
      }
      doc = file;
      marks = await store.marks(book.id);
      if (mounted) await render(page);
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> render(int target) async {
    if (target < 1 || target > book.pages || doc == null) return;
    setState(() {
      loading = true;
      failed = false;
      shade = null;
    });
    try {
      final pdfPage = doc!.pages[target - 1];
      final scale = 1800 / math.max(pdfPage.width, pdfPage.height);
      final rendered = await pdfPage.renderForDisplay(
        fullWidth: pdfPage.width * scale,
        fullHeight: pdfPage.height * scale,
        backgroundColor: 0xffffffff,
      );
      if (rendered == null) throw StateError('Page unavailable');
      if (!mounted) {
        rendered.dispose();
        return;
      }
      image?.dispose();
      setState(() {
        transform.value = Matrix4.identity();
        image = rendered;
        page = target;
        loading = false;
      });
      try {
        await store.remember(book.id, target);
      } catch (_) {
        if (mounted) alert(context.t.fail);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
          page = target;
        });
      }
    }
  }

  Future<void> save(Future<void> Function() fn, {bool notify = false}) async {
    if (writing || !mounted) return;
    setState(() => writing = true);
    try {
      await fn();
      final current = await store.marks(book.id);
      if (!mounted) return;
      setState(() => marks = current);
      if (notify) alert(context.t.saved);
    } catch (_) {
      if (mounted) alert(context.t.fail);
    } finally {
      if (mounted) setState(() => writing = false);
    }
  }

  Future<void> paintMark(Rect selected) async {
    if (shade == null || writing) return;
    final ink = shade!;
    final target = page;
    final pdfPage = doc!.pages[page - 1];
    setState(() => shade = null);
    await save(() async {
      var boxes = [_coords(selected)];
      try {
        final raw = await pdfPage.loadText();
        if (raw != null && raw.charRects.length < 60000) {
          boxes = highlightBoxes(
            selected,
            raw.charRects.map(
              (r) => _unitRect(r.toRect(page: pdfPage), pdfPage.size),
            ),
          );
        }
      } catch (_) {
        // Only the selected area is needed for scanned or unextractable pages.
      }
      await store.annotate(
        book,
        target,
        MarkType.highlight,
        shade: ink,
        boxes: boxes,
      );
    });
  }

  Future<void> note() async {
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => _Input(title: ctx.t.addNote),
    );
    if (text != null && mounted) {
      await save(
        () => store.annotate(book, page, MarkType.note, text: text),
        notify: true,
      );
    }
  }

  Future<void> jump() async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _Input(title: ctx.t.jump, maxPage: book.pages),
    );
    if (mounted && result != null) await render(int.parse(result, radix: 10));
  }

  Future<void> list({bool teaching = false}) async {
    final target = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => teaching
            ? _Teaching(store, book, page, widget.plan)
            : _Annotations(store, marks),
      ),
    );
    if (!mounted) return;
    if (!teaching) await save(() async {});
    if (mounted && target != null) await render(target);
  }

  void zoom() {
    final view = transform.value;
    if (view.getMaxScaleOnAxis() > 1.05) {
      transform.value = Matrix4.identity();
      return;
    }
    final box = canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final mid = box.size.center(Offset.zero);
    transform.value = Matrix4.identity()
      ..translateByDouble(-mid.dx, -mid.dy, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
  }

  final canvasKey = GlobalKey();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = context.t;
    final current = marks.where((m) => m.page == page);
    final pin = current.where((m) => m.type == MarkType.bookmark).firstOrNull;
    final busy = loading || writing || failed;
    final teaching = widget.plan.profile!.role.teaches;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          book.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            key: const Key('bookmark'),
            tooltip: pin == null ? t.bookmark : t.unbookmark,
            onPressed: busy
                ? null
                : () => save(
                    () => pin == null
                        ? store.annotate(book, page, MarkType.bookmark)
                        : store.unmark(pin.id),
                  ),
            icon: Icon(
              pin == null ? Icons.bookmark_outline : Icons.bookmark_rounded,
              color: pin == null ? null : c.primary,
            ),
          ),
          IconButton(
            key: const Key('all-marks'),
            tooltip: t.annotations,
            onPressed: busy ? null : () => list(),
            icon: Badge(
              isLabelVisible: marks.isNotEmpty,
              label: Text(t.number(marks.length)),
              child: const Icon(Icons.list_alt_rounded),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: loading || writing ? null : page / book.pages,
              minHeight: 3,
              color: c.secondary,
            ),
            if (shade != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Wrap(
                  spacing: 3,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(t.drag, style: const TextStyle(fontSize: 13)),
                    for (int i = 0; i < inks.length; i++)
                      IconButton(
                        tooltip: [
                          t.say('Yellow', 'زرد', 'زېړ'),
                          t.say('Green', 'سبز', 'شین'),
                          t.say('Pink', 'گلابی', 'ګلابي'),
                        ][i],
                        onPressed: () => setState(() => shade = i),
                        icon: CircleAvatar(
                          radius: 13,
                          backgroundColor: inks[i],
                          child: i == shade
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.black,
                                )
                              : null,
                        ),
                      ),
                    IconButton(
                      onPressed: () => setState(() => shade = null),
                      tooltip: t.cancel,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Container(
                key: canvasKey,
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                color: c.surfaceContainerHighest,
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : failed
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(doc == null ? t.invalidFile : t.failedRead),
                            if (doc != null)
                              TextButton(
                                onPressed: () => render(page),
                                child: Text(t.retry),
                              ),
                          ],
                        ),
                      )
                    : _Sheet(
                        image: image!,
                        transform: transform,
                        marks: current
                            .where((m) => m.type == MarkType.highlight)
                            .toList(),
                        shade: shade,
                        onHighlight: paintMark,
                      ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  key: const Key('previous-page'),
                  tooltip: t.previous,
                  onPressed: loading || writing || page == 1
                      ? null
                      : () => render(page - 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Flexible(
                  child: TextButton(
                    key: const Key('jump-page'),
                    onPressed: loading || writing || doc == null ? null : jump,
                    child: Text(t.pageOf(page, book.pages)),
                  ),
                ),
                IconButton(
                  key: const Key('next-page'),
                  tooltip: t.nextPage,
                  onPressed: loading || writing || page == book.pages
                      ? null
                      : () => render(page + 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                ValueListenableBuilder(
                  valueListenable: transform,
                  builder: (context, m, _) {
                    final isZoom = m.getMaxScaleOnAxis() > 1.05;
                    return IconButton(
                      tooltip: isZoom ? t.zoomReset : t.zoomIn,
                      onPressed: busy ? null : zoom,
                      icon: Icon(
                        isZoom
                            ? Icons.fit_screen_outlined
                            : Icons.zoom_in_rounded,
                      ),
                    );
                  },
                ),
              ],
            ),
            const Divider(height: 1),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 3,
              children: [
                TextButton.icon(
                  key: const Key('marker-tool'),
                  style: shade == null
                      ? null
                      : TextButton.styleFrom(
                          backgroundColor: c.secondaryContainer,
                        ),
                  onPressed: busy
                      ? null
                      : () => setState(() => shade = shade == null ? 0 : null),
                  icon: const Icon(Icons.border_color_outlined, size: 19),
                  label: Text(t.highlight),
                ),
                TextButton.icon(
                  key: const Key('note-tool'),
                  onPressed: busy ? null : note,
                  icon: const Icon(Icons.note_add_outlined, size: 19),
                  label: Text(t.note),
                ),
                if (teaching)
                  TextButton.icon(
                    key: const Key('teaching-tool'),
                    onPressed: busy ? null : () => list(teaching: true),
                    icon: const Icon(Icons.co_present_outlined, size: 19),
                    label: Text(t.progress),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
