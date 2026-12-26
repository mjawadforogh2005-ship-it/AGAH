import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

// Both the launcher icon and the in-app mark are drawn by this painter.
class AgahMark extends CustomPainter {
  const AgahMark({this.maskable = false});
  final bool maskable;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    const rect = Rect.fromLTWH(0, 0, 100, 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(maskable ? 0 : 25)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff3777f7), Color(0xff204aca), Color(0xff20399e)],
        ).createShader(rect),
    );
    if (maskable) {
      canvas.translate(8, 8);
      canvas.scale(.84);
    }
    canvas.drawCircle(
      const Offset(50, 35),
      13,
      Paint()..color = const Color(0xffffcc61),
    );
    for (final flip in [false, true]) {
      canvas.save();
      if (flip) {
        canvas.translate(100, 0);
        canvas.scale(-1, 1);
      }
      final page = Path()
        ..moveTo(20, 32)
        ..quadraticBezierTo(40, 36, 48, 52)
        ..lineTo(48, 73)
        ..quadraticBezierTo(39, 61, 20, 58)
        ..quadraticBezierTo(18, 58, 18, 55)
        ..lineTo(18, 34)
        ..quadraticBezierTo(18, 32, 20, 32);
      canvas.drawPath(page, Paint()..color = Colors.white);
      final cover = Path()
        ..moveTo(14, 61)
        ..quadraticBezierTo(34, 62, 48, 78)
        ..quadraticBezierTo(31, 69, 14, 69)
        ..close();
      canvas.drawPath(cover, Paint()..color = const Color(0xff77f3df));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AgahMark oldDelegate) => oldDelegate.maskable != maskable;
}

/// An original school in a mountain valley. All paths are local to this
/// application. No network images, bitmap decoding or perpetual animation.
class Valley extends StatelessWidget {
  const Valley({super.key, this.mirror = false});
  final bool mirror;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _ValleyPainter(
          night: Theme.of(context).brightness == Brightness.dark,
          mirror: mirror,
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _ValleyPainter extends CustomPainter {
  const _ValleyPainter({required this.night, required this.mirror});
  final bool night, mirror;
  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    c.save();
    c.clipRect(Offset.zero & size);
    if (mirror) {
      c.translate(size.width, 0);
      c.scale(-1, 1);
    }
    final scale = math.max(size.width / 600, size.height / 500);
    c.translate(
      (size.width - 600 * scale) * .5,
      (size.height - 500 * scale) *
          (size.width > size.height * 1.64 ? .57 : .68),
    );
    c.scale(scale);
    const frame = Rect.fromLTWH(0, 0, 600, 500);
    Color col(int rgb) => Color(0xff000000 | rgb);
    Paint p(int color, [double alpha = 1]) =>
        Paint()..color = col(color).withValues(alpha: alpha);
    void box(
      double x,
      double y,
      double w,
      double h,
      int color, [
      double alpha = 1,
    ]) => c.drawRect(Rect.fromLTWH(x, y, w, h), p(color, alpha));
    void round(
      double x,
      double y,
      double w,
      double h,
      double r,
      int color, [
      double alpha = 1,
    ]) => c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      p(color, alpha),
    );
    void circle(double x, double y, double r, int color, [double alpha = 1]) =>
        c.drawCircle(Offset(x, y), r, p(color, alpha));
    void line(
      double x,
      double y,
      double xx,
      double yy,
      int color, [
      double w = 1,
    ]) => c.drawLine(
      Offset(x, y),
      Offset(xx, yy),
      p(color)
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
    void poly(int color, List<double> xy, [double alpha = 1]) {
      final path = Path()..moveTo(xy[0], xy[1]);
      for (int i = 2; i < xy.length; i += 2) {
        path.lineTo(xy[i], xy[i + 1]);
      }
      c.drawPath(path..close(), p(color, alpha));
    }

    void fill(Path path, int color, [double alpha = 1]) =>
        c.drawPath(path, p(color, alpha));
    c.drawRect(
      frame,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
              (night
                      ? [0x112251, 0x26488a, 0x705fa3, 0xfdad91]
                      : [0x2152cf, 0x479af0, 0x9bdcec, 0xffdda1])
                  .map(col)
                  .toList(),
          stops: const [0, .34, .54, .72],
        ).createShader(frame),
    );
    // Sunlight on the high ridges, or a crescent and a clear night sky.
    if (night) {
      for (int i = 1; i < 57; i++) {
        circle(
          (i * 131 % 593).toDouble(),
          (i * i * 37 % 225).toDouble(),
          i % 8 == 0 ? 1.6 : .85,
          0xffffff,
          .72,
        );
      }
      circle(415, 153, 90, 0xffdeaf, .055);
      circle(415, 153, 68, 0xffdeaf, .09);
      fill(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(
            Rect.fromCircle(center: const Offset(415, 153), radius: 49),
          ),
          Path()..addOval(
            Rect.fromCircle(center: const Offset(434, 137), radius: 45),
          ),
        ),
        0xffedbb,
      );
    } else {
      for (final radius in [121.0, 94.0, 73.0]) {
        circle(415, 166, radius, 0xffecbc, .135);
      }
      circle(415, 166, 57, 0xffdc87);
      circle(415, 166, 51, 0xffe6a2);
    }
    void cloud(double x, double y, double k) {
      c.save();
      c.translate(x, y);
      c.scale(k);
      fill(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(7, -10, 27, -9)
          ..cubicTo(40, -31, 64, -31, 76, -14)
          ..quadraticBezierTo(93, -17, 100, -6)
          ..lineTo(138, 0)
          ..close(),
        0xfffff6,
        night ? 0.10 : .48,
      );
      round(30, 6, 76, 3, 2, 0xfffaf5, night ? 0.1 : .42);
      c.restore();
    }

