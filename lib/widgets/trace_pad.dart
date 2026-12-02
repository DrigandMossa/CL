import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class TraceResult {
  const TraceResult(this.coverage, this.accuracy);

  /// Share of the letter that the learner's strokes covered.
  final double coverage;

  /// Share of the learner's ink that landed on (or near) the letter.
  final double accuracy;

  bool get passed => coverage >= 0.6 && accuracy >= 0.7;
  int get stars => !passed ? 0 : (coverage > 0.8 && accuracy > 0.85 ? 3 : (coverage > 0.7 ? 2 : 1));
}

/// A square pad that shows a faint letter to trace over and records strokes.
class TracePad extends StatefulWidget {
  const TracePad({super.key, required this.glyph, this.showGuide = true, this.onInk});

  final String glyph;
  final bool showGuide;

  /// Called whenever ink is added or cleared.
  final VoidCallback? onInk;

  @override
  State<TracePad> createState() => TracePadState();
}

class TracePadState extends State<TracePad> {
  final List<List<Offset>> _strokes = [];
  Size _size = Size.zero;

  bool get hasInk => _strokes.any((s) => s.isNotEmpty);

  void clear() {
    setState(_strokes.clear);
    widget.onInk?.call();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    setState(_strokes.removeLast);
    widget.onInk?.call();
  }

  static const _n = 96;

  Future<Uint8List> _mask(void Function(Canvas c, Size s) draw) async {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.scale(_n / _size.width);
    draw(canvas, _size);
    final img = await rec.endRecording().toImage(_n, _n);
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    final out = Uint8List(_n * _n);
    final bytes = data!.buffer.asUint8List();
    for (var i = 0; i < out.length; i++) {
      out[i] = bytes[i * 4 + 3] > 60 ? 1 : 0;
    }
    return out;
  }

  /// Compares the learner's ink against the letter's shape.
  Future<TraceResult> score() async {
    if (!hasInk || _size.isEmpty) return const TraceResult(0, 0);
    final w = _size.width;
    final glyph = await _mask((c, s) => paintGlyph(c, s, widget.glyph, Colors.black));
    final glyphWide = await _mask((c, s) {
      paintGlyph(c, s, widget.glyph, Colors.black);
      paintGlyph(c, s, widget.glyph, Colors.black, strokeWidth: w * 0.09);
    });
    final ink = await _mask((c, s) => paintStrokes(c, _strokes, Colors.black, w * inkWidthFactor));
    final inkWide = await _mask((c, s) => paintStrokes(c, _strokes, Colors.black, w * 0.16));

    var glyphPx = 0, covered = 0, inkPx = 0, onTarget = 0;
    for (var i = 0; i < glyph.length; i++) {
      if (glyph[i] == 1) {
        glyphPx++;
        if (inkWide[i] == 1) covered++;
      }
      if (ink[i] == 1) {
        inkPx++;
        if (glyphWide[i] == 1) onTarget++;
      }
    }
    return TraceResult(glyphPx == 0 ? 0 : covered / glyphPx, inkPx == 0 ? 0 : onTarget / inkPx);
  }

  static const inkWidthFactor = 0.055;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          _size = Size(box.maxWidth, box.maxWidth);
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.light ? Colors.white : const Color(0xFF2A2420),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
              onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
              onPanEnd: (_) => widget.onInk?.call(),
              child: CustomPaint(
                size: _size,
                painter: _PadPainter(
                  glyph: widget.glyph,
                  strokes: _strokes,
                  showGuide: widget.showGuide,
                  guideColor: scheme.onSurface.withValues(alpha: 0.13),
                  gridColor: scheme.outlineVariant.withValues(alpha: 0.5),
                  inkColor: scheme.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

void paintGlyph(Canvas canvas, Size size, String glyph, Color color, {double? strokeWidth}) {
  final style = cherokeeStyle(size.width * 0.68).copyWith(
    height: 1,
    color: strokeWidth == null ? color : null,
    foreground: strokeWidth == null
        ? null
        : (Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = color),
  );
  final tp = TextPainter(
    text: TextSpan(text: glyph, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));
  tp.dispose();
}

void paintStrokes(Canvas canvas, List<List<Offset>> strokes, Color color, double width) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  for (final s in strokes) {
    if (s.isEmpty) continue;
    if (s.length == 1) {
      canvas.drawCircle(s.first, width / 2, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
      continue;
    }
    final path = Path()..moveTo(s.first.dx, s.first.dy);
    for (final p in s.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter({
    required this.glyph,
    required this.strokes,
    required this.showGuide,
    required this.guideColor,
    required this.gridColor,
    required this.inkColor,
  });

  final String glyph;
  final List<List<Offset>> strokes;
  final bool showGuide;
  final Color guideColor, gridColor, inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final f in [0.5]) {
      _dashed(canvas, Offset(size.width * f, 0), Offset(size.width * f, size.height), grid);
      _dashed(canvas, Offset(0, size.height * f), Offset(size.width, size.height * f), grid);
    }
    if (showGuide) paintGlyph(canvas, size, glyph, guideColor);
    paintStrokes(canvas, strokes, inkColor, size.width * TracePadState.inkWidthFactor);
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p) {
    final len = (b - a).distance;
    final dir = (b - a) / len;
    for (double d = 0; d < len; d += 12) {
      c.drawLine(a + dir * d, a + dir * (d + 6 > len ? len : d + 6), p);
    }
  }

  @override
  bool shouldRepaint(covariant _PadPainter old) => true;
}
