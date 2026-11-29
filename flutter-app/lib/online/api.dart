import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'auth_store.dart';

/// Sunucunun adresi. Derlemede değiştirilebilir:
/// `flutter run --dart-define=IKIZLE_API=http://10.0.2.2:8080`
const String apiBaseUrl = String.fromEnvironment(
  'IKIZLE_API',
  defaultValue: 'https://ikizler.gulbyte.com',
);

/// Sunucuya ulaşılamadı (internet yok, sunucu kapalı, zaman aşımı).
class OfflineException implements Exception {
  const OfflineException(this.cause);
  final Object cause;
  @override
  String toString() => 'Çevrimdışı: $cause';
}

/// Sunucu hata döndü.
class ApiException implements Exception {
  const ApiException(this.status, this.body);
  final int status;
  final String body;
  @override
  String toString() => 'API $status: $body';
}

/// Backend istemcisi (GDD 05 §4.2). Token'ları kendisi yönetir: gerekirse
/// yeniler, yenileme olmazsa kurulum kimliğiyle yeniden girer.
class Api {
  Api({
    required this.auth,
    http.Client? client,
    String baseUrl = apiBaseUrl,
    this.language,
    this.country,
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _base = Uri.parse(baseUrl),
       _now = now ?? DateTime.now;

  final AuthStore auth;
  final http.Client _client;
  final Uri _base;
  final DateTime Function() _now;

  /// İlk girişte varsayılan adın dili ve ülke (cihaz bölgesi).
  final String? language;
  final String? country;

  static const _timeout = Duration(seconds: 10);

  /// Devam eden giriş: aynı anda birden çok istek tek giriş yapsın.
  Future<void>? _signingIn;

  Future<Map<String, Object?>> today() async =>
      _json(await _send('GET', '/api/v1/daily/today', authed: false));

  Future<Map<String, Object?>> start(String date) async =>
      _json(await _send('POST', '/api/v1/daily/$date/start'));

  Future<Map<String, Object?>> submit(
    String date,
    String moves, {
    int? durationMs,
  }) async => _json(
    await _send(
      'POST',
      '/api/v1/daily/$date/submit',
      body: {'moves': moves, 'durationMs': ?durationMs},
    ),
  );

  Future<Map<String, Object?>> leaderboard(
    String date, {
    String scope = 'global',
  }) async =>
      _json(await _send('GET', '/api/v1/leaderboard/$date?scope=$scope'));

  Future<Map<String, Object?>> me() async =>
      _json(await _send('GET', '/api/v1/me'));

  /// Hesabı ve sunucudaki bütün verisini siler; cihazdaki kimliği unutur.
  Future<void> deleteAccount() async {
    await _send('DELETE', '/api/v1/me');
    await auth.forget();
  }

  // ------------------------------------------------------------------

  Future<http.Response> _send(
    String method,
    String path, {
    Object? body,
    bool authed = true,
  }) async {
    if (authed) await _ensureToken();
    var res = await _raw(method, path, body: body, authed: authed);
    if (authed && res.statusCode == 401) {
      // Token geçersiz (sunucu anahtarı değişti, hesap silindi...): yeniden
      // gir ve bir kez daha dene.
      await auth.clearTokens();
      await _ensureToken();
      res = await _raw(method, path, body: body, authed: authed);
    }
    if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
    return res;
  }

  Future<http.Response> _raw(
    String method,
    String path, {
    Object? body,
    bool authed = true,
  }) async {
    final req = http.Request(method, _base.resolve(path));
    req.headers['Accept'] = 'application/json';
    if (authed) req.headers['Authorization'] = 'Bearer ${auth.accessToken}';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    try {
      final streamed = await _client.send(req).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on SocketException catch (e) {
      throw OfflineException(e);
    } on TimeoutException catch (e) {
      throw OfflineException(e);
    } on http.ClientException catch (e) {
      throw OfflineException(e);
    }
  }

  Future<void> _ensureToken() {
    final valid =
        auth.accessToken != null &&
        auth.accessExpires.isAfter(
          _now().toUtc().add(const Duration(minutes: 1)),
        );
    if (valid) return Future.value();
    return _signingIn ??= _signIn().whenComplete(() => _signingIn = null);
  }

  Future<void> _signIn() async {
    final refresh = auth.refreshToken;
    if (refresh != null) {
      final res = await _raw(
        'POST',
        '/api/v1/auth/refresh',
        body: {'refreshToken': refresh},
        authed: false,
      );
      if (res.statusCode == 200) return _store(res);
      // Yenileme token'ı geçersiz: kurulum kimliğiyle gir (aynı hesap).
    }
    final res = await _raw(
      'POST',
      '/api/v1/auth/anonymous',
      body: {
        'installId': auth.installId,
        'country': ?country,
        'lang': ?language,
      },
      authed: false,
    );
    if (res.statusCode != 200) throw ApiException(res.statusCode, res.body);
    return _store(res);
  }

  Future<void> _store(http.Response res) {
    final j = _json(res);
    return auth.save(
      access: j['accessToken']! as String,
      refresh: j['refreshToken']! as String,
      expires: _now().toUtc().add(
        Duration(seconds: (j['expiresIn']! as num).toInt()),
      ),
    );
  }

  static Map<String, Object?> _json(http.Response res) =>
      res.body.isEmpty ? {} : jsonDecode(res.body) as Map<String, Object?>;
}
