import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

const ink = Color(0xFF402C24);
const terracotta = Color(0xFFA75036);
const cream = Color(0xFFFCF7F0);
const peach = Color(0xFFF6D0AD);
const muted = Color(0xFF88786C);
const hairline = Color(0xFFE9DCD0);
const coverColors = [
  Color(0xFFF2D8A5),
  Color(0xFFF0CDB6),
  Color(0xFFEADBBE),
  Color(0xFFE5BDB7),
];
int coverVariant(int color) => color == 0xFFE5A46E
    ? 1
    : color == 0xFF74A79B
    ? 2
    : color % 4;
Color coverColor(int color) => coverColors[coverVariant(color)];

ThemeData inkwellTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: cream,
  fontFamily: 'Manrope',
  colorScheme: ColorScheme.fromSeed(
    seedColor: terracotta,
    primary: terracotta,
    secondary: peach,
    surface: cream,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: ink),
    bodyLarge: TextStyle(color: ink),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: cream,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
  ),
  tooltipTheme: TooltipThemeData(
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(8),
    ),
    textStyle: const TextStyle(
      color: Colors.white,
      fontFamily: 'Manrope',
      fontSize: 11,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: terracotta,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      textStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF2E9DF),
    hintStyle: const TextStyle(color: muted, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: terracotta, width: 1),
    ),
  ),
  dividerTheme: const DividerThemeData(color: hairline, thickness: 1),
);

class Spark extends StatelessWidget {
  final double size;
  final Color color;
  const Spark({super.key, this.size = 40, this.color = ink});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: SparkPainter(color));
}

class SparkPainter extends CustomPainter {
  final Color color;
  SparkPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height / 2);
    final p = Paint()
      ..color = color
      ..strokeWidth = s.width * .095
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      c.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * s.width * .12,
        center + Offset(math.cos(a), math.sin(a)) * s.width * .43,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SparkPainter old) => old.color != color;
}

class CoverArt extends CustomPainter {
  final int variant;
  final Color color;
  CoverArt(this.variant, {this.color = ink});
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.clipRect(Offset.zero & s);
    final p = Paint()
      ..color = color.withValues(alpha: .23)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    if (variant % 4 == 0) {
      for (var i = 0; i < 11; i++) {
        final x = s.width * .55 + i * 8;
        c.drawOval(
          Rect.fromCenter(
            center: Offset(x, s.height * .78),
            width: s.width * .62,
            height: s.height * .68,
          ),
          p,
        );
      }
    } else if (variant % 4 == 1) {
      for (var i = 0; i < 9; i++) {
        final y = s.height * .46 + i * 14;
        final path = Path()
          ..moveTo(-30, y)
          ..cubicTo(
            s.width * .25,
            y - 70,
            s.width * .66,
            y + 85,
            s.width + 30,
            y - 20,
          );
        c.drawPath(path, p);
      }
    } else if (variant % 4 == 2) {
      for (double x = 0; x < s.width; x += 18) {
        c.drawLine(
          Offset(x, s.height * .5),
          Offset(x, s.height),
          p..color = color.withValues(alpha: .12),
        );
      }
      for (double y = s.height * .5; y < s.height; y += 18) {
        c.drawLine(Offset(0, y), Offset(s.width, y), p);
      }
      c.drawCircle(
        Offset(s.width * .72, s.height * .77),
        s.width * .25,
        Paint()..color = color.withValues(alpha: .13),
      );
    } else {
      for (var i = 0; i < 6; i++) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(s.width * .8, s.height * .82),
              width: 80 + i * 24,
              height: 80 + i * 24,
            ),
            const Radius.circular(24),
          ),
          p,
        );
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CoverArt old) =>
      old.variant != variant || old.color != color;
}

class PaperStack extends StatelessWidget {
  const PaperStack({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, s) => Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(
          angle: -.18,
          child: Container(
            width: 130,
            height: 158,
            decoration: BoxDecoration(
              color: peach,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(20, -8),
          child: Transform.rotate(
            angle: .14,
            child: Container(
              width: 130,
              height: 158,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF9F1),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spark(size: 28),
                  const Spacer(),
                  const Text(
                    'little\nideas.',
                    style: TextStyle(
                      fontFamily: 'Editorial',
                      fontSize: 18,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(height: 2, width: 65, color: hairline),
                  const SizedBox(height: 6),
                  Container(height: 2, width: 40, color: hairline),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
