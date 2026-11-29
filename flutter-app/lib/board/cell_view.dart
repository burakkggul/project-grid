import 'dart:math';

import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// Tek bir hareketli öğenin görünümü: sayı karesi, joker veya taş.
/// Figma "Tile" bileşeni: düz renk yüzey + altta koyu "dudak" (3B taş hissi).
class CellView extends StatelessWidget {
  const CellView({super.key, required this.cell, required this.size});

  final Cell cell;
  final double size;

  /// Figma'daki kare 72 px; yazı ve köşe ölçüleri buna göre ölçeklenir.
  double get _scale => size / 72;

  @override
  Widget build(BuildContext context) => switch (cell) {
    Tile(:final value, :final marked) => _tile(value, marked),
    Joker() => Pebble(
      size: size,
      fill: TileColors.joker.first,
      lip: const Color(0xFFC86A9C),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: TileColors.joker,
      ),
      child: Icon(Icons.star_rounded, color: Colors.white, size: 38 * _scale),
    ),
    Stone(:final hp) => _stone(context, hp),
    Empty() || Wall() => const SizedBox.shrink(),
  };

  Widget _tile(int value, bool marked) {
    final fontSize =
        switch ('$value'.length) {
          <= 2 => 32.0,
          3 => 26.0,
          4 => 21.0,
          _ => 17.0,
        } *
        _scale;
    return Pebble(
      size: size,
      fill: TileColors.fill(value),
      badge: marked ? _badge() : null,
      child: Text(
        '$value',
        style: GoogleFonts.nunito(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5 * _scale,
          color: TileColors.text(value),
          height: 1,
        ),
        textScaler: TextScaler.noScaling,
      ),
    );
  }

  /// ×2 rozeti (GDD 04 §1).
  Widget _badge() => Container(
    padding: EdgeInsets.symmetric(horizontal: 4 * _scale, vertical: _scale),
    decoration: BoxDecoration(
      color: const Color(0xFFFFC83D),
      borderRadius: BorderRadius.circular(6 * _scale),
      border: Border.all(color: Colors.white, width: 1.2 * _scale),
    ),
    child: Text(
      '×2',
      style: GoogleFonts.nunito(
        fontSize: 10 * _scale,
        fontWeight: FontWeight.w900,
        color: TileColors.textDark,
        height: 1.1,
      ),
      textScaler: TextScaler.noScaling,
    ),
  );

  Widget _stone(BuildContext context, int hp) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: BoulderPainter(
        base: GameColors.of(context).stone,
        cracked: hp < Stone.initialHp,
      ),
    ),
  );
}

/// Figma kare formu: yüzey + altta 4 px'lik koyu kenar + yumuşak gölge.
class Pebble extends StatelessWidget {
  const Pebble({
    super.key,
    required this.size,
    required this.fill,
    required this.child,
    this.lip,
    this.gradient,
    this.badge,
  });

  final double size;
  final Color fill;
  final Color? lip;
  final Gradient? gradient;
  final Widget child;
  final Widget? badge;

  /// Alt kenar: yüzeyin lacivert metin rengine doğru koyulaşmış hâli.
  /// Doygunluğu artırmadığı için açık renklerde de sakin durur.
  static Color lipOf(Color fill) =>
      Color.lerp(fill, const Color(0xFF1C2340), 0.16)!;

  @override
  Widget build(BuildContext context) {
    final s = size / 72;
    final radius = BorderRadius.circular(12 * s);
    final lipHeight = 4 * s;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: lip ?? lipOf(fill),
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1C2340).withValues(alpha: 0.10),
                    offset: Offset(0, 2 * s),
                    blurRadius: 4 * s,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: lipHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: gradient == null ? fill : null,
                gradient: gradient,
                borderRadius: radius,
              ),
              child: Center(child: child),
            ),
          ),
          if (badge != null)
            Positioned(top: 4 * s, right: 4 * s, child: badge!),
        ],
      ),
    );
  }
}

/// Duvar: zemine gömülü koyu blok, çapraz çizgili (Figma "Tile/Wall").
class WallView extends StatelessWidget {
  const WallView({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.wall,
        borderRadius: BorderRadius.circular(12 * size / 72),
        border: Border.all(
          color: Color.lerp(colors.wall, Colors.black, 0.3)!,
          width: 2 * size / 72,
        ),
      ),
      child: CustomPaint(
        painter: _HatchPainter(Colors.white.withValues(alpha: 0.22)),
      ),
    );
  }
}

class _HatchPainter extends CustomPainter {
  _HatchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    for (final t in [0.0, 0.28, -0.28]) {
      canvas.drawLine(
        Offset(w * (0.30 + t), h * 0.70 + h * t),
        Offset(w * (0.70 + t), h * 0.30 + h * t),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HatchPainter old) => old.color != color;
}

/// Taş: düzensiz hatlı, yüzeyleri ışık alan bir kaya (GDD 04 §1: "gri,
/// pürüzlü doku; canı 1'e inince çatlak"). Kare formundan bilerek farklı:
/// birleşmeyen bir engel olduğu ilk bakışta anlaşılsın.
class BoulderPainter extends CustomPainter {
  BoulderPainter({required this.base, required this.cracked});

