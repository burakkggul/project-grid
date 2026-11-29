import 'dart:math';

import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// Tahtadan skor kartına uçacak bir puan.
class ScoreFlight {
  const ScoreFlight({
    required this.points,
    required this.from,
    this.golden = false,
    this.combo = 1,
  });

  final int points;

  /// Başlangıç noktası (ekran koordinatı).
  final Offset from;

  /// ×2 işaretli birleşme: altın renk.
  final bool golden;

  /// Hamledeki birleşme sayısı. Büyük komboda yazı büyür ve renklenir.
  final int combo;
}

/// Uçuş süresi: kısa bir yükseliş, ardından kavisle skora gidiş.
const Duration scoreFlightDuration = Duration(milliseconds: 560);

/// Puanları skor kartına uçuran katman (GDD 04 §2.3). Ekranın üstünde,
/// dokunmaları geçiren bir Stack katmanı olarak durur.
class ScoreFlightLayer extends StatefulWidget {
  const ScoreFlightLayer({super.key, required this.target});

  /// Hedef: skor değerinin bulunduğu widget.
  final GlobalKey target;

  @override
  State<ScoreFlightLayer> createState() => ScoreFlightLayerState();
}

class ScoreFlightLayerState extends State<ScoreFlightLayer>
    with TickerProviderStateMixin {
  final List<_Active> _active = [];

  /// [flight]'ı uçurur; varınca [onArrive] çağrılır. Bu katman ya da hedef
  /// yoksa [onArrive] hemen çağrılır (puan kaybolmaz).
  void launch(ScoreFlight flight, VoidCallback onArrive) {
    final layer = context.findRenderObject() as RenderBox?;
    final target =
        widget.target.currentContext?.findRenderObject() as RenderBox?;
    if (layer == null || target == null || !layer.attached) {
      onArrive();
      return;
    }
    final from = layer.globalToLocal(flight.from);
    // Skor sayısının ortasına, biraz sola: sayı sola yaslı.
    final to = layer.globalToLocal(
      target.localToGlobal(Offset(min(40, target.size.width / 2), 0)) +
          Offset(0, target.size.height / 2),
    );
    final controller = AnimationController(
      vsync: this,
      duration: scoreFlightDuration,
    );
    final active = _Active(flight, from, to, controller);
    controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      onArrive();
      setState(() => _active.remove(active));
      controller.dispose();
    });
    setState(() => _active.add(active));
    controller.forward();
  }

  /// Geri alma / yeni oyun: havadaki puanları iptal et (varış çağrılmaz).
  void clear() {
    for (final a in _active) {
      a.controller.dispose();
    }
    setState(_active.clear);
  }

  @override
  void dispose() {
    for (final a in _active) {
      a.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final a in _active)
            AnimatedBuilder(
              animation: a.controller,
              builder: (context, _) => _flying(a, colors, number),
            ),
        ],
      ),
    );
  }

  Widget _flying(_Active a, GameColors colors, NumberFormat number) {
    final t = a.controller.value;
    const rise = 0.25;
    final Offset pos;
    final double scale;
    if (t < rise) {
      // Birleşmenin üstünde belirip hafifçe yükselir.
      final p = Curves.easeOut.transform(t / rise);
      pos = a.from - Offset(0, 22 * p);
      scale = 0.6 + 0.5 * Curves.easeOutBack.transform(p);
    } else {
      // Kavisle skora: kontrol noktası iki ucun üstünde.
      final p = Curves.easeInCubic.transform((t - rise) / (1 - rise));
      final start = a.from - const Offset(0, 22);
      final control = Offset(
        (start.dx + a.to.dx) / 2,
        min(start.dy, a.to.dy) - 60,
      );
      pos = _bezier(start, control, a.to, p);
      scale = 1.1 - 0.45 * p;
    }
    final f = a.flight;
    final tier = (f.combo - 1).clamp(0, 3);
    final color = f.golden
        ? const Color(0xFFE0A100)
        : switch (tier) {
            0 => colors.accent,
            1 => colors.accent,
            2 => colors.streak,
            _ => const Color(0xFFE0A100),
          };
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: t > 0.92 ? (1 - t) / 0.08 : 1,
            child: Text(
              '+${number.format(f.points)}',
              textScaler: TextScaler.noScaling,
              style: GoogleFonts.nunito(
                fontSize: 22 + 3.0 * tier,
                fontWeight: FontWeight.w900,
                color: color,
                shadows: [
                  Shadow(
                    color: colors.bg.withValues(alpha: 0.95),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Offset _bezier(Offset a, Offset c, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }
}

class _Active {
  _Active(this.flight, this.from, this.to, this.controller);

  final ScoreFlight flight;
  final Offset from;
  final Offset to;
  final AnimationController controller;
}
