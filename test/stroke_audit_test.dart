// Checks that the writing arrows lie on the letters, using the real font.
// To also save overlay images and metrics for review:
//   flutter test test/stroke_audit_test.dart --dart-define=OUT=/some/dir [--dart-define=GRID=true]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsalagi_learn/data/strokes.dart';
import 'package:tsalagi_learn/widgets/trace_pad.dart';

const out = String.fromEnvironment('OUT');
const grid = bool.fromEnvironment('GRID');

void main() {
  testWidgets('every writing arrow follows its letter', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('NotoSansCherokee')
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/NotoSansCherokee.ttf').readAsBytesSync())));
      await font.load();
      const n = grid ? 600 : 300;
      final lines = <String>['glyph,on_ink,coverage,strokes'];
      for (final e in strokeGuides.entries) {
        final g = e.key;
        final ink = await glyphInkBounds(g);
        // ink mask
        var rec = ui.PictureRecorder();
        paintGlyph(Canvas(rec), const Size(n + 0.0, n + 0.0), g, Colors.black);
        var img = await rec.endRecording().toImage(n, n);
        final mask = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
        bool inkAt(int x, int y) => x >= 0 && y >= 0 && x < n && y < n && mask[(y * n + x) * 4 + 3] > 100;
        // stroke samples
        final box = Rect.fromLTRB(ink.left * n, ink.top * n, ink.right * n, ink.bottom * n);
        final pts = <Offset>[];
        for (final s in e.value) {
          for (var k = 0; k + 3 < s.length; k += 2) {
            final a = Offset(box.left + s[k] * box.width, box.top + s[k + 1] * box.height);
            final b = Offset(box.left + s[k + 2] * box.width, box.top + s[k + 3] * box.height);
            final steps = math.max(1, (b - a).distance.ceil());
            for (var i = 0; i <= steps; i++) {
              pts.add(Offset.lerp(a, b, i / steps)!);
            }
          }
        }
        // on-ink: stroke point within 4px of ink
        var on = 0;
        for (final p in pts) {
          var hit = false;
          for (var dy = -4; dy <= 4 && !hit; dy++) {
            for (var dx = -4; dx <= 4 && !hit; dx++) {
              if (inkAt(p.dx.round() + dx, p.dy.round() + dy)) hit = true;
            }
          }
          if (hit) on++;
        }
        // coverage: ink pixels within r of a stroke point
        const r = 12;
        final near = Uint8List(n * n);
        for (final p in pts) {
          for (var dy = -r; dy <= r; dy++) {
            for (var dx = -r; dx <= r; dx++) {
              if (dx * dx + dy * dy > r * r) continue;
              final x = p.dx.round() + dx, y = p.dy.round() + dy;
              if (x >= 0 && y >= 0 && x < n && y < n) near[y * n + x] = 1;
            }
          }
        }
        var inkCount = 0, covered = 0;
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            if (inkAt(x, y)) {
              inkCount++;
              if (near[y * n + x] == 1) covered++;
            }
          }
        }
        expect(on / pts.length, greaterThan(0.8), reason: '$g: arrows leave the letter');
        lines.add(
          '$g,${(on / pts.length).toStringAsFixed(3)},${(covered / inkCount).toStringAsFixed(3)},${e.value.length}',
        );
        if (out.isEmpty) continue;
        // overlay image as the learner sees it
        rec = ui.PictureRecorder();
        final c = Canvas(rec);
        c.drawRect(const Rect.fromLTWH(0, 0, n + 0.0, n + 0.0), Paint()..color = Colors.white);
        paintGlyph(c, const Size(n + 0.0, n + 0.0), g, const Color(0xFFCCCCCC));
        if (grid) {
          final gp = Paint()..color = const Color(0x553F51B5);
          for (var t = 0; t <= 10; t++) {
            final x = box.left + box.width * t / 10, y = box.top + box.height * t / 10;
            gp.strokeWidth = t % 5 == 0 ? 1.2 : 0.4;
            c.drawLine(Offset(x, box.top), Offset(x, box.bottom), gp);
            c.drawLine(Offset(box.left, y), Offset(box.right, y), gp);
          }
        }
        paintStrokeGuide(c, const Size(n + 0.0, n + 0.0), e.value, ink);
        img = await rec.endRecording().toImage(n, n);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/${g.runes.first.toRadixString(16)}.png').writeAsBytesSync(png!.buffer.asUint8List());
      }
      if (out.isNotEmpty) File('$out/metrics.csv').writeAsStringSync(lines.join('\n'));
    });
  });
}