    cloud(-20, 137, 1.07);
    cloud(212, 185, .65);
    cloud(486, 130, 1.12);
    cloud(394, 211, .90);
    // A folded paper plane with a curved flight trail.
    final trail = Path()
      ..moveTo(28, 187)
      ..cubicTo(89, 198, 172, 128, 139, 121)
      ..cubicTo(110, 115, 123, 169, 184, 138)
      ..quadraticBezierTo(195, 132, 217, 110);
    for (final metric in trail.computeMetrics()) {
      for (double i = 0; i < metric.length; i += 10) {
        c.drawPath(
          metric.extractPath(i, i + 4),
          p(0xffffff, .83)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    poly(0xffffff, [196, 90, 274, 65, 246, 118, 231, 99]);
    poly(0xbdeaff, [218, 96, 274, 65, 231, 99, 220, 113]);
    poly(0x99c5fb, [220, 113, 231, 99, 237, 104]);
    // The mountain faces are made from contiguous, angular facets.
    final far = night ? 0x5b629c : 0x82b7e2;
    final ridge = night ? 0x334b8a : 0x5284cf;
    final shade = night ? 0x273e7d : 0x3b61b3;
    final snow = night ? 0xb7c5ed : 0xfff6df;
    final ice = night ? 0x849dd4 : 0xb2e2f5;
    poly(far, [
      0,
      220,
      35,
      188,
      70,
      211,
      152,
      184,
      190,
      237,
      262,
      196,
      319,
      236,
      354,
      207,
      381,
      235,
      423,
      213,
      459,
      239,
      545,
      189,
      600,
      206,
      600,
      417,
      0,
      417,
    ]);
    poly(ridge, [
      0,
      224,
      51,
      256,
      91,
      208,
      110,
      211,
      164,
      156,
      204,
      200,
      216,
      201,
      251,
      246,
      270,
      239,
      332,
      298,
      382,
      284,
      440,
      243,
      469,
      248,
      511,
      190,
      535,
      182,
      562,
      150,
      600,
      186,
      600,
      420,
      0,
      420,
    ]);
    poly(shade, [
      0,
      244,
      62,
      272,
      93,
      210,
      99,
      258,
      164,
      156,
      144,
      235,
      119,
      249,
      94,
      296,
      0,
      341,
    ]);
    poly(shade, [
      164,
      156,
      204,
      200,
      216,
      201,
      251,
      246,
      267,
      248,
      303,
      299,
      212,
      249,
      199,
      221,
      177,
      197,
    ]);
    poly(shade, [
      440,
      243,
      469,
      248,
      511,
      190,
      493,
      240,
      511,
      229,
      461,
      280,
      412,
      301,
    ]);
    poly(shade, [562, 150, 600, 186, 600, 280, 545, 233, 521, 267, 550, 190]);
    poly(snow, [
      56,
      249,
      91,
      208,
      110,
      211,
      164,
      156,
      204,
      200,
      216,
      201,
      242,
      235,
      200,
      216,
      192,
      223,
      166,
      194,
      171,
      217,
      147,
      204,
      118,
      238,
      120,
      219,
      96,
      231,
      91,
      218,
    ]);
    poly(ice, [
      164,
      156,
      204,
      200,
      216,
      201,
      242,
      235,
      200,
      216,
      192,
      223,
      166,
      194,
      171,
      217,
      155,
      201,
    ]);
    poly(snow, [
      484,
      228,
      511,
      190,
      535,
      182,
      562,
      150,
      600,
      186,
      600,
      211,
      572,
      180,
      559,
      190,
      556,
      175,
      529,
      213,
      531,
      197,
      510,
      212,
      511,
      201,
    ]);
    poly(ice, [562, 150, 600, 186, 600, 211, 572, 180, 559, 190]);
    poly(ice, [258, 247, 270, 239, 305, 273, 281, 259, 269, 261]);
    fill(
      Path()
        ..moveTo(0, 283)
        ..quadraticBezierTo(65, 247, 145, 283)
        ..quadraticBezierTo(318, 354, 443, 284)
        ..quadraticBezierTo(550, 232, 600, 262)
        ..lineTo(600, 470)
        ..lineTo(0, 470),
      night ? 0x304579 : 0x3871b4,
    );
    fill(
      Path()
        ..moveTo(0, 301)
        ..quadraticBezierTo(95, 322, 190, 347)
        ..quadraticBezierTo(444, 359, 600, 275)
        ..lineTo(600, 414)
        ..lineTo(0, 414),
      night ? 0x293365 : 0x298d9e,
    );
    for (int i = 0; i < 41; i++) {
      final x = (i * 43 % 603).toDouble();
      final y = 341 - (x - 300).abs() * .118 + (i % 5) * 6;
      box(x, y, 14 + i % 14, 28, night ? 0x999add : 0xffd799, .66);
      box(x + 3, y + 3, 3, 4, night ? 0xffd18e : 0x316199);
      box(x + 11, y + 3, 3, 4, night ? 0xffd18e : 0x316199);
    }
    for (final o in [
      const Offset(312, 174),
      const Offset(333, 189),
      const Offset(362, 164),
    ]) {
      c.drawPath(
        Path()
          ..moveTo(o.dx - 9, o.dy - 3)
          ..quadraticBezierTo(o.dx - 2, o.dy - 4, o.dx, o.dy + 2)
          ..quadraticBezierTo(o.dx + 4, o.dy - 5, o.dx + 10, o.dy - 5),
        p(night ? 0xffdaa9 : 0x1c4385)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    final teal = night ? 0x143765 : 0x086080;
    final leaf = night ? 0x22638b : 0x14a798;
    void tree(double x, double ground, double height, int a, int b) {
      c.save();
      c.translate(x, ground);
      c.scale(height / 100);
      box(-1.7, -29, 3.4, 29, 0x183675);
      fill(
        Path()
          ..moveTo(0, -100)
          ..cubicTo(-9, -91, -26, -23, 0, -13)
          ..cubicTo(24, -17, 13, -84, 0, -100),
        a,
      );
      fill(
        Path()
          ..moveTo(0, -100)
          ..cubicTo(-9, -91, -26, -23, 0, -13)
          ..lineTo(2, -73)
          ..close(),
        b,
      );
      c.restore();
    }

    for (int i = 0; i < 22; i++) {
      tree(
        (i * 31 % 601).toDouble(),
        377,
        40 + (i * 17 % 75).toDouble(),
        teal,
        leaf,
      );
    }
    fill(
      Path()
        ..moveTo(0, 353)
        ..quadraticBezierTo(173, 305, 359, 373)
        ..quadraticBezierTo(478, 394, 600, 330)
        ..lineTo(600, 500)
        ..lineTo(0, 500),
      teal,
    );
    // A courtyard, tiled cupola and rows of pointed arch windows.
    c.save();
    c.translate(312, 398);
    final wall = night ? 0xc89aaa : 0xffdfa5;
    final side = night ? 0x846e98 : 0xe59a6f;
    final window = night ? 0xffce7b : 0x1a508c;
    void arch(double x, double y, double w, double h, int color) {
      fill(
        Path()
          ..moveTo(x - w / 2, y)
          ..lineTo(x - w / 2, y - h * .57)
          ..quadraticBezierTo(x - w * .48, y - h * .81, x, y - h)
          ..quadraticBezierTo(x + w * .48, y - h * .81, x + w / 2, y - h * .57)
          ..lineTo(x + w / 2, y)
          ..close(),
        color,
      );
    }

    box(-149, -73, 298, 73, wall);
    box(-149, -73, 298, 9, side);
    box(-155, -79, 310, 7, 0x1a5792);
    box(-151, -81, 302, 4, 0xffbd6b);
    for (final sign in [-1, 1]) {
      for (int j = 0; j < 4; j++) {
        final x = (57 + j * 24) * sign.toDouble();
        arch(x, -12, 18, 44, side);
        arch(x, -12, 13, 38, window);
        line(x, -12, x, -40, wall, 1.5);
        line(x - 7, -34, x + 7, -34, wall, 1.6);
      }
    }
    box(-153, -9, 306, 11, side);
    box(-37, -131, 74, 32, 0x1c779e);
    fill(
      Path()
        ..moveTo(-40, -130)
        ..cubicTo(-47, -157, -10, -159, 0, -180)
        ..cubicTo(10, -159, 47, -157, 40, -130)
        ..close(),
      0x10729a,
    );
    fill(
      Path()
        ..moveTo(-40, -130)
        ..cubicTo(-47, -157, -10, -159, 0, -180)
        ..quadraticBezierTo(20, -146, 10, -130),
      0x21b9b3,
    );
    fill(
      Path()
        ..moveTo(-24, -130)
        ..quadraticBezierTo(-28, -152, 0, -180)
        ..quadraticBezierTo(-12, -154, -12, -130),
      0x64ddc8,
    );
    line(0, -180, 0, -192, 0xffc45f, 2.4);
    circle(0, -184, 3, 0xffcc6e);
    box(-43, -132, 86, 5, 0xffc25d);
    for (int i = -3; i <= 3; i++) {
      arch(i * 10.0, -112, 5, 10, 0x91d8d7);
    }
    box(-48, -110, 96, 113, side);
    box(-48, -109, 85, 112, wall);
    box(-52, -114, 104, 8, 0x154790);
    box(-50, -116, 100, 4, 0xffc166);
    box(-38, -97, 66, 99, 0x1f8eac);
    box(-34, -93, 58, 95, 0x244b8a);
    arch(-5, 0, 55, 91, 0x1eb6b4);
    arch(-5, 0, 43, 78, wall);
    arch(-5, 0, 34, 72, 0x183a75);
    arch(-5, 0, 23, 50, window);
    line(-5, 0, -5, -38, wall, 1.8);
    for (int i = 0; i < 4; i++) {
      box(-43 - i * 5, 2 + i * 4, 78 + i * 10, 4, i.isEven ? wall : side);
    }
    c.restore();
    tree(141, 408, 147, 0x123e74, leaf);
    tree(105, 427, 122, teal, 0x177d91);
    tree(487, 407, 125, 0x113c71, leaf);
    tree(526, 391, 163, teal, 0x177d91);
    fill(
      Path()
        ..moveTo(0, 395)
        ..quadraticBezierTo(137, 430, 302, 413)
        ..quadraticBezierTo(474, 403, 600, 376)
        ..lineTo(600, 500)
        ..lineTo(0, 500),
      night ? 0x1b4b6d : 0x12888b,
    );
    fill(
      Path()
        ..moveTo(269, 413)
        ..cubicTo(185, 436, 411, 438, 286, 500)
        ..lineTo(442, 500)
        ..cubicTo(488, 432, 206, 437, 350, 413),
      night ? 0xac8c9f : 0xf4bd78,
    );
    for (final sign in [-1, 1]) {
      c.save();
      if (sign == 1) {
        c.translate(600, 0);
        c.scale(-1, 1);
      }
      for (int i = 0; i < 8; i++) {
        circle(
          i * 32,
          441 + (i * 19 % 40).toDouble(),
          47 - (i * 2.0),
          i.isEven ? teal : 0x194782,
        );
      }
      fill(
        Path()
          ..moveTo(0, 352)
          ..quadraticBezierTo(44, 444, 214, 457)
          ..lineTo(302, 500)
          ..lineTo(0, 500),
        night ? 0x0d214a : 0x113974,
      );
      for (int i = 1; i < 6; i++) {
        tree(
          i * 39.0,
          492,
          224 - (i * 31.0),
          0x0b295a,
          night ? 0x153568 : 0x105581,
        );
      }
      for (int i = 1; i <= 15; i++) {
        circle(
          95 + i * 10.0,
          471 + (i * 11 % 27).toDouble(),
          2 + i % 3.0,
          i.isEven ? 0xffca5a : 0xff9c65,
        );
      }
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ValleyPainter old) =>
      old.night != night || old.mirror != mirror;
}
