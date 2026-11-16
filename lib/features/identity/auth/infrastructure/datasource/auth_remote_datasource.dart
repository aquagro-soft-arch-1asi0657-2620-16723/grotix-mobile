import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../../../common/config/env.dart';
import '../../domain/entities/auth_session.dart';
import '../model/user_model.dart';

class AuthRemoteDatasource {
  static const String _base = Env.apiBase;
  static const String _baseUrl = '$_base/api/v1';

  final http.Client _client;
  AuthRemoteDatasource({http.Client? client})
      : _client = client ?? http.Client();

  Map<String, String> _headers({String? token}) => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  // ── Sign in ──────────────────────────────────────────────────────────────

  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$_baseUrl/auth/sign-in');
    print('🔵 [AUTH][signIn] URL: $url');
    print('🔵 [AUTH][signIn] Body: ${jsonEncode({'email': email, 'password': '***'})}');

    try {
      final response = await _client
          .post(
        url,
        headers: _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      )
          .timeout(const Duration(seconds: 15));

      print('🟢 [AUTH][signIn] Status: ${response.statusCode}');
      print('🟢 [AUTH][signIn] Body: ${response.body}');

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['success'] == true) {
        return AuthSession(
          token: data['token'] as String,
          identityId: data['identityId'] as int,
          email: data['email'] as String,
        );
      }

      // 401 u otro error — el backend devuelve success: false con mensaje
      final message = data['message'] as String? ?? 'Invalid credentials';
      throw AuthException(message);
    } catch (e, st) {
      print('🔴 [AUTH][signIn] EXCEPCIÓN: $e');
      print('🔴 [AUTH][signIn] Stack: $st');
      rethrow;
    }
  }

  // ── Register ─────────────────────────────────────────────────────────────

  Future<void> register({
    required String email,
    required String password,
    required String inviteToken,
  }) async {
    final url = Uri.parse('$_baseUrl/auth/register');
    print('🔵 [AUTH][register] URL: $url');

    try {
      final response = await _client
          .post(
        url,
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
          'inviteToken': inviteToken,
        }),
      )
          .timeout(const Duration(seconds: 15));

      print('🟢 [AUTH][register] Status: ${response.statusCode}');
      print('🟢 [AUTH][register] Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }

      final body = response.body.trim();
      if (body.isEmpty) {
        throw AuthException('Server error (Status ${response.statusCode})');
      }

      final data = jsonDecode(body) as Map<String, dynamic>;
      throw AuthException(data['message'] as String? ?? 'Registration failed');
    } catch (e, st) {
      print('🔴 [AUTH][register] EXCEPCIÓN: $e');
      print('🔴 [AUTH][register] Stack: $st');
      rethrow;
    }
  }

  // ── Sign out ─────────────────────────────────────────────────────────────

  Future<void> signOut(String token) async {
    final url = Uri.parse('$_baseUrl/auth/sign-out');
    print('🔵 [AUTH][signOut] URL: $url');

    try {
      final response = await _client
          .post(url, headers: _headers(token: token))
          .timeout(const Duration(seconds: 15));
      print('🟢 [AUTH][signOut] Status: ${response.statusCode}');
      // 204 o cualquier respuesta — no importa, limpiamos igual
    } catch (e, st) {
      print('🔴 [AUTH][signOut] EXCEPCIÓN (ignorada, se limpia igual): $e');
    }
  }

  // ── GET /profile/me ──────────────────────────────────────────────────────

  Future<UserModel> getMe(String token) async {
    final url = Uri.parse('$_baseUrl/profile/me');
    print('🔵 [AUTH][getMe] URL: $url');

    try {
      final response = await _client
          .get(url, headers: _headers(token: token))
          .timeout(const Duration(seconds: 15));

      print('🟢 [AUTH][getMe] Status: ${response.statusCode}');
      print('🟢 [AUTH][getMe] Body: ${response.body}');

      if (response.statusCode == 200) {
        return UserModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      if (response.statusCode == 401) throw AuthException('Session expired');
      throw AuthException('Failed to load profile: ${response.statusCode}');
    } catch (e, st) {
      print('🔴 [AUTH][getMe] EXCEPCIÓN: $e');
      print('🔴 [AUTH][getMe] Stack: $st');
      rethrow;
    }
  }
}

// ── Excepción de dominio auth ─────────────────────────────────────────────

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}
