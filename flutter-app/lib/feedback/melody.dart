import 'dart:math';

/// Çalınacak bir nota: hamleden [at] sonra, [midi] perdesinde.
typedef MelodyNote = ({Duration at, int midi});

/// Müziğin kademesi. Oyunun ilerleyişine (hamle bütçesi ya da süre) bağlı.
enum MusicTier { calm, lively, climax, finale }

/// Oynadıkça kendiliğinden çalan ezgi (GDD 04 §4).
///
/// Arkada bir akor ilerleyişi döner (I – vi – IV – V). Her birleşme o anki
/// akorun bir sesini çalar; hangi nota gelirse gelsin uyumlu olur.
///
/// Müzik oyun ilerledikçe heyecanlanır ([MusicTier]):
///  * sakin (ilk %40): akor 4 hamlede bir değişir, birleşme başına bir nota;
///  * canlı (%40–75): akor 2 hamlede bir, birleşmede bir nota fazla, biraz
///    daha tiz;
///  * coşku (%75'ten sonra): ton bir basamak yukarı çıkar, iki nota fazla;
///  * son düzlük (son 3 hamle ya da son 10 sn): gerilim akoru (V) sabit,
///    oyun bitince [ending] ana akora çözülür.
///
/// Kare değeri notanın yüksekliğini belirler (büyük kare tiz); bir önceki
/// notadan küçük adımla yürüyen notalar ağır basar. Oyunda 128 ve 1024'e
/// ilk ulaşıldığında kısa bir kutlama arpeji çalar.
///
/// Notalar Do'ya göre hesaplanır, sonra [transpose] kadar kaydırılır
/// (müzik La majörde başlar). Saf Dart; ses çalmaz.
class Melody {
  Melody({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Do'ya göre kullanılan aralık ve kaydırma. `tools/sfx/synth_merge.py`
  /// bankayı aynı kuralla üretir.
  static const refLow = 55;
  static const refHigh = 86;
  static const transpose = -3;

  /// Coşku kademesinde ton bu kadar yukarı çıkar.
  static const climaxKey = 2;

  /// Do majör ∪ Re majör perde sınıfları (iki tonun bütün akor sesleri).
  static const _classes = {0, 1, 2, 4, 5, 6, 7, 9, 11};

  /// Bankadaki notalar (gerçek MIDI).
  static final List<int> bank = [
    for (var m = refLow; m <= refHigh; m++)
      if (_classes.contains(m % 12)) m + transpose,
  ];

  /// I – vi – IV – V (Do'ya göre perde sınıfları).
  static const chords = [
    {0, 4, 7},
    {9, 0, 4},
    {5, 9, 0},
    {7, 11, 2},
  ];

  static const maxNotes = 5;

  int _chord = 0;
  int _sinceChange = 0;
  int _prev = 67;
  int _best = 0;
  MusicTier _tier = MusicTier.calm;

  MusicTier get tier => _tier;

  /// Yeni oyun: ezgi baştan.
  void reset() {
    _chord = 0;
    _sinceChange = 0;
    _prev = 67;
    _best = 0;
    _tier = MusicTier.calm;
  }

  static MusicTier tierFor(double progress, {required bool finale}) {
    if (finale) return MusicTier.finale;
    if (progress < 0.4) return MusicTier.calm;
    if (progress < 0.75) return MusicTier.lively;
    return MusicTier.climax;
  }

  int get _key =>
      _tier == MusicTier.climax || _tier == MusicTier.finale ? climaxKey : 0;

  Set<int> get _currentChord =>
      _tier == MusicTier.finale ? chords[3] : chords[_chord % chords.length];

  /// Akorun sesleri (Do'ya göre, şu anki tonda, pesten tize).
  List<int> _tones(Set<int> chord) {
    final classes = {for (final c in chord) (c + _key) % 12};
    return [
      for (var m = refLow; m <= refHigh; m++)
        if (classes.contains(m % 12)) m,
    ];
  }

  /// Şu anki akorun sesleri (gerçek MIDI).
  List<int> get chordTones => [
    for (final m in _tones(_currentChord)) m + transpose,
  ];

  /// Geçerli bir hamle. [values]: hamledeki birleşmelerin kare değerleri
  /// (boş olabilir). [progress]: oyunun ne kadarı geçti (0–1); [finale]:
  /// son düzlük. Birleşmesiz hamle de akoru ilerletir.
  List<MelodyNote> onMove(
    List<int> values, {
    required double progress,
    required bool finale,
  }) {
    _tier = tierFor(progress, finale: finale);
    final out = <MelodyNote>[];
    final tones = _tones(_currentChord);
    final ms = switch (_tier) {
      MusicTier.calm => 90,
      MusicTier.lively => 70,
      _ => 65,
    };

    if (values.isNotEmpty) {
      final sorted = [...values]..sort();
      final lift = switch (_tier) {
        MusicTier.calm => 0,
        MusicTier.lively => 3,
        _ => 5,
      };
      final extra = switch (_tier) {
        MusicTier.calm => 0,
        MusicTier.lively => 1,
        _ => 2,
      };
      final first = _pick(sorted.first, tones, lift);
      final i = tones.indexOf(first);
      final count = min(min(sorted.length, 4) + extra, maxNotes);
      for (var j = 0; j < count; j++) {
        out.add((
          at: Duration(milliseconds: ms * j),
          midi: tones[min(i + j, tones.length - 1)] + transpose,
        ));
      }
      _prev = out.last.midi - transpose;

      // 128 ve 1024'e ilk ulaşma: akorda yukarı kısa kutlama arpeji.
      final top = sorted.last;
      final milestone = [128, 1024].any((m) => top >= m && _best < m);
      _best = max(_best, top);
      if (milestone) {
        final start = out.length * 70 + 50;
        final up = tones.where((m) => m >= _prev).take(4).toList();
        final arp = up.isEmpty ? tones.sublist(tones.length - 4) : up;
        for (var j = 0; j < arp.length; j++) {
          out.add((
            at: Duration(milliseconds: start + 60 * j),
            midi: arp[j] + transpose,
          ));
        }
      }
    }

    _sinceChange++;
    final perChord = _tier == MusicTier.calm ? 4 : 2;
    if (_sinceChange >= perChord) {
      _sinceChange = 0;
      _chord++;
    }
    return out;
  }

  /// Oyun sonu: ana akora (I) çözülen kısa arpej ve bir oktav üstü.
  List<MelodyNote> ending() {
    final tones = _tones(chords[0]);
    final up = tones.where((m) => m >= 60).take(4).toList();
    final top = up.first + 12 <= refHigh ? up.first + 12 : up.last;
    return [
      for (var j = 0; j < up.length; j++)
        (at: Duration(milliseconds: 120 * j), midi: up[j] + transpose),
      (at: const Duration(milliseconds: 500), midi: top + transpose),
    ];
  }

  int _pick(int value, List<int> tones, int lift) {
    // 4 en pes, 2048 ve üstü en tiz (oyunlar çoğu zaman 2048 civarında biter).
    final exp = (log(value) / ln2).clamp(2.0, 11.0);
    final target = refLow + (refHigh - 2 - refLow) * (exp - 2) / 9 + lift;
    final near = [...tones]
      ..sort((a, b) => (a - target).abs().compareTo((b - target).abs()));
    var best = near.first;
    var bestScore = double.negativeInfinity;
    for (final m in near.take(4)) {
      final score =
          _motion((m - _prev).abs()) +
          0.8 / (1 + (m - target).abs()) +
          0.35 * _random.nextDouble();
      if (score > bestScore) {
        bestScore = score;
        best = m;
      }
    }
    return best;
  }

  /// Önceki notadan [d] yarım ses uzaklığın çekiciliği. Ezgi en çok küçük
  /// adımlarla (1–5 yarım ses) yürür; aynı notanın tekrarı ve büyük
  /// sıçramalar daha seyrek olur.
  static double _motion(int d) {
    if (d == 0) return 0.3;
    if (d <= 5) return 1.0 - 0.08 * (d - 1);
    return 0.5 / (d - 4);
  }
}
