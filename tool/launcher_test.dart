import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:agah/app/landscape.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Render launcher assets with the in-app glyph', (tester) async {
    await tester.runAsync(() async {
      for (final n in [32, 48, 72, 96, 144, 192, 256, 512]) {
        for (final maskable in [false, if (n == 192 || n == 512) true]) {
          final r = ui.PictureRecorder();
          final c = Canvas(r);
          AgahMark(maskable: maskable).paint(c, Size.square(n.toDouble()));
          final rendered = await r.endRecording().toImage(n, n);
          final bytes = (await rendered.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          final directory = {
            48: 'mdpi',
            72: 'hdpi',
            96: 'xhdpi',
            144: 'xxhdpi',
            192: 'xxxhdpi',
          }[n];
          if (directory != null && !maskable) {
            File('android/app/src/main/res/mipmap-$directory/ic_launcher.png')
                .writeAsBytesSync(bytes);
          }
          if (n == 32) File('web/favicon.png').writeAsBytesSync(bytes);
          if (n == 192 || n == 512) {
            final kind = maskable ? 'Icon-maskable' : 'Icon';
            File('web/icons/$kind-$n.png').writeAsBytesSync(bytes);
          }
          if (n == 256) {
            final h = ByteData(22)
              ..setUint16(2, 1, Endian.little)
              ..setUint16(4, 1, Endian.little)
              ..setUint16(10, 1, Endian.little)
              ..setUint16(12, 32, Endian.little)
              ..setUint32(14, bytes.length, Endian.little)
              ..setUint32(18, 22, Endian.little);
            File('windows/runner/resources/app_icon.ico')
                .writeAsBytesSync([...h.buffer.asUint8List(), ...bytes]);
          }

          rendered.dispose();
        }
      }
    });
  });
}
