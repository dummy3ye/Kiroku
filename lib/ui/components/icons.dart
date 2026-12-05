import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/mood.dart';

class MoodIcon extends StatelessWidget {
  const MoodIcon({
    super.key,
    required this.mood,
    required this.color,
    this.size = 36,
    this.selected = false,
    this.onColor = Colors.white,
  });

  final Mood mood;
  final Color color;
  final double size;
  final bool selected;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, fill, child) {
        return CustomPaint(
          size: Size.square(size),
          painter: _MoodFacePainter(
            mood: mood,
            color: color,
            onColor: onColor,
            fill: fill,
          ),
        );
      },
    );
  }
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter({
    required this.mood,
    required this.color,
    required this.onColor,
    required this.fill,
  });

  final Mood mood;
  final Color color;
  final Color onColor;
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = radius * 0.105;
    final ringRadius = radius - stroke / 2;

    if (fill > 0) {
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()..color = color.withValues(alpha: 0.16 + (0.84 * fill)),
      );
    }
    if (fill < 1) {
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = color.withValues(alpha: 1 - fill)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }

    final feature = Color.lerp(color, onColor, fill) ?? color;
    final eyeY = center.dy - radius * 0.16;
    final eyeDx = radius * 0.28;
    final eyeRadius = radius * 0.08;
    final eyePaint = Paint()..color = feature;

    final mouthY = center.dy + radius * 0.24;
    final mouthWidth = radius * 0.46;
    final line = Paint()
      ..color = feature
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final detailLine = Paint()
      ..color = feature
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void drawDotEyes({double yOffset = 0, double scale = 1}) {
      canvas.drawCircle(
        Offset(center.dx - eyeDx, eyeY + yOffset),
        eyeRadius * scale,
        eyePaint,
      );
      canvas.drawCircle(
        Offset(center.dx + eyeDx, eyeY + yOffset),
        eyeRadius * scale,
        eyePaint,
      );
    }

    switch (mood) {
      case Mood.happy:
        // Laughing squinting eyes + open D-shaped laughing mouth.
        final eyeW = radius * 0.22;
        final eyeH = radius * 0.16;
        for (final sign in const <double>[-1, 1]) {
          _arc(
            canvas,
            detailLine,
            195,
            150,
            Rect.fromCenter(
              center: Offset(center.dx + sign * eyeDx, eyeY + radius * 0.02),
              width: eyeW,
              height: eyeH,
            ),
          );
        }
        final laughRect = Rect.fromLTWH(
          center.dx - mouthWidth * 0.50,
          mouthY - radius * 0.14,
          mouthWidth,
          radius * 0.38,
        );
        final laughPath = Path()
          ..moveTo(laughRect.left, laughRect.center.dy)
          ..lineTo(laughRect.right, laughRect.center.dy)
          ..arcTo(laughRect, 0, math.pi, false)
          ..close();
        canvas.drawPath(laughPath, Paint()..color = feature);
        break;
      case Mood.calm:
        // Peaceful arched closed eyes + gentle smile.
        final eyeW = radius * 0.20;
        final eyeH = radius * 0.14;
        for (final sign in const <double>[-1, 1]) {
          _arc(
            canvas,
            detailLine,
            200,
            140,
            Rect.fromCenter(
              center: Offset(center.dx + sign * eyeDx, eyeY + radius * 0.03),
              width: eyeW,
              height: eyeH,
            ),
          );
        }
        _arc(
          canvas,
          line,
          22,
          136,
          Rect.fromLTWH(
            center.dx - mouthWidth * 0.46,
            mouthY - radius * 0.20,
            mouthWidth * 0.92,
            radius * 0.26,
          ),
        );
        break;
      case Mood.good:
        drawDotEyes();
        _arc(
          canvas,
          line,
          12,
          156,
          Rect.fromLTWH(
            center.dx - mouthWidth / 2,
            mouthY - radius * 0.22,
            mouthWidth,
            radius * 0.36,
          ),
        );
        break;
      case Mood.okay:
        drawDotEyes();
        canvas.drawLine(
          Offset(center.dx - mouthWidth * 0.45, mouthY),
          Offset(center.dx + mouthWidth * 0.45, mouthY),
          line,
        );
        break;
      case Mood.drained:
        // Heavy downward-curved sleepy eyes + short flat mouth.
        final eyeW = radius * 0.22;
        final eyeH = radius * 0.15;
        for (final sign in const <double>[-1, 1]) {
          _arc(
            canvas,
            detailLine,
            20,
            140,
            Rect.fromCenter(
              center: Offset(center.dx + sign * eyeDx, eyeY - radius * 0.02),
              width: eyeW,
              height: eyeH,
            ),
          );
        }
        canvas.drawLine(
          Offset(center.dx - mouthWidth * 0.34, mouthY + radius * 0.02),
          Offset(center.dx + mouthWidth * 0.34, mouthY + radius * 0.02),
          line,
        );
        break;
      case Mood.anxious:
        drawDotEyes(yOffset: radius * 0.02);
        // Upturned inner worried brows.
        final browY = eyeY - eyeRadius * 2.1;
        canvas.drawLine(
          Offset(center.dx - eyeDx - eyeRadius * 1.5, browY + eyeRadius * 0.7),
          Offset(center.dx - eyeDx + eyeRadius * 1.4, browY - eyeRadius * 0.1),
          detailLine,
        );
        canvas.drawLine(
          Offset(center.dx + eyeDx + eyeRadius * 1.5, browY + eyeRadius * 0.7),
          Offset(center.dx + eyeDx - eyeRadius * 1.4, browY - eyeRadius * 0.1),
          detailLine,
        );
        // Wavy tense mouth.
        final waveHalf = mouthWidth * 0.48;
        final waveAmp = radius * 0.065;
        final wavePath = Path()
          ..moveTo(center.dx - waveHalf, mouthY)
          ..cubicTo(
            center.dx - waveHalf * 0.5,
            mouthY - waveAmp,
            center.dx - waveHalf * 0.15,
            mouthY + waveAmp,
            center.dx,
            mouthY,
          )
          ..cubicTo(
            center.dx + waveHalf * 0.15,
            mouthY - waveAmp,
            center.dx + waveHalf * 0.5,
            mouthY + waveAmp,
            center.dx + waveHalf,
            mouthY,
          );
        canvas.drawPath(wavePath, line);
        break;
      case Mood.sad:
        drawDotEyes(yOffset: radius * 0.02);
        // Soft downturned outer brows.
        final browY = eyeY - eyeRadius * 2.1;
        canvas.drawLine(
          Offset(center.dx - eyeDx - eyeRadius * 1.5, browY + eyeRadius * 0.5),
          Offset(center.dx - eyeDx + eyeRadius * 1.2, browY - eyeRadius * 0.2),
          detailLine,
        );
        canvas.drawLine(
          Offset(center.dx + eyeDx + eyeRadius * 1.5, browY + eyeRadius * 0.5),
          Offset(center.dx + eyeDx - eyeRadius * 1.2, browY - eyeRadius * 0.2),
          detailLine,
        );
        _arc(
          canvas,
          line,
          202,
          136,
          Rect.fromLTWH(
            center.dx - mouthWidth * 0.45,
            mouthY - radius * 0.03,
            mouthWidth * 0.90,
            radius * 0.30,
          ),
        );
        break;
      case Mood.angry:
        drawDotEyes(yOffset: radius * 0.03);
        // Furrowed V-brows.
        final browY = eyeY - eyeRadius * 2.1;
        canvas.drawLine(
          Offset(center.dx - eyeDx - eyeRadius * 1.5, browY - eyeRadius * 0.2),
          Offset(center.dx - eyeDx + eyeRadius * 1.6, browY + eyeRadius * 0.9),
          detailLine,
        );
        canvas.drawLine(
          Offset(center.dx + eyeDx + eyeRadius * 1.5, browY - eyeRadius * 0.2),
          Offset(center.dx + eyeDx - eyeRadius * 1.6, browY + eyeRadius * 0.9),
          detailLine,
        );
        // Tight downturned frown.
        _arc(
          canvas,
          line,
          205,
          130,
          Rect.fromLTWH(
            center.dx - mouthWidth * 0.40,
            mouthY - radius * 0.01,
            mouthWidth * 0.80,
            radius * 0.24,
          ),
        );
        break;
      case Mood.low:
        drawDotEyes();
        _arc(
          canvas,
          line,
          200,
          140,
          Rect.fromLTWH(
            center.dx - mouthWidth * 0.45,
            mouthY - radius * 0.05,
            mouthWidth * 0.90,
            radius * 0.28,
          ),
        );
        break;
      case Mood.great:
        drawDotEyes(scale: 1.05);
        _arc(
          canvas,
          line,
          8,
          164,
          Rect.fromLTWH(
            center.dx - mouthWidth * 0.54,
            mouthY - radius * 0.26,
            mouthWidth * 1.08,
            radius * 0.42,
          ),
        );
        break;
    }
  }

  void _arc(
    Canvas canvas,
    Paint paint,
    double startDegrees,
    double sweepDegrees,
    Rect rect,
  ) {
    canvas.drawArc(
      rect,
      startDegrees * math.pi / 180,
      sweepDegrees * math.pi / 180,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MoodFacePainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.color != color ||
        oldDelegate.onColor != onColor ||
        oldDelegate.fill != fill;
  }
}

