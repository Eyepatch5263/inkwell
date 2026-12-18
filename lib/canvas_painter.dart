import 'package:material_ui/material_ui.dart';
import 'models.dart';

class PagePainter extends CustomPainter {
  final Sheet sheet;
  final bool paperOnly, marksOnly;
  PagePainter(this.sheet, {this.paperOnly = false, this.marksOnly = false});
  @override
  void paint(Canvas canvas, Size size) {
    if (!marksOnly) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFFFFFEFA),
      );
      final grid = Paint()
        ..color = const Color(0xFFE8DED4)
        ..strokeWidth = .7;
      if (sheet.paper == 'Dots') {
        for (double x = 24; x < size.width; x += 24) {
          for (double y = 24; y < size.height; y += 24) {
            canvas.drawCircle(Offset(x, y), .9, grid);
          }
        }
      }
      if (['Ruled', 'Grid', 'Cornell'].contains(sheet.paper)) {
        for (double y = 48; y < size.height; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
        }
        if (sheet.paper == 'Grid') {
          for (double x = 0; x < size.width; x += 28) {
            canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
          }
        }
        if (sheet.paper == 'Cornell') {
          canvas.drawLine(
            const Offset(175, 0),
            Offset(175, size.height),
            grid..color = const Color(0xFFD8A8A8),
          );
          canvas.drawLine(
            Offset(0, size.height - 180),
            Offset(size.width, size.height - 180),
            grid,
          );
        }
      }
    }
    if (paperOnly) return;
    for (final m in [...sheet.guides, ...sheet.marks]) {
      if (m.points.isEmpty || m.tool == 'Image') continue;
      final a = m.points.first, b = m.points.last;
      final p = Paint()
        ..color = Color(m.color)
        ..strokeWidth = m.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (['Text', 'Sticky'].contains(m.tool)) {
        if (m.tool == 'Sticky') {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              a & const Size(220, 160),
              const Radius.circular(4),
            ),
            Paint()..color = const Color(0xFFFFE9A0),
          );
        }
        final tp = TextPainter(
          text: TextSpan(
            text: m.text,
            style: TextStyle(
              color: Color(m.color),
              fontFamily: 'Manrope',
              fontSize: m.fontSize,
              fontWeight: m.bold ? FontWeight.w700 : FontWeight.w400,
              height: 1.4,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: m.tool == 'Sticky' ? 5 : 20,
          ellipsis: '…',
        )..layout(maxWidth: m.textWidth);
        tp.paint(canvas, a + const Offset(10, 8));
        continue;
      }
      if (m.tool == 'Tape') {
        canvas.drawRect(
          Rect.fromPoints(a, b),
          Paint()..color = Color(m.color).withValues(alpha: .8),
        );
        continue;
      }
      if (m.tool == 'Highlighter') {
        p.color = Color(m.color).withValues(alpha: .28);
        p.strokeWidth = m.width * 5;
      }
      if (m.tool == 'Pencil') {
        p.color = Color(m.color).withValues(alpha: .65);
        p.strokeWidth = m.width * .65;
      }
      if (m.tool == 'Table') {
        final rect = Rect.fromPoints(a, b);
        canvas.drawRect(rect, p);
        for (var i = 1; i < 4; i++) {
          canvas.drawLine(
            Offset(rect.left, rect.top + rect.height * i / 4),
            Offset(rect.right, rect.top + rect.height * i / 4),
            p,
          );
        }
        for (var i = 1; i < 3; i++) {
          canvas.drawLine(
            Offset(rect.left + rect.width * i / 3, rect.top),
            Offset(rect.left + rect.width * i / 3, rect.bottom),
            p,
          );
        }
      } else if (m.tool == 'Rectangle') {
        canvas.drawRect(Rect.fromPoints(a, b), p);
      } else if (m.tool == 'Ellipse') {
        canvas.drawOval(Rect.fromPoints(a, b), p);
      } else if (['Line', 'Arrow'].contains(m.tool)) {
        canvas.drawLine(a, b, p);
        if (m.tool == 'Arrow' && (b - a).distance > 0) {
          final d = (b - a) / (b - a).distance;
          final side = Offset(-d.dy, d.dx);
          canvas.drawLine(b, b - d * 18 + side * 9, p);
          canvas.drawLine(b, b - d * 18 - side * 9, p);
        }
      } else if (m.points.length == 1) {
        canvas.drawCircle(a, p.strokeWidth / 2, p..style = PaintingStyle.fill);
      } else {
        if (['Pen', 'Pencil'].contains(m.tool) &&
            m.pressures.length == m.points.length) {
          for (var i = 1; i < m.points.length; i++) {
            p.strokeWidth =
                m.width *
                (m.tool == 'Pencil' ? .65 : 1) *
                (.3 + .7 * m.pressures[i]);
            canvas.drawLine(m.points[i - 1], m.points[i], p);
          }
          continue;
        }
        final path = Path()..moveTo(a.dx, a.dy);
        for (final point in m.points.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PagePainter oldDelegate) => true;
}
