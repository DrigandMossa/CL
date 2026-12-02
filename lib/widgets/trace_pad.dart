import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../data/strokes.dart';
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
  const TracePad({super.key, required this.glyph, this.showGuide = true, this.showArrows = true, this.onInk});

  final String glyph;
  final bool showGuide;

  /// Show numbered arrows for the suggested stroke order and direction.
  final bool showArrows;

  /// Called whenever ink is added or cleared.
  final VoidCallback? onInk;

  @override
  State<TracePad> createState() => TracePadState();
}

class TracePadState extends State<TracePad> with SingleTickerProviderStateMixin {
  final List<List<Offset>> _strokes = [];
  Size _size = Size.zero;
  Rect? _ink;
  late final AnimationController _demo = AnimationController(vsync: this)..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    _loadInk();
  }

  @override
  void didUpdateWidget(TracePad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.glyph != widget.glyph) {
      _ink = null;
      _demo.reset();
      _loadInk();
    }
  }

  @override
  void dispose() {
    _demo.dispose();
    super.dispose();
  }

  Future<void> _loadInk() async {
    final glyph = widget.glyph;
    final r = await glyphInkBounds(glyph);
    if (mounted && widget.glyph == glyph) setState(() => _ink = r);
  }

  bool get hasStrokeGuide => strokeGuides.containsKey(widget.glyph);

  /// Animates the suggested strokes being written, one after another.
  void playDemo() {
    final n = strokeGuides[widget.glyph]?.length ?? 0;
    if (n == 0) return;
    _demo.duration = Duration(milliseconds: 900 * n + 300);
    _demo.forward(from: 0);
  }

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
                  guide: widget.showGuide && (widget.showArrows || _demo.isAnimating)
                      ? strokeGuides[widget.glyph]
                      : null,
                  ink: _ink,
                  demo: _demo.isAnimating ? _demo.value : null,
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
    required this.guide,
    required this.ink,
    required this.demo,
    required this.guideColor,
    required this.gridColor,
    required this.inkColor,
  });

  final String glyph;
  final List<List<Offset>> strokes;
  final bool showGuide;
  final List<List<double>>? guide;
  final Rect? ink;
  final double? demo;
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
    if (guide != null && ink != null) paintStrokeGuide(canvas, size, guide!, ink!, progress: demo);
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

final Map<String, Rect> _inkCache = {};

