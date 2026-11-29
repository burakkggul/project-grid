import 'package:material_ui/material_ui.dart';

/// Figma "UI v0" dosyasındaki `Color` koleksiyonu (açık ve koyu mod).
/// Değerler Figma değişkenleriyle birebir aynıdır; değiştirirken ikisini
/// birlikte güncelle.
@immutable
class GameColors extends ThemeExtension<GameColors> {
  const GameColors({
    required this.bg,
    required this.surface,
    required this.surfaceMuted,
    required this.board,
    required this.cell,
    required this.wall,
    required this.stone,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.streak,
  });

  static const light = GameColors(
    bg: Color(0xFFF3F5FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE8ECF5),
    board: Color(0xFFD6DDEB),
    cell: Color(0xFFE8ECF4),
    wall: Color(0xFF3A4166),
    stone: Color(0xFF9AA0AE),
    accent: Color(0xFF4F5BD5),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1C2340),
    textSecondary: Color(0xFF5C6485),
    border: Color(0xFFD3D9E6),
    streak: Color(0xFFF07A3E),
  );

  static const dark = GameColors(
    bg: Color(0xFF11142A),
    surface: Color(0xFF1B1F3B),
    surfaceMuted: Color(0xFF252A4C),
    board: Color(0xFF22284A),
    cell: Color(0xFF2C3258),
    wall: Color(0xFF0B0D1E),
    stone: Color(0xFF6E7488),
    accent: Color(0xFF8A93FF),
    onAccent: Color(0xFF11142A),
    textPrimary: Color(0xFFEEF0FA),
    textSecondary: Color(0xFFA5ABC8),
    border: Color(0xFF343A63),
    streak: Color(0xFFFF9A5C),
  );

  final Color bg;
  final Color surface;
  final Color surfaceMuted;
  final Color board;
  final Color cell;
  final Color wall;
  final Color stone;
  final Color accent;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color streak;

  static GameColors of(BuildContext context) =>
      Theme.of(context).extension<GameColors>()!;

  @override
  GameColors copyWith() => this;

  @override
  GameColors lerp(GameColors? other, double t) => t < 0.5 ? this : other!;
}

/// Figma `Tile` koleksiyonu. Değer büyüdükçe soğuk renklerden sıcak renklere
/// geçer (GDD 04 §1). 8192'den büyükler 8192'nin rengini kullanır.
abstract final class TileColors {
  static const Map<int, Color> _fill = {
    2: Color(0xFFDCE9FF),
    4: Color(0xFFBEDCF6),
    8: Color(0xFF9DD5E4),
    16: Color(0xFF7DCDC2),
    32: Color(0xFF6CC59B),
    64: Color(0xFFA5D667),
    128: Color(0xFFF1D35A),
    256: Color(0xFFF6B24B),
    512: Color(0xFFF38A58),
    1024: Color(0xFFEC6A7A),
    2048: Color(0xFFD45AA6),
    4096: Color(0xFFA15DD4),
    8192: Color(0xFF6B5BDF),
  };

  static const textDark = Color(0xFF1C2340);
  static const textLight = Color(0xFFFFFFFF);

  /// Joker zemini: sayı paletindeki hiçbir renge benzemeyen geçiş (GDD 04 §1).
  static const joker = [
    Color(0xFFFF6FAE),
    Color(0xFFFFA45C),
    Color(0xFFF7DD5E),
    Color(0xFF7EDDB0),
    Color(0xFF6FA8FF),
  ];

  static Color fill(int value) => _fill[value] ?? _fill[8192]!;

  static Color text(int value) => value >= 1024 ? textLight : textDark;
}
