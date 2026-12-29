import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/unicode_fonts.dart';
import '../../core/unicode/code_point.dart';

/// Combining marks that commonly render blank, misaligned, or clipped on top
/// of a dotted circle (`U+25CC`) in Flutter's HarfBuzz/Skia shaper on Android
/// (notably `U+ABED` Meetei Mayek Apun Iyek, a zero-width negative-bearing
/// connected underline). Drawn directly via [CustomPaint] so they stay crisp
/// and fast with zero PlatformView scroll overhead.
const Set<int> customPreviewMarkCodePoints = <int>{
  0xABED, // Meetei Mayek Apun Iyek (connected underline)
  0x193B, // Limbu Sign Sa-I (underline)
  0x0332, // Combining Low Line
  0x0333, // Combining Double Low Line
  0x0353, // Combining X Below
  0x20EE, // Combining Left Arrow Below
  0x20EF, // Combining Right Arrow Below
  0x20EC, // Combining Right Harpoon Below
  0x20EA, // Combining Leftwards Arrow Overlay
  0x20E9, // Combining Wide Bridge Above
  0x20D7, // Combining Right Arrow Above
};

/// Returns true when [codePoint] has a guaranteed vector preview painter.
bool hasCustomMarkPreview(int codePoint) =>
    customPreviewMarkCodePoints.contains(codePoint);

/// Renders a single Unicode combining mark on a dotted circle (`◌`) cleanly.
///
/// For marks in [customPreviewMarkCodePoints] it paints a crisp dotted circle
/// plus the mark's real shape so it can never collapse into a blank tile. For
/// all other marks it falls back to [Text] with
/// [fallbackForMarkOnDottedCircle].
///
/// Display only — callers must still insert/copy the exact original [value].
class CombiningMarkGlyph extends StatelessWidget {
  const CombiningMarkGlyph({
    required this.value,
    required this.color,
    this.size = 26,
    this.useDeviceFont = false,
    super.key,
  });

  final String value;
  final Color color;
  final double size;
  final bool useDeviceFont;

  @override
  Widget build(BuildContext context) {
    final runes = value.runes;
    final cp = runes.length == 1 ? runes.first : -1;
    if (hasCustomMarkPreview(cp)) {
      return Semantics(
        label: formatCodePoint(cp),
        child: SizedBox(
          key: Key('mark-preview-${cp.toRadixString(16).toUpperCase()}'),
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CombiningMarkPainter(codePoint: cp, color: color),
          ),
        ),
      );
    }
    return Text(
      '\u25CC$value',
      style: unicodeTextStyle(
        fontSize: size,
        height: 1.25,
        color: color,
        useDeviceFont: useDeviceFont,
        fallback: fallbackForMarkOnDottedCircle(value),
      ),
    );
  }
}

class _CombiningMarkPainter extends CustomPainter {
  const _CombiningMarkPainter({
    required this.codePoint,
    required this.color,
  });

  final int codePoint;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = math.min(w, h);
    final cx = w / 2;
    final isAbove = codePoint == 0x20E9 || codePoint == 0x20D7;
    final isOverlay = codePoint == 0x20EA;
    final cy = isAbove
        ? h * 0.60
        : isOverlay
            ? h * 0.50
            : h * 0.42;
    final r = unit * 0.25;

