import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';

class ApiClient {
  /// Token JWT activo en memoria para autenticar todas las peticiones protegidas
  /// y evitar acceso sin autorización (anti-bypass).
  static String? activeJwtToken;

  static Map<String, String> _buildAuthHeaders(String? explicitToken) {
    final tokenToUse = explicitToken ?? activeJwtToken;
    return <String, String>{
      'Content-Type': 'application/json',
      if (tokenToUse != null && tokenToUse.isNotEmpty)
        'Authorization': 'Bearer $tokenToUse',
    };
  }

  /// Intenta ejecutar la petición HTTP; si falla por conexión y está en Android,
  /// prueba automáticamente la URL alternativa (Dispositivo Físico LAN <-> Emulador 10.0.2.2)
  /// para que funcione sin fricción tanto en celular físico como en emulador.
  static Future<http.Response> _sendWithFallback(
    String url,
    Future<http.Response> Function(Uri uri) requestFn,
  ) async {
    try {
      return await requestFn(Uri.parse(url))
          .timeout(const Duration(seconds: 7));
    } catch (firstError) {
      final currentBase = ApiConstants.baseUrl;
      final altBase =
          ApiConstants.connectionModeNotifier.value ==
                  ApiConnectionMode.physicalDeviceLan
              ? ApiConstants.emulatorOrLocalBaseUrl
              : ApiConstants.physicalDeviceBaseUrl;

      if (url.startsWith(currentBase) && currentBase != altBase) {
        final fallbackUrl = url.replaceFirst(currentBase, altBase);
        try {
          final fallbackResp = await requestFn(Uri.parse(fallbackUrl))
              .timeout(const Duration(seconds: 6));
          // Si la URL alternativa respondió con éxito, actualiza el modo activo automáticamente
          final nextMode =
              ApiConstants.connectionModeNotifier.value ==
                      ApiConnectionMode.physicalDeviceLan
                  ? ApiConnectionMode.emulatorOrLocal
                  : ApiConnectionMode.physicalDeviceLan;
          await ApiConstants.setConnectionConfig(mode: nextMode);
          return fallbackResp;
        } catch (_) {
          throw firstError;
        }
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> get(
    String url, {
    String? token,
  }) async {
    final headers = _buildAuthHeaders(token);

    final response = await _sendWithFallback(
      url,
      (uri) => http.get(uri, headers: headers),
    );

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else {
      throw Exception(
        decoded['message'] ?? 'Error en la petición (${response.statusCode})',
      );
    }
  }

  static Future<Map<String, dynamic>> post(
    String url, {
    required Map<String, dynamic> body,
    String? token,
  }) async {
    final headers = _buildAuthHeaders(token);

    final encodedBody = jsonEncode(body);
    final response = await _sendWithFallback(
      url,
      (uri) => http.post(uri, headers: headers, body: encodedBody),
    );

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else {
      throw Exception(
        decoded['message'] ?? 'Error en la petición (${response.statusCode})',
      );
    }
  }

  static Future<Map<String, dynamic>> patch(
    String url, {
    required Map<String, dynamic> body,
    String? token,
  }) async {
    final headers = _buildAuthHeaders(token);

    final encodedBody = jsonEncode(body);
    final response = await _sendWithFallback(
      url,
      (uri) => http.patch(uri, headers: headers, body: encodedBody),
    );

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else {
      throw Exception(
        decoded['message'] ?? 'Error en la petición (${response.statusCode})',
      );
    }
  }

  static Future<Map<String, dynamic>> put(
    String url, {
    required Map<String, dynamic> body,
    String? token,
  }) async {
    final headers = _buildAuthHeaders(token);

    final encodedBody = jsonEncode(body);
    final response = await _sendWithFallback(
      url,
      (uri) => http.put(uri, headers: headers, body: encodedBody),
    );

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else {
      throw Exception(
        decoded['message'] ?? 'Error en la petición (${response.statusCode})',
      );
    }
  }

  static Future<Map<String, dynamic>> delete(
    String url, {
    String? token,
  }) async {
    final headers = _buildAuthHeaders(token);

    final response = await _sendWithFallback(
      url,
      (uri) => http.delete(uri, headers: headers),
    );

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else {
      throw Exception(
        decoded['message'] ?? 'Error en la petición (${response.statusCode})',
      );
    }
  }
}
