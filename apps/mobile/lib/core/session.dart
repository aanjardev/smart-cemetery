import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';

final domainApiProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    parseApiUrl(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:3000/api/v1',
      ),
    ),
  ),
);
final authGatewayProvider = Provider<AuthGateway>(
  (ref) => AuthGateway(
    ref.watch(domainApiProvider),
    const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'http://10.0.2.2:54321',
    ),
    const String.fromEnvironment('SUPABASE_ANON_KEY'),
  ),
);
final sessionProvider = AsyncNotifierProvider<SessionController, Session?>(
  SessionController.new,
);

class Session {
  Session({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.profile,
  });
  factory Session.fromJson(Json json) {
    final profile = json['profile'] as Json;
    if (profile['id'] is! String ||
        !['user', 'officer', 'admin'].contains(profile['role']) ||
        json['accessToken'] is! String ||
        (json['accessToken'] as String).isEmpty ||
        json['refreshToken'] is! String ||
        (json['refreshToken'] as String).isEmpty) {
      throw const FormatException('Session tersimpan tidak valid.');
    }
    return Session(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      profile: profile,
    );
  }
  final String accessToken, refreshToken;
  final DateTime expiresAt;
  final Json profile;
  String get ownerId => profile['id'] as String;
  bool get needsRefresh =>
      expiresAt.isBefore(DateTime.now().add(const Duration(seconds: 60)));
  Json toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'profile': profile,
  };
}

class AuthGateway {
  AuthGateway(this.api, String url, this.anonKey) : url = parseApiUrl(url);
  final ApiClient api;
  final Uri url;
  final String anonKey;
  final storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  String get storageKey => 'smart_cemetery.session:${api.baseUrl}|$url';

  Future<Session?> restore() async {
    final raw = await storage.read(key: storageKey);
    if (raw == null) return null;
    try {
      return Session.fromJson(jsonDecode(raw) as Json);
    } catch (_) {
      throw const ApiException(
        'Session tersimpan rusak. Hapus session lewat Keluar, lalu login kembali.',
      );
    }
  }

  Future<void> save(Session session) =>
      storage.write(key: storageKey, value: jsonEncode(session.toJson()));
  Future<void> clear() => storage.delete(key: storageKey);

  Future<Json> _auth(String path, Json body, {String? token}) async {
    if (anonKey.isEmpty) {
      throw const ApiException(
        'Auth lokal belum dikonfigurasi. Jalankan setup Supabase dan sertakan konfigurasi aplikasi.',
      );
    }
    return requestJson(
      url.resolve('auth/v1/$path'),
      method: 'POST',
      body: body,
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer ${token ?? anonKey}',
      },
    );
  }

  void validateCredentials(String email, String password) {
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        password.length < 8 ||
        password.length > 256) {
      throw const ApiException(
        'Email tidak valid atau password harus 8–256 karakter.',
      );
    }
  }

  Future<void> register(String email, String password) async {
    validateCredentials(email, password);
    await _auth('signup', {'email': email, 'password': password});
  }

  Future<Json> login(String email, String password) async {
    validateCredentials(email, password);
    try {
      return await _auth('token?grant_type=password', {
        'email': email,
        'password': password,
      });
    } on ApiException catch (error) {
      if (error.status == 400 || error.status == 401) {
        throw const ApiException(
          'Login gagal. Verifikasi email melalui mail viewer lokal, lalu periksa email/password.',
        );
      }
      rethrow;
    }
  }

  Future<Json> refresh(String refreshToken) =>
      _auth('token?grant_type=refresh_token', {'refresh_token': refreshToken});
  Future<void> logout(String token) async {
    await _auth('logout?scope=local', {}, token: token);
  }

  Future<Json> profile(String token) async =>
      (await api.authorized('me', token))['data'] as Json;

  Session tokens(Json json, Json profile) {
    final seconds = json['expires_in'];
    if (json['access_token'] is! String ||
        json['refresh_token'] is! String ||
        seconds is! int ||
        seconds <= 0) {
      throw const ApiException('Respons session tidak valid.');
    }
    return Session.fromJson({
      'accessToken': json['access_token'],
      'refreshToken': json['refresh_token'],
      'expiresAt': DateTime.now()
          .add(Duration(seconds: seconds))
          .toUtc()
          .toIso8601String(),
      'profile': profile,
    });
  }
}