/// The ink bounding box of [glyph] as drawn by [paintGlyph], as fractions of
/// the pad size. Independent of pad size, so it is computed once per glyph.
Future<Rect> glyphInkBounds(String glyph) async {
  final cached = _inkCache[glyph];
  if (cached != null) return cached;
  const n = 192;
  final rec = ui.PictureRecorder();
  paintGlyph(Canvas(rec), const Size(n + 0.0, n + 0.0), glyph, Colors.black);
  final img = await rec.endRecording().toImage(n, n);
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  img.dispose();
  final b = data!.buffer.asUint8List();
  var x0 = n, y0 = n, x1 = -1, y1 = -1;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (b[(y * n + x) * 4 + 3] > 100) {
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  final r = x1 < 0
      ? const Rect.fromLTRB(0.2, 0.2, 0.8, 0.8)
      : Rect.fromLTRB(x0 / n, y0 / n, (x1 + 1) / n, (y1 + 1) / n);
  return _inkCache[glyph] = r;
}

const guideColors = [
  Color(0xFF1F8A88),
  Color(0xFFD9822B),
  Color(0xFF7E57C2),
  Color(0xFF3D8B4F),
  Color(0xFFC0392B),
  Color(0xFF2C6FBB),
];

/// Draws numbered arrows showing stroke order and direction.
///
/// With [progress] (0..1) only the strokes written so far are drawn, with a
/// moving pen dot, to animate how the letter is written.
void paintStrokeGuide(Canvas canvas, Size size, List<List<double>> strokes, Rect ink, {double? progress}) {
  final w = size.width;
  final box = Rect.fromLTRB(ink.left * w, ink.top * w, ink.right * w, ink.bottom * w);
  final lineW = w * 0.012;
  final count = strokes.length;
  for (var i = 0; i < count; i++) {
    final raw = strokes[i];
    final pts = [
      for (var k = 0; k + 1 < raw.length; k += 2)
        Offset(box.left + raw[k] * box.width, box.top + raw[k + 1] * box.height),
    ];
    if (pts.length < 2) continue;
    var frac = 1.0;
    if (progress != null) {
      final t = progress * count - i;
      if (t <= 0) break;
      frac = t.clamp(0.0, 1.0);
    }
    final color = guideColors[i % guideColors.length];
    final lens = <double>[0];
    for (var k = 1; k < pts.length; k++) {
      lens.add(lens.last + (pts[k] - pts[k - 1]).distance);
    }
    final total = lens.last;
    final upto = total * frac;
    Offset at(double d) {
      var k = 1;
      while (k < lens.length - 1 && lens[k] < d) {
        k++;
      }
      final seg = lens[k] - lens[k - 1];
      final t = seg == 0 ? 0.0 : ((d - lens[k - 1]) / seg).clamp(0.0, 1.0);
      return Offset.lerp(pts[k - 1], pts[k], t)!;
    }

    double angleAt(double d) {
      final a = at(math.max(0, d - w * 0.01));
      final b = at(math.min(total, d + w * 0.01));
      return math.atan2(b.dy - a.dy, b.dx - a.dx);
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var k = 1; k < pts.length; k++) {
      if (lens[k] > upto) {
        final p = at(upto);
        path.lineTo(p.dx, p.dy);
        break;
      }
      path.lineTo(pts[k].dx, pts[k].dy);
    }
    final paint = Paint()
      ..color = color.withValues(alpha: progress == null ? 0.75 : 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = progress == null ? lineW : lineW * 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);

    // Small chevrons along the stroke show its direction.
    final fill = Paint()..color = color;
    final step = w * 0.11;
    for (var d = step * 0.8; d < upto - step * 0.5; d += step) {
      _arrowHead(canvas, at(d), angleAt(d), w * 0.022, fill);
    }
    // Big arrow head at the end (or the pen dot while animating).
    if (frac >= 1) {
      _arrowHead(canvas, at(total), angleAt(total - w * 0.01), w * 0.04, fill);
    } else {
      canvas.drawCircle(at(upto), w * 0.03, fill);
    }
    // Numbered badge just before the start, opposite the direction of travel,
    // so strokes that start at the same point don't hide each other.
    final start = pts.first;
    final a0 = angleAt(0);
    var badge = start - Offset(math.cos(a0), math.sin(a0)) * (w * 0.055);
    badge = Offset(badge.dx.clamp(w * 0.04, w * 0.96), badge.dy.clamp(w * 0.04, w * 0.96));
    canvas.drawCircle(start, w * 0.014, fill);
    canvas.drawCircle(badge, w * 0.036, Paint()..color = Colors.white);
    canvas.drawCircle(badge, w * 0.03, fill);
    final tp = TextPainter(
      text: TextSpan(
        text: '${i + 1}',
        style: TextStyle(color: Colors.white, fontSize: w * 0.038, fontWeight: FontWeight.w800, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, badge - Offset(tp.width / 2, tp.height / 2));
    tp.dispose();
  }
}

void _arrowHead(Canvas canvas, Offset tip, double angle, double size, Paint paint) {
  final back = Offset(math.cos(angle), math.sin(angle)) * size;
  final side = Offset(-math.sin(angle), math.cos(angle)) * size * 0.6;
  final path = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(tip.dx - back.dx + side.dx, tip.dy - back.dy + side.dy)
    ..lineTo(tip.dx - back.dx * 0.6, tip.dy - back.dy * 0.6)
    ..lineTo(tip.dx - back.dx - side.dx, tip.dy - back.dy - side.dy)
    ..close();
  canvas.drawPath(path, paint);
}
