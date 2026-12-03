import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthResponse {
  final String token;
  final UserModel user;

  const AuthResponse({
    required this.token,
    required this.user,
  });
}

class AuthRepository {
  static const String _tokenKey = 'tracto_track_jwt_token';
  static const String _userKey = 'tracto_track_user_data';

  /// Llama al backend `POST /api/auth/login` con usuario o correo y contraseña.
  Future<AuthResponse> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final data = await ApiClient.post(
      ApiConstants.loginEndpoint,
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
    );

    final token = (data['token'] ?? '').toString();
    final userMap = data['user'] as Map<String, dynamic>;
    final user = UserModel.fromJson(userMap);

    // Registra el JWT en memoria para que todas las peticiones lleven Authorization: Bearer <token>
    ApiClient.activeJwtToken = token;

    // Siempre guarda la sesión para persistencia al cerrar y volver a abrir la app
    try {
      await saveSession(token: token, user: user);
    } catch (_) {}

    return AuthResponse(token: token, user: user);
  }

  /// Recupera la sesión guardada en el dispositivo para no pedir Login cada vez que abre la app.
  Future<UserModel?> getSavedUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      final userRaw = prefs.getString(_userKey);

      if (token == null ||
          token.isEmpty ||
          userRaw == null ||
          userRaw.isEmpty) {
        return null;
      }

      ApiClient.activeJwtToken = token;
      final decoded = jsonDecode(userRaw) as Map<String, dynamic>;
      return UserModel.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession({
    required String token,
    required UserModel user,
  }) async {
    ApiClient.activeJwtToken = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<void> logout() async {
    ApiClient.activeJwtToken = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
    } catch (_) {}
  }
}
