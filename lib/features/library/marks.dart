part of 'library.dart';

const inks = [Color(0xffffcf27), Color(0xff21cf98), Color(0xffff709a)];
const _unit = Rect.fromLTWH(0, 0, 1, 1);

Rect _unitRect(Rect area, Size size) => Rect.fromLTRB(
  area.left / size.width,
  area.top / size.height,
  area.right / size.width,
  area.bottom / size.height,
).intersect(_unit);
List<double> _coords(Rect rect) => [
  rect.left,
  rect.top,
  rect.right,
  rect.bottom,
];

/// A drag is stored in page coordinates, independent of zoom, pixel ratio or
/// screen size. Adjacent glyphs in either direction form one highlight strip.
List<List<double>> highlightBoxes(Rect selection, Iterable<Rect> glyphs) {
  final drag = selection.intersect(_unit);
  if (drag.isEmpty) return [];
  final lines = <Rect>[];
  for (final r in glyphs) {
    if (r.isEmpty || !r.isFinite || !drag.contains(r.center)) continue;
    if (lines.isNotEmpty) {
      final p = lines.last;
      final sameLine =
          (r.center.dy - p.center.dy).abs() <
          math.max(r.height, p.height) * .64;
      if (sameLine && r.left <= p.right + .016 && r.right >= p.left - .016) {
        lines.last = p.expandToInclude(r);
        continue;
      }
    }
    lines.add(r);
  }
  if (lines.isEmpty || lines.length > 200) return [_coords(drag)];
  return [
    for (final box in lines) _coords(box.inflate(.0025).intersect(_unit)),
  ];
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.image,
    required this.transform,
    required this.marks,
    required this.shade,
    required this.onHighlight,
  });
  final ui.Image image;
  final TransformationController transform;
  final List<BookMark> marks;
  final int? shade;
  final ValueChanged<Rect> onHighlight;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  Offset? origin;
  Rect? draft;
  @override
  void didUpdateWidget(_Sheet old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image || old.shade != widget.shade) {
      origin = null;
      draft = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.shade != null;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: InteractiveViewer(
        panEnabled: !enabled,
        scaleEnabled: !enabled,
        minScale: 1,
        maxScale: 5,
        transformationController: widget.transform,
        child: Center(
          child: AspectRatio(
            aspectRatio: widget.image.width / widget.image.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                return MouseRegion(
                  cursor: enabled
                      ? SystemMouseCursors.precise
                      : SystemMouseCursors.basic,
                  child: GestureDetector(
                    key: const Key('pdf-sheet'),
                    behavior: HitTestBehavior.opaque,
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: !enabled
                        ? null
                        : (d) {
                            origin = d.localPosition;
                          },
                    onPanUpdate: !enabled
                        ? null
                        : (d) {
                            if (origin == null) return;
                            var box = Rect.fromPoints(origin!, d.localPosition);
                            if (box.height < .023 * size.height) {
                              box = Rect.fromCenter(
                                center: box.center,
                                width: box.width,
                                height: .023 * size.height,
                              );
                            }
                            setState(() => draft = _unitRect(box, size));
                          },
                    onPanEnd: !enabled
                        ? null
                        : (d) {
                            final selected = draft;
                            setState(() {
                              origin = null;
                              draft = null;
                            });
                            if (selected != null &&
                                selected.width > .008 &&
                                selected.height > .002) {
                              widget.onHighlight(selected);
                            }
                          },
                    onPanCancel: !enabled
                        ? null
                        : () => setState(() {
                            origin = null;
                            draft = null;
                          }),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: Colors.white,
                          child: RawImage(
                            image: widget.image,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _InkPainter(
                              widget.marks,
                              draft,
                              widget.shade ?? 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.marks, this.drag, this.shade);
  final List<BookMark> marks;
  final Rect? drag;
  final int shade;
  @override
  void paint(Canvas canvas, Size size) {
    void draw(Rect r, int i) {
      final box = Rect.fromLTRB(
        r.left * size.width,
        r.top * size.height,
        r.right * size.width,
        r.bottom * size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(2)),
        Paint()..color = inks[i].withValues(alpha: .44),
      );
    }

    for (final m in marks) {
      for (final r in m.boxes) {
        draw(Rect.fromLTRB(r[0], r[1], r[2], r[3]), m.shade);
      }
    }
    if (drag != null) draw(drag!, shade);
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      drag != old.drag || marks != old.marks || shade != old.shade;
}
