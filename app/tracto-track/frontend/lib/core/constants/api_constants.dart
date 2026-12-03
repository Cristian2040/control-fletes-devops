import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Modos de conexión disponibles para alternar entre Emulador y Dispositivo Físico en la misma red Wi-Fi.
enum ApiConnectionMode {
  /// Modo actual por defecto:
  /// - En Android Emulator usa `http://10.0.2.2:3000/api`
  /// - En Web / Windows / iOS Simulator usa `http://localhost:3000/api`
  emulatorOrLocal,

  /// Modo para Dispositivo Físico conectado a la misma red local (Wi-Fi / LAN):
  /// - Usa `http://<IP_LOCAL_DE_TU_PC>:3000/api` (por defecto `192.168.0.102`)
  physicalDeviceLan,
}

class ApiConstants {
  // ==========================================================================
  // CONFIGURACIÓN RÁPIDA EN CÓDIGO (PUEDES CAMBIARLA AQUÍ O DESDE LA APP)
  // ==========================================================================

  /// Cambia a `true` si quieres que arranque directamente en modo Dispositivo Físico,
  /// o déjalo en `false` para que arranque en Emulador/Local (también puedes cambiarlo
  /// en vivo desde el botón de red en la pantalla de Login).
  static const bool usePhysicalDeviceByDefault = false;

  /// IP local de tu computadora en la red Wi-Fi (detectada actualmente: `192.168.0.102`).
  /// Si tu router cambia la IP de tu PC, puedes actualizarla aquí o escribirla desde la app.
  static const String defaultLanIp = '192.168.0.102';

  static const int backendPort = 3000;

  // ==========================================================================
  // ESTADO DINÁMICO (PERMITE CAMBIAR ENTRE EMULADOR Y CELULAR FÍSICO EN VIVO)
  // ==========================================================================
  static const String _prefModeKey = 'tracto_track_api_mode';
  static const String _prefLanIpKey = 'tracto_track_lan_ip';

  static final ValueNotifier<ApiConnectionMode> connectionModeNotifier =
      ValueNotifier<ApiConnectionMode>(
    usePhysicalDeviceByDefault
        ? ApiConnectionMode.physicalDeviceLan
        : ApiConnectionMode.emulatorOrLocal,
  );

  static final ValueNotifier<String> lanIpNotifier =
      ValueNotifier<String>(defaultLanIp);

  /// Carga la preferencia guardada si el usuario la cambió desde la interfaz.
  static Future<void> loadSavedConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_prefModeKey);
      final savedIp = prefs.getString(_prefLanIpKey);

      if (savedIp != null && savedIp.trim().isNotEmpty) {
        lanIpNotifier.value = savedIp.trim();
      }
      if (savedMode == 'physical') {
        connectionModeNotifier.value = ApiConnectionMode.physicalDeviceLan;
      } else if (savedMode == 'emulator') {
        connectionModeNotifier.value = ApiConnectionMode.emulatorOrLocal;
      }
    } catch (_) {}
  }

  /// Permite alternar entre Emulador/Local y Dispositivo Físico (LAN) y guardar la IP.
  static Future<void> setConnectionConfig({
    required ApiConnectionMode mode,
    String? customLanIp,
  }) async {
    connectionModeNotifier.value = mode;
    if (customLanIp != null && customLanIp.trim().isNotEmpty) {
      lanIpNotifier.value = customLanIp.trim();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefModeKey,
        mode == ApiConnectionMode.physicalDeviceLan ? 'physical' : 'emulator',
      );
      await prefs.setString(_prefLanIpKey, lanIpNotifier.value);
    } catch (_) {}
  }

  /// URL para Emulador Android (`10.0.2.2`) o Localhost (`localhost`).
  static String get emulatorOrLocalBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:$backendPort/api';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:$backendPort/api';
      }
    } catch (_) {}
    return 'http://localhost:$backendPort/api';
  }

  /// URL para Dispositivo Físico conectado a la misma red Wi-Fi (`http://192.168.0.102:3000/api`).
  static String get physicalDeviceBaseUrl {
    final cleanIp = lanIpNotifier.value.trim().isEmpty
        ? defaultLanIp
        : lanIpNotifier.value.trim();
    return 'http://$cleanIp:$backendPort/api';
  }

  /// URL activa según el modo seleccionado.
  static String get baseUrl {
    if (connectionModeNotifier.value == ApiConnectionMode.physicalDeviceLan) {
      return physicalDeviceBaseUrl;
    }
    return emulatorOrLocalBaseUrl;
  }

  static String get currentModeShortLabel {
    if (connectionModeNotifier.value == ApiConnectionMode.physicalDeviceLan) {
      return 'Dispositivo Físico (${lanIpNotifier.value})';
    }
    return 'Emulador / Local';
  }

  // Endpoints de Autenticación
  static String get loginEndpoint => '$baseUrl/auth/login';
  static String get meEndpoint => '$baseUrl/auth/me';

  // Endpoints de Catálogos Operativos (RF-05)
  static String get catalogsEndpoint => '$baseUrl/catalogs';
  static String get trucksEndpoint => '$baseUrl/catalogs/trucks';
  static String get driversEndpoint => '$baseUrl/catalogs/drivers';
  static String get clientsEndpoint => '$baseUrl/catalogs/clients';
  static String get ratesEndpoint => '$baseUrl/catalogs/rates';

  // Endpoints de Viajes, Liquidaciones y Reportes Consolidados (Sprint 10)
  static String get tripsEndpoint => '$baseUrl/trips';
  static String get consolidatedReportEndpoint =>
      '$baseUrl/trips/reports/consolidated';

  // Endpoints de Gastos / Comprobantes en Ruta (RF-02)
  static String get expensesEndpoint => '$baseUrl/expenses';
  static String get batchSyncExpensesEndpoint => '$baseUrl/expenses/batch-sync';
  static String get healthEndpoint => '$baseUrl/health';
}