  final Color base;
  final bool cracked;

  static const _ink = Color(0xFF1C2340);

  // Dış hat ve yüzey köşeleri, 0–1 aralığında (sol üstten saat yönünde).
  static const _outline = [
    Offset(0.10, 0.34),
    Offset(0.27, 0.12),
    Offset(0.58, 0.06),
    Offset(0.85, 0.18),
    Offset(0.95, 0.50),
    Offset(0.86, 0.80),
    Offset(0.56, 0.90),
    Offset(0.22, 0.86),
    Offset(0.06, 0.60),
  ];
  static const _top = [
    Offset(0.10, 0.34),
    Offset(0.27, 0.12),
    Offset(0.58, 0.06),
    Offset(0.62, 0.30),
    Offset(0.36, 0.44),
  ];
  static const _right = [
    Offset(0.58, 0.06),
    Offset(0.85, 0.18),
    Offset(0.95, 0.50),
    Offset(0.86, 0.80),
    Offset(0.70, 0.56),
    Offset(0.62, 0.30),
  ];

  Path _rounded(List<Offset> pts, Size size) {
    Offset p(int i) {
      final o = pts[i % pts.length];
      return Offset(o.dx * size.width, o.dy * size.height);
    }

    // Köşeleri yumuşatmak için kenar ortalarından geçen eğri.
    final path = Path();
    final start = Offset.lerp(p(0), p(1), 0.5)!;
    path.moveTo(start.dx, start.dy);
    for (var i = 1; i <= pts.length; i++) {
      final mid = Offset.lerp(p(i), p(i + 1), 0.5)!;
      path.quadraticBezierTo(p(i).dx, p(i).dy, mid.dx, mid.dy);
    }
    return path..close();
  }

  Path _poly(List<Offset> pts, Size size) => Path()
    ..addPolygon([
      for (final o in pts) Offset(o.dx * size.width, o.dy * size.height),
    ], true);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final s = w / 72;
    final rock = _rounded(_outline, size);
    final light = Color.lerp(base, Colors.white, 0.28)!;
    final shade = Color.lerp(base, _ink, 0.22)!;
    final lip = Color.lerp(base, _ink, 0.42)!;

    // Zemindeki gölge ve alttaki kalınlık (karelerdeki "dudak" gibi).
    canvas.drawOval(
      Rect.fromLTWH(w * 0.12, size.height * 0.80, w * 0.80, size.height * 0.16),
      Paint()..color = _ink.withValues(alpha: 0.18),
    );
    canvas.drawPath(rock.shift(Offset(0, 5 * s)), Paint()..color = lip);
    canvas.drawPath(rock, Paint()..color = base);

    // Yüzeyler: üst ışıkta, sağ gölgede.
    canvas.save();
    canvas.clipPath(rock);
    canvas.drawPath(_poly(_top, size), Paint()..color = light);
    canvas.drawPath(_poly(_right, size), Paint()..color = shade);

    // Yüzey kenarları.
    final ridge = Paint()
      ..color = _ink.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.36, size.height * 0.44)
        ..lineTo(w * 0.62, size.height * 0.30)
        ..lineTo(w * 0.58, size.height * 0.06)
        ..moveTo(w * 0.62, size.height * 0.30)
        ..lineTo(w * 0.70, size.height * 0.56)
        ..lineTo(w * 0.86, size.height * 0.80),
      ridge,
    );

    // Oyuklar: koyu çukur + alt kenarında ince ışık.
    final rng = Random(11);
    for (final c in const [
      Offset(0.30, 0.62),
      Offset(0.48, 0.74),
      Offset(0.22, 0.48),
      Offset(0.80, 0.42),
      Offset(0.44, 0.24),
    ]) {
      final r = (2.0 + rng.nextDouble() * 1.8) * s;
      final o = Offset(c.dx * w, c.dy * size.height);
      canvas.drawCircle(
        o.translate(0, 0.8 * s),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.18),
      );
      canvas.drawCircle(o, r, Paint()..color = _ink.withValues(alpha: 0.22));
    }
    canvas.restore();

    // Dış hat.
    canvas.drawPath(
      rock,
      Paint()
        ..color = _ink.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s,
    );

    if (!cracked) return;
    // Çatlak: koyu yarık + yanında ince ışık çizgisi.
    final crack = Path()
      ..moveTo(w * 0.40, size.height * 0.08)
      ..lineTo(w * 0.50, size.height * 0.30)
      ..lineTo(w * 0.40, size.height * 0.48)
      ..lineTo(w * 0.56, size.height * 0.66)
      ..lineTo(w * 0.50, size.height * 0.88)
      ..moveTo(w * 0.40, size.height * 0.48)
      ..lineTo(w * 0.22, size.height * 0.56);
    canvas.save();
    canvas.clipPath(rock);
    canvas.drawPath(
      crack.shift(Offset(1.2 * s, 0)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      crack,
      Paint()
        ..color = _ink.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BoulderPainter old) =>
      old.base != base || old.cracked != cracked;
}
