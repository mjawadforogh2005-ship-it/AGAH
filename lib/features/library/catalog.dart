part of 'library.dart';

class _Catalog extends StatefulWidget {
  const _Catalog({
    required this.gradeChooser,
    required this.grade,
    required this.lang,
    required this.changeLanguage,
    required this.pick,
  });
  final Widget gradeChooser;
  final int grade;
  final String lang;
  final ValueChanged<String> changeLanguage;
  final Future<void> Function({bool sample, Details? suggested}) pick;
  @override
  State<_Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<_Catalog> {
  final query = TextEditingController();
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  late final entries = rootBundle
      .loadString('assets/books/catalog.json')
      .then((s) => (jsonDecode(s) as List).cast<Map<String, dynamic>>());
  Future<void> open(String url) async {
    try {
      final uri = Uri.parse(url);
      if (uri.scheme != 'https' ||
          uri.host != 'moe.gov.af' ||
          !await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
            webOnlyWindowName: '_blank',
          )) {
        throw StateError('Link unavailable');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.linkError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Material(
          color: c.primary.withValues(alpha: .065),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: c.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Caption(t.linkInfo)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 13),
        TextField(
          key: const Key('catalog-search'),
          controller: query,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: t.say('Find a subject', 'جستجوی مضمون', 'مضمون ولټوئ'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    key: const Key('catalog-clear'),
                    tooltip: t.say('Clear', 'پاک کردن', 'پاکول'),
                    onPressed: () => setState(query.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: widget.gradeChooser),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: widget.lang,
                items: const [
                  DropdownMenuItem(value: 'fa', child: Text('فارسی (دری)')),
                  DropdownMenuItem(value: 'ps', child: Text('پښتو')),
                ],
                onChanged: (s) => widget.changeLanguage(s!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: entries,
          builder: (context, result) {
            if (result.hasError) return Caption(t.failedRead);
            if (!result.hasData) return const LinearProgressIndicator();
            final term = normalized(query.text);
            final matches = result.requireData
                .where(
                  (m) =>
                      m['grade'] == widget.grade &&
                      m['lang'] == widget.lang &&
                      normalized(m['subject'] as String).contains(term),
                )
                .toList();
            if (matches.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Caption(t.empty, center: true),
              );
            }
            return Surface(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                children: [
                  for (final (i, m) in matches.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        color: c.outlineVariant,
                        indent: 16,
                        endIndent: 16,
                      ),
                    ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 4,
                      ),
                      horizontalTitleGap: 8,
                      minLeadingWidth: 20,
                      title: Text(
                        m['subject'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      leading: MediaQuery.sizeOf(context).width < 378
                          ? null
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.primaryContainer,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(9),
                                child: Icon(
                                  Icons.menu_book_rounded,
                                  size: 21,
                                  color: c.onPrimaryContainer,
                                ),
                              ),
                            ),
                      subtitle: const Text(
                        'moe.gov.af',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 12),
                      ),
                      onTap: () => open(m['url'] as String),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: t.openOnline,
                            onPressed: () => open(m['url'] as String),
                            icon: const Icon(Icons.open_in_new_rounded),
                          ),
                          IconButton(
                            tooltip: t.importing,
                            onPressed: () => widget.pick(
                              suggested: (
                                title:
                                    '${m["subject"]} · ${t.grade(widget.grade)}',
                                subject: m['subject'] as String,
                                grade: widget.grade,
                              ),
                            ),
                            icon: const Icon(Icons.upload_file_outlined),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
