/// Deterministik rastgele sayı üreteci: Mulberry32 (GDD 01 §7.1).
///
/// `dart:math`'taki `Random` kullanılmaz, çünkü algoritması platformlar ve
/// sürümler arasında garanti edilmez. Burada her işlem 32 bit ile sınırlanır.
/// Böylece telefon, sunucu ve (ileride) web aynı sayı dizisini üretir.
library;

const int _mask32 = 0xFFFFFFFF;

/// Konum akışının (P) başlangıç durumunu bulmak için seed ile XOR'lanan sabit.
const int positionStreamSalt = 0x9E3779B9;

/// Bulmaca kurulumu (duvar/taş yerleri, karışık gün kuralları) için akış sabiti.
const int setupStreamSalt = 0x85EBCA6B;

class Mulberry32 {
  Mulberry32(int seed) : _state = seed & _mask32;

  int _state;

  /// Üretecin iç durumu. Oyun durumunu kopyalamak ve saklamak için yeterlidir.
  int get state => _state;

  /// Sıradaki 32 bitlik işaretsiz sayı (0 … 2^32-1).
  int next() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var z = _state;
    z = imul32(z ^ (z >>> 15), z | 1);
    z = z ^ ((z + imul32(z ^ (z >>> 7), z | 61)) & _mask32);
    return (z ^ (z >>> 14)) & _mask32;
  }
}

/// JavaScript'teki `Math.imul` karşılığı: iki 32 bitlik sayının çarpımının
/// alt 32 biti.
///
/// Sayılar 16 bitlik yarılara bölünerek çarpılır. Böylece ara sonuçlar hiçbir
/// platformda 2^53'ü aşmaz ve Dart'ın JS hedefinde de sonuç aynı kalır.
int imul32(int a, int b) {
  final aHi = (a >>> 16) & 0xFFFF;
  final aLo = a & 0xFFFF;
  final bHi = (b >>> 16) & 0xFFFF;
  final bLo = b & 0xFFFF;
  final low = aLo * bLo;
  final mid = ((aHi * bLo + aLo * bHi) & 0xFFFF) << 16;
  return (low + mid) & _mask32;
}