class _CanvasIcon extends StatelessWidget {
  const _CanvasIcon({
    required this.color,
    required this.size,
    required this.draw,
  });

  final Color color;
  final double size;
  final void Function(Canvas canvas, Size size, Color color) draw;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(color: color, draw: draw),
    );
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter({required this.color, required this.draw});

  final Color color;
  final void Function(Canvas canvas, Size size, Color color) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, color);

  @override
  bool shouldRepaint(covariant _IconPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.draw != draw;
  }
}

class BackIcon extends StatelessWidget {
  const BackIcon({super.key, required this.color, this.size = 26});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final stroke = s * 0.085;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final head = Path()
          ..moveTo(s * 0.48, s * 0.24)
          ..lineTo(s * 0.22, s * 0.50)
          ..lineTo(s * 0.48, s * 0.76);
        canvas.drawPath(head, paint);
        canvas.drawLine(
          Offset(s * 0.24, s * 0.50),
          Offset(s * 0.78, s * 0.50),
          paint,
        );
      },
    );
  }
}

class PlusIcon extends StatelessWidget {
  const PlusIcon({super.key, required this.color, this.size = 26});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final stroke = s * 0.09;
        final paint = Paint()
          ..color = color
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(s * 0.50, s * 0.22),
          Offset(s * 0.50, s * 0.78),
          paint,
        );
        canvas.drawLine(
          Offset(s * 0.22, s * 0.50),
          Offset(s * 0.78, s * 0.50),
          paint,
        );
      },
    );
  }
}

