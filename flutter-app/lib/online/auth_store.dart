import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Cihazda saklanan kimlik bilgileri (GDD 05 §4.1).
///
/// Kurulum kimliği ilk açılışta üretilir ve hesabın anahtarıdır: token'lar
/// kaybolsa da aynı kimlikle aynı hesaba girilir. Uygulama verisi silinirse
/// (ya da uygulama kaldırılırsa) yeni hesap açılır.
class AuthStore {
  AuthStore(this._prefs);

  final SharedPreferences _prefs;

  static const _installKey = 'auth.installId';
  static const _accessKey = 'auth.access';
  static const _accessExpKey = 'auth.accessExp';
  static const _refreshKey = 'auth.refresh';

  /// Kurulum kimliği; yoksa üretilir (UUID v4 biçiminde, güvenli rastgele).
  String get installId {
    final saved = _prefs.getString(_installKey);
    if (saved != null) return saved;
    final id = _uuid4(Random.secure());
    _prefs.setString(_installKey, id);
    return id;
  }

  String? get accessToken => _prefs.getString(_accessKey);
  String? get refreshToken => _prefs.getString(_refreshKey);

  /// Erişim token'ının biteceği an. Bilinmiyorsa geçmiş sayılır.
  DateTime get accessExpires => DateTime.fromMillisecondsSinceEpoch(
    _prefs.getInt(_accessExpKey) ?? 0,
    isUtc: true,
  );

  Future<void> save({
    required String access,
    required String refresh,
    required DateTime expires,
  }) async {
    await _prefs.setString(_accessKey, access);
    await _prefs.setString(_refreshKey, refresh);
    await _prefs.setInt(_accessExpKey, expires.millisecondsSinceEpoch);
  }

  /// Token'ları siler; kurulum kimliği kalır.
  Future<void> clearTokens() async {
    await _prefs.remove(_accessKey);
    await _prefs.remove(_refreshKey);
    await _prefs.remove(_accessExpKey);
  }

  /// Hesap silindi: kurulum kimliği de gider, sonraki giriş yeni hesap açar.
  Future<void> forget() async {
    await clearTokens();
    await _prefs.remove(_installKey);
  }

  static String _uuid4(Random r) {
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }
}