    // 1. Subtle dotted circle representing the base character.
    final dotPaint = Paint()
      ..color = color.withValues(alpha: 0.68)
      ..style = PaintingStyle.fill;
    const dotCount = 12;
    final dotRadius = math.max(0.85, unit * 0.036);
    for (var i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i) / dotCount;
      canvas.drawCircle(
        Offset(cx + r * math.cos(angle), cy + r * math.sin(angle)),
        dotRadius,
        dotPaint,
      );
    }

    // 2. Crisp combining mark stroke in full foreground color.
    final stroke = math.max(1.6, unit * 0.075);
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final belowY = cy + r + h * 0.16;
    final aboveY = cy - r - h * 0.16;

    switch (codePoint) {
      case 0xABED:
        // Wide bold connected underline matching Meetei Mayek Apun Iyek.
        final boldPaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.0, unit * 0.095)
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx - r * 1.65, belowY),
          Offset(cx + r * 1.65, belowY),
          boldPaint,
        );
      case 0x193B:
        // Limbu Sa-I slightly narrower underline.
        canvas.drawLine(
          Offset(cx - r * 1.25, belowY),
          Offset(cx + r * 1.25, belowY),
          linePaint,
        );
      case 0x0332:
        canvas.drawLine(
          Offset(cx - r * 1.05, belowY),
          Offset(cx + r * 1.05, belowY),
          linePaint,
        );
      case 0x0333:
        final gap = math.max(2.6, unit * 0.105);
        canvas.drawLine(
          Offset(cx - r * 1.05, belowY - gap / 2),
          Offset(cx + r * 1.05, belowY - gap / 2),
          linePaint,
        );
        canvas.drawLine(
          Offset(cx - r * 1.05, belowY + gap / 2),
          Offset(cx + r * 1.05, belowY + gap / 2),
          linePaint,
        );
      case 0x0353:
        final arm = r * 0.50;
        canvas.drawLine(
          Offset(cx - arm, belowY - arm),
          Offset(cx + arm, belowY + arm),
          linePaint,
        );
        canvas.drawLine(
          Offset(cx + arm, belowY - arm),
          Offset(cx - arm, belowY + arm),
          linePaint,
        );
      case 0x20EE:
        _drawArrow(
          canvas,
          linePaint,
          start: Offset(cx + r * 1.25, belowY),
          end: Offset(cx - r * 1.25, belowY),
          head: r * 0.52,
        );
      case 0x20EF:
        _drawArrow(
          canvas,
          linePaint,
          start: Offset(cx - r * 1.25, belowY),
          end: Offset(cx + r * 1.25, belowY),
          head: r * 0.52,
        );
      case 0x20EC:
        final start = Offset(cx - r * 1.25, belowY);
        final end = Offset(cx + r * 1.25, belowY);
        canvas.drawLine(start, end, linePaint);
        canvas.drawLine(
          end,
          Offset(end.dx - r * 0.55, end.dy - r * 0.45),
          linePaint,
        );
      case 0x20EA:
        _drawArrow(
          canvas,
          linePaint,
          start: Offset(cx + r * 1.55, cy),
          end: Offset(cx - r * 1.55, cy),
          head: r * 0.55,
        );
      case 0x20E9:
        final path = Path()
          ..moveTo(cx - r * 1.1, aboveY + r * 0.42)
          ..lineTo(cx - r * 1.1, aboveY - r * 0.25)
          ..lineTo(cx + r * 1.1, aboveY - r * 0.25)
          ..lineTo(cx + r * 1.1, aboveY + r * 0.42);
        canvas.drawPath(path, linePaint);
      case 0x20D7:
        _drawArrow(
          canvas,
          linePaint,
          start: Offset(cx - r * 1.2, aboveY),
          end: Offset(cx + r * 1.2, aboveY),
          head: r * 0.52,
        );
    }
  }

  void _drawArrow(
    Canvas canvas,
    Paint paint, {
    required Offset start,
    required Offset end,
    required double head,
  }) {
    canvas.drawLine(start, end, paint);
    final dir = end.dx < start.dx ? 1.0 : -1.0;
    canvas.drawLine(end, Offset(end.dx + dir * head, end.dy - head * 0.65), paint);
    canvas.drawLine(end, Offset(end.dx + dir * head, end.dy + head * 0.65), paint);
  }

  @override
  bool shouldRepaint(covariant _CombiningMarkPainter oldDelegate) =>
      oldDelegate.codePoint != codePoint || oldDelegate.color != color;
}