class TodayIcon extends StatelessWidget {
  const TodayIcon({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final w = size.width;
        final h = size.height;
        final cx = w / 2;
        final cy = h / 2;
        final stroke = w * 0.075;
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.195,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke,
        );
        final rayInner = w * 0.325;
        final rayOuter = w * 0.435;
        final paint = Paint()
          ..color = color
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final angle = (i * 45.0 - 90.0) * math.pi / 180;
          final cos = math.cos(angle);
          final sin = math.sin(angle);
          canvas.drawLine(
            Offset(cx + cos * rayInner, cy + sin * rayInner),
            Offset(cx + cos * rayOuter, cy + sin * rayOuter),
            paint,
          );
        }
      },
    );
  }
}

class ReviewIcon extends StatelessWidget {
  const ReviewIcon({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final w = size.width;
        final h = size.height;
        final cx = w / 2;
        final cy = h / 2;
        final stroke = w * 0.075;
        final pad = w * 0.14;
        final r = w / 2 - pad;
        final rect = Rect.fromLTWH(pad, pad, w - pad * 2, h - pad * 2);

        // Highlighted mood-map sector (120 degrees from top clockwise).
        const start = -math.pi / 2;
        const sweep = math.pi * 2 / 3;
        canvas.drawArc(
          rect,
          start,
          sweep,
          true,
          Paint()..color = color.withValues(alpha: 0.28),
        );

        final outline = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawCircle(Offset(cx, cy), r, outline);

        final spoke = Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx, cy)
          ..lineTo(
            cx + r * math.cos(start + sweep),
            cy + r * math.sin(start + sweep),
          );
        canvas.drawPath(spoke, outline);
      },
    );
  }
}

