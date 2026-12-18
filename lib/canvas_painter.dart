import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'models.dart';

class PagePainter extends CustomPainter {
  final Sheet sheet;
  final String paper;
  final bool paperOnly, marksOnly;
  final int revision;
  final ValueListenable<int>? repaint;

  PagePainter(
    this.sheet, {
    this.paperOnly = false,
    this.marksOnly = false,
    this.revision = 0,
    this.repaint,
  }) : paper = sheet.paper,
       super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (!marksOnly) _paintPaper(canvas, size);
    if (paperOnly) return;
    for (final guide in sheet.guides) {
      paintMark(canvas, guide);
    }
    for (final mark in sheet.marks) {
      paintMark(canvas, mark);
    }
  }

  void _paintPaper(Canvas canvas, Size size) {
    final isDark = sheet.paper == 'Dark';
    final pageColor = switch (sheet.paper) {
      'Cream' => const Color(0xFFFFF6E8),
      'Dark' => const Color(0xFF282725),
      _ => const Color(0xFFFFFEFA),
    };
    canvas.drawRect(Offset.zero & size, Paint()..color = pageColor);
    final grid = Paint()
      ..color = isDark ? const Color(0xFF4A4844) : const Color(0xFFE8DED4)
      ..strokeWidth = .7
      ..isAntiAlias = true;
    if (sheet.paper == 'Dots') {
      for (double x = 24; x < size.width; x += 24) {
        for (double y = 24; y < size.height; y += 24) {
          canvas.drawCircle(Offset(x, y), .9, grid);
        }
      }
    } else if ([
      'Ruled',
      'Grid',
      'Graph',
      'Engineering',
      'Cornell',
    ].contains(sheet.paper)) {
      final spacing = sheet.paper == 'Engineering' ? 14.0 : 28.0;
      for (double y = 48; y < size.height; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
        if (sheet.paper == 'Engineering' && ((y - 48) ~/ spacing) % 4 == 0) {
          canvas.drawLine(
            Offset(0, y),
            Offset(size.width, y),
            Paint()
              ..color = const Color(0xFF9FB9CF).withValues(alpha: .72)
              ..strokeWidth = 1,
          );
        }
      }
      if (['Grid', 'Graph', 'Engineering'].contains(sheet.paper)) {
        for (double x = 0; x < size.width; x += spacing) {
          final isMajor =
              sheet.paper == 'Engineering' && (x ~/ spacing) % 4 == 0;
          final line = Paint()
            ..color = isMajor
                ? const Color(0xFF9FB9CF).withValues(alpha: .72)
                : grid.color
            ..strokeWidth = isMajor ? 1 : .7
            ..isAntiAlias = true;
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        }
      }
      if (sheet.paper == 'Cornell') {
        final margin = Paint()
          ..color = const Color(0xFFD8A8A8)
          ..strokeWidth = .7;
        canvas.drawLine(const Offset(175, 0), Offset(175, size.height), margin);
        canvas.drawLine(
          Offset(0, size.height - 180),
          Offset(size.width, size.height - 180),
          grid,
        );
      }
    } else if (sheet.paper == 'Isometric') {
      final iso = Paint()
        ..color = isDark ? const Color(0xFF4A4844) : const Color(0xFFE8DED4)
        ..strokeWidth = .65;
      const spacing = 28.0;
      for (double x = 0; x < size.width; x += spacing) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), iso);
      }
      for (
        double offset = -size.height;
        offset < size.width;
        offset += spacing
      ) {
        canvas.drawLine(
          Offset(offset, 0),
          Offset(offset + size.height, size.height),
          iso,
        );
        canvas.drawLine(
          Offset(offset, 0),
          Offset(offset - size.height, size.height),
          iso,
        );
      }
    } else if (sheet.paper == 'Music') {
      for (double top = 48; top < size.height; top += 120) {
        for (var line = 0; line < 5; line++) {
          canvas.drawLine(
            Offset(0, top + line * 9),
            Offset(size.width, top + line * 9),
            grid,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant PagePainter oldDelegate) =>
      oldDelegate.sheet != sheet ||
      oldDelegate.paper != paper ||
      oldDelegate.revision != revision ||
      oldDelegate.paperOnly != paperOnly ||
      oldDelegate.marksOnly != marksOnly;
}

class InteractionPainter extends CustomPainter {
  final Mark? active;
  final Rect? selection;
  final Offset? eraserCursor;
  final double eraserRadius;

  InteractionPainter({
    required this.active,
    required this.selection,
    required this.eraserCursor,
    required this.eraserRadius,
    required ValueListenable<int> revision,
  }) : super(repaint: revision);

  @override
  void paint(Canvas canvas, Size size) {
    if (active != null) paintMark(canvas, active!);
    if (selection != null) {
      canvas.drawRect(
        selection!,
        Paint()
          ..color = const Color(0xFFA75036)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }
    if (eraserCursor != null) {
      canvas.drawCircle(
        eraserCursor!,
        eraserRadius,
        Paint()
          ..color = const Color(0xFF68584E).withValues(alpha: .82)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        eraserCursor!,
        2,
        Paint()..color = const Color(0xFF68584E).withValues(alpha: .82),
      );
    }
  }

  @override
  bool shouldRepaint(covariant InteractionPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.selection != selection ||
      oldDelegate.eraserCursor != eraserCursor ||
      oldDelegate.eraserRadius != eraserRadius;
}

void paintMark(Canvas canvas, Mark mark) {
  if (mark.points.isEmpty || mark.tool == 'Image') return;
  final first = mark.points.first;
  final last = mark.points.last;
  final base = Color(mark.color).withValues(alpha: mark.opacity.clamp(0, 1));
  final paint = Paint()
    ..color = base
    ..strokeWidth = mark.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;

  if (mark.tool == 'Sticky') {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        first & const Size(220, 160),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFFFE9A0),
    );
  }
  if (['Text', 'Sticky'].contains(mark.tool)) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: mark.text,
        style: TextStyle(
          color: base,
          fontFamily: 'Manrope',
          fontSize: mark.fontSize,
          fontWeight: mark.bold ? FontWeight.w700 : FontWeight.w400,
          height: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: mark.tool == 'Sticky' ? 5 : 20,
      ellipsis: '…',
    )..layout(maxWidth: mark.textWidth);
    textPainter.paint(canvas, first + const Offset(10, 8));
    return;
  }
  if (mark.tool == 'Tape') {
    canvas.drawRect(
      Rect.fromPoints(first, last),
      Paint()..color = base.withValues(alpha: .8),
    );
    return;
  }
  if (mark.tool == 'Highlighter') {
    paint
      ..color = base.withValues(alpha: mark.opacity.clamp(0, 1) * .27)
      ..strokeWidth = mark.width * 5;
  }
  if (mark.tool == 'Pencil') {
    paint
      ..color = base.withValues(alpha: mark.opacity.clamp(0, 1) * .46)
      ..strokeWidth = mark.width * .72;
  }
  if (mark.points.length == 1) {
    final radius = mark.width * _pressureAt(mark, 0) / 2;
    canvas.drawCircle(first, radius, paint..style = PaintingStyle.fill);
    return;
  }

  if (mark.tool == 'Table') {
    final rect = Rect.fromPoints(first, last);
    canvas.drawRect(rect, paint);
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(rect.left, rect.top + rect.height * i / 4),
        Offset(rect.right, rect.top + rect.height * i / 4),
        paint,
      );
    }
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(rect.left + rect.width * i / 3, rect.top),
        Offset(rect.left + rect.width * i / 3, rect.bottom),
        paint,
      );
    }
    return;
  }
  if (mark.tool == 'Rectangle') {
    canvas.drawRect(Rect.fromPoints(first, last), paint);
    return;
  }
  if (mark.tool == 'Ellipse') {
    canvas.drawOval(Rect.fromPoints(first, last), paint);
    return;
  }
  if (['Line', 'Arrow'].contains(mark.tool)) {
    canvas.drawLine(first, last, paint);
    if (mark.tool == 'Arrow' && (last - first).distance > 0) {
      final direction = (last - first) / (last - first).distance;
      final side = Offset(-direction.dy, direction.dx);
      canvas.drawLine(last, last - direction * 18 + side * 9, paint);
      canvas.drawLine(last, last - direction * 18 - side * 9, paint);
    }
    return;
  }

  final pressureTool =
      ['Pen', 'Pencil', 'Fountain', 'Brush'].contains(mark.tool) &&
      mark.pressureSensitive &&
      mark.pressures.length == mark.points.length;
  if (pressureTool || mark.tool == 'Calligraphy') {
    for (var i = 1; i < mark.points.length; i++) {
      final start = mark.points[i - 1];
      final end = mark.points[i];
      final pressure = (_pressureAt(mark, i - 1) + _pressureAt(mark, i)) / 2;
      var factor = 1.0;
      if (pressureTool) {
        factor = switch (mark.tool) {
          'Pencil' => .22 + .78 * pressure,
          'Fountain' => .3 + .95 * pressure,
          'Brush' => .18 + 1.45 * pressure,
          _ => .28 + .92 * pressure,
        };
      }
      if (mark.tool == 'Calligraphy') {
        final delta = end - start;
        final strokeAngle = math.atan2(delta.dy, delta.dx);
        factor =
            .22 +
            .9 * math.sin(strokeAngle - mark.nibAngle * math.pi / 180).abs();
        factor *= .7 + .3 * pressure;
      }
      final t = i / (mark.points.length - 1);
      final taperFactor = _taperAt(t, mark.taper.clamp(0, .45));
      paint.strokeWidth = mark.width * factor * taperFactor;
      canvas.drawLine(start, end, paint);
    }
    return;
  }

  final smooth = _smoothedPath(mark.points, mark.smoothing.clamp(0, .8));
  canvas.drawPath(smooth, paint);
}

double _pressureAt(Mark mark, int index) {
  if (mark.pressures.length != mark.points.length) return 1;
  return mark.pressures[index].clamp(.08, 1.0);
}

double _taperAt(double t, double amount) {
  if (amount <= 0) return 1;
  final inFactor = (t / amount).clamp(0, 1);
  final outFactor = ((1 - t) / amount).clamp(0, 1);
  return .18 + .82 * math.min(inFactor, outFactor);
}

Path _smoothedPath(List<Offset> points, double smoothing) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  if (points.length == 2 || smoothing <= 0) {
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }
  for (var i = 1; i < points.length - 1; i++) {
    final current = points[i];
    final next = points[i + 1];
    final midpoint = Offset.lerp(current, next, .5)!;
    final end = Offset.lerp(current, midpoint, smoothing)!;
    path.quadraticBezierTo(current.dx, current.dy, end.dx, end.dy);
  }
  path.lineTo(points.last.dx, points.last.dy);
  return path;
}