class SessionController extends AsyncNotifier<Session?> {
  int _generation = 0;
  Future<String>? _refreshing;
  Future<void> _storageTask = Future.value();
  AuthGateway get gateway => ref.read(authGatewayProvider);
  @override
  Future<Session?> build() => ref.watch(authGatewayProvider).restore();

  Future<void> _persist(Session? session, int generation) {
    final target = gateway;
    final task = _storageTask.then((_) async {
      if (generation != _generation) return;
      if (session == null) {
        await target.clear();
      } else {
        await target.save(session);
      }
    });
    _storageTask = task.then((_) {}, onError: (Object _) {});
    return task;
  }

  Future<void> login(String email, String password) async {
    final generation = ++_generation;
    _refreshing = null;
    final tokens = await gateway.login(email.trim(), password);
    final profile = await gateway.profile(tokens['access_token'] as String);
    if (generation != _generation) return;
    final session = gateway.tokens(tokens, profile);
    await _persist(session, generation);
    if (generation == _generation) state = AsyncData(session);
  }

  Future<String> accessToken({bool forceRefresh = false}) async {
    final session = state.value;
    if (session == null) {
      throw const ApiException('Login diperlukan.', status: 401);
    }
    if (!forceRefresh && !session.needsRefresh) return session.accessToken;
    if (_refreshing != null) return _refreshing!;
    final generation = _generation;
    final gateway = this.gateway;
    final task = () async {
      final tokens = await gateway.refresh(session.refreshToken);
      if (generation != _generation) {
        throw const ApiException('Akun sudah berubah.', status: 401);
      }
      final renewed = gateway.tokens(tokens, session.profile);
      await _persist(renewed, generation);
      if (generation != _generation) {
        throw const ApiException('Session sudah ditutup.', status: 401);
      }
      state = AsyncData(renewed);
      return renewed.accessToken;
    }();
    _refreshing = task;
    try {
      return await task;
    } finally {
      if (_refreshing == task) _refreshing = null;
    }
  }

  Future<void> reloadProfile() async {
    final generation = _generation;
    final token = await accessToken();
    final profile = await gateway.profile(token);
    final current = state.value;
    if (generation != _generation || current == null) return;
    final next = Session(
      accessToken: current.accessToken,
      refreshToken: current.refreshToken,
      expiresAt: current.expiresAt,
      profile: profile,
    );
    await _persist(next, generation);
    if (generation == _generation) state = AsyncData(next);
  }

  Future<void> logout() async {
    final token = state.value?.accessToken;
    _generation++;
    _refreshing = null;
    await _persist(null, _generation);
    state = const AsyncData(null);
    if (token != null) {
      try {
        await gateway.logout(token);
      } on ApiException {
        throw const ApiException(
          'Session perangkat sudah dihapus. Server tidak terhubung; pencabutan refresh token belum terkonfirmasi.',
        );
      }
    }
  }

  Future<Json> request(String path, {String method = 'GET', Json? body}) async {
    final generation = _generation;
    var token = await accessToken();
    if (generation != _generation) {
      throw const ApiException('Akun sudah berubah.', status: 401);
    }
    try {
      final result = await gateway.api.authorized(
        path,
        token,
        method: method,
        body: body,
      );
      if (generation != _generation) {
        throw const ApiException('Akun sudah berubah.', status: 401);
      }
      return result;
    } on ApiException catch (error) {
      if (error.status != 401 || generation != _generation) rethrow;
      token = await accessToken(forceRefresh: true);
      if (generation != _generation) {
        throw const ApiException('Akun sudah berubah.', status: 401);
      }
      final result = await gateway.api.authorized(
        path,
        token,
        method: method,
        body: body,
      );
      if (generation != _generation) {
        throw const ApiException('Akun sudah berubah.', status: 401);
      }
      return result;
    }
  }
}