class HistoryIcon extends StatelessWidget {
  const HistoryIcon({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final w = size.width;
        final h = size.height;
        final stroke = w * 0.075;
        final left = w * 0.16;
        final top = h * 0.21;
        final right = w * 0.84;
        final bottom = h * 0.85;
        final radius = w * 0.11;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeJoin = StrokeJoin.round;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(left, top, right, bottom),
            Radius.circular(radius),
          ),
          paint,
        );
        final linePaint = Paint()
          ..color = color
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(left, h * 0.39),
          Offset(right, h * 0.39),
          linePaint,
        );
        canvas.drawLine(
          Offset(w * 0.36, h * 0.13),
          Offset(w * 0.36, h * 0.27),
          linePaint,
        );
        canvas.drawLine(
          Offset(w * 0.64, h * 0.13),
          Offset(w * 0.64, h * 0.27),
          linePaint,
        );

        final dotPaint = Paint()..color = color;
        final dotR = w * 0.042;
        for (final y in <double>[h * 0.54, h * 0.70]) {
          for (final x in <double>[w * 0.33, w * 0.50, w * 0.67]) {
            canvas.drawCircle(Offset(x, y), dotR, dotPaint);
          }
        }
      },
    );
  }
}

class SettingsIcon extends StatelessWidget {
  const SettingsIcon({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final w = size.width;
        final h = size.height;
        final stroke = w * 0.075;
        final left = w * 0.16;
        final right = w * 0.84;
        final knobR = w * 0.085;
        final ys = <double>[h * 0.28, h * 0.50, h * 0.72];
        final knobs = <double>[w * 0.62, w * 0.36, w * 0.58];
        final linePaint = Paint()
          ..color = color
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
        final knobPaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke;
        for (var i = 0; i < ys.length; i++) {
          final kx = knobs[i];
          final y = ys[i];
          if (kx - knobR > left) {
            canvas.drawLine(Offset(left, y), Offset(kx - knobR, y), linePaint);
          }
          if (kx + knobR < right) {
            canvas.drawLine(Offset(kx + knobR, y), Offset(right, y), linePaint);
          }
          canvas.drawCircle(Offset(kx, y), knobR, knobPaint);
        }
      },
    );
  }
}

class ChevronRight extends StatelessWidget {
  const ChevronRight({super.key, required this.color, this.size = 16});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final stroke = s * 0.115;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final path = Path()
          ..moveTo(s * 0.38, s * 0.22)
          ..lineTo(s * 0.66, s * 0.50)
          ..lineTo(s * 0.38, s * 0.78);
        canvas.drawPath(path, paint);
      },
    );
  }
}

class TasksIcon extends StatelessWidget {
  const TasksIcon({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final stroke = s * 0.075;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.15, s * 0.15, s * 0.70, s * 0.70),
          Radius.circular(s * 0.18),
        );
        canvas.drawRRect(box, paint);

        final check = Path()
          ..moveTo(s * 0.33, s * 0.51)
          ..lineTo(s * 0.45, s * 0.63)
          ..lineTo(s * 0.68, s * 0.39);
        canvas.drawPath(check, paint);
      },
    );
  }
}

class TaskCheckMark extends StatelessWidget {
  const TaskCheckMark({super.key, required this.color, this.size = 14});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final path = Path()
          ..moveTo(s * 0.20, s * 0.52)
          ..lineTo(s * 0.42, s * 0.74)
          ..lineTo(s * 0.82, s * 0.30);
        canvas.drawPath(path, paint);
      },
    );
  }
}

class EditIcon extends StatelessWidget {
  const EditIcon({super.key, required this.color, this.size = 18});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _CanvasIcon(
      color: color,
      size: size,
      draw: (canvas, size, color) {
        final s = size.shortestSide;
        final paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.09
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final pencil = Path()
          ..moveTo(s * 0.24, s * 0.68)
          ..lineTo(s * 0.66, s * 0.26)
          ..lineTo(s * 0.79, s * 0.39)
          ..lineTo(s * 0.37, s * 0.81)
          ..lineTo(s * 0.20, s * 0.85)
          ..close();
        canvas.drawPath(pencil, paint);
        canvas.drawLine(
          Offset(s * 0.20, s * 0.85),
          Offset(s * 0.24, s * 0.68),
          paint,
        );
        canvas.drawLine(
          Offset(s * 0.33, s * 0.72),
          Offset(s * 0.72, s * 0.33),
          paint,
        );
      },
    );
  }
}
