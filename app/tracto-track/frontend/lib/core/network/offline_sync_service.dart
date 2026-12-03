import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';
import 'api_client.dart';
import '../../data/models/expense_model.dart';

/// Sprint 4 & Sprint 5:
/// - Almacenamiento local embebido en el dispositivo para gastos capturados sin red (Modo Avión / Offline).
/// - Servicio en segundo plano que detecta reconexión a internet y sincroniza por lotes (Batch Sync)
///   con manejo de reintentos y cambio de bandera de "pendiente de sincronización" a "sincronizado".
///
/// Patrones de diseño implementados en esta clase:
/// - **P1 — Singleton**: constructor privado `_internal()` + instancia única global [instance].
/// - **P2 — Observer**: sujetos reactivos [isOnlineNotifier] y [pendingCountNotifier]
///   (`ValueNotifier`) observados por la interfaz mediante `ValueListenableBuilder`.
class OfflineSyncService {
  OfflineSyncService._internal();
  static final OfflineSyncService instance = OfflineSyncService._internal();

  static const String _pendingQueueKey =
      'tracto_track_offline_pending_expenses_v1';

  final ValueNotifier<bool> isOnlineNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<int> pendingCountNotifier = ValueNotifier<int>(0);

  /// Permite simular "Modo Avión" desde la interfaz para pruebas de Sprint 4,
  /// además de detectar caídas reales de red.
  bool _simulatedOfflineMode = false;
  bool get isSimulatedOffline => _simulatedOfflineMode;

  Timer? _backgroundMonitorTimer;
  bool _isSyncing = false;
  final List<Map<String, dynamic>> _memoryFallbackQueue = [];

  void startBackgroundSyncMonitor() {
    if (_backgroundMonitorTimer != null) return;
    _refreshPendingCount();
    _backgroundMonitorTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => checkConnectionAndSyncPending(),
    );
  }

  void stopBackgroundSyncMonitor() {
    _backgroundMonitorTimer?.cancel();
    _backgroundMonitorTimer = null;
  }

  Future<void> toggleSimulatedOfflineMode(bool offline) async {
    _simulatedOfflineMode = offline;
    isOnlineNotifier.value = !offline;
    if (!offline) {
      await checkConnectionAndSyncPending();
    }
  }

  Future<List<Map<String, dynamic>>> getPendingRawRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_pendingQueueKey);
      if (rawJson == null || rawJson.isEmpty) {
        return List<Map<String, dynamic>>.from(_memoryFallbackQueue);
      }
      final decoded = jsonDecode(rawJson) as List;
      return decoded
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return List<Map<String, dynamic>>.from(_memoryFallbackQueue);
    }
  }

  Future<List<ExpenseItem>> getPendingExpensesForDriver(
    String choferUsername,
  ) async {
    final records = await getPendingRawRecords();
    return records
        .where(
          (r) =>
              (r['choferUsername'] ?? '')
                  .toString()
                  .toLowerCase() ==
              choferUsername.toLowerCase(),
        )
        .map(
          (r) => ExpenseItem.fromJson({
            ...r,
            'sincronizado': false,
          }),
        )
        .toList();
  }

  Future<void> _savePendingRawRecords(
    List<Map<String, dynamic>> records,
  ) async {
    _memoryFallbackQueue
      ..clear()
      ..addAll(records);
    pendingCountNotifier.value = records.length;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingQueueKey, jsonEncode(records));
    } catch (_) {}
  }

  Future<void> _refreshPendingCount() async {
    final list = await getPendingRawRecords();
    pendingCountNotifier.value = list.length;
  }

  /// Guarda un gasto localmente en la base de datos embebida cuando no hay conexión
  /// con la bandera `sincronizado: false` ("PENDIENTE DE SINCRONIZACIÓN").
  Future<ExpenseItem> enqueueOfflineExpense({
    required String tripFolio,
    required String choferUsername,
    required String choferNombre,
    required String unidadPlaca,
    required String tipo,
    required double monto,
    required int odometro,
    required String proveedor,
    String evidenciaBase64 = '',
    required int tamanoOriginalKb,
    required int tamanoComprimidoKb,
  }) async {
    final currentQueue = await getPendingRawRecords();
    final now = DateTime.now();
    final hora =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final localCode =
        '#TT-LOCAL-${(currentQueue.length + 1).toString().padLeft(2, '0')}';

    final record = <String, dynamic>{
      'id': 'offline_${now.millisecondsSinceEpoch}',
      'codigoTicket': localCode,
      'tripFolio': tripFolio,
      'choferUsername': choferUsername,
      'choferNombre': choferNombre,
      'unidadPlaca': unidadPlaca,
      'tipo': tipo,
      'monto': monto,
      'odometro': odometro,
      'proveedor': proveedor,
      'hora': hora,
      'evidenciaBase64': evidenciaBase64,
      'tamanoOriginalKb': tamanoOriginalKb,
      'tamanoComprimidoKb': tamanoComprimidoKb,
      'sincronizado': false,
      'estadoAuditoria': 'pendiente',
    };

    currentQueue.insert(0, record);
    await _savePendingRawRecords(currentQueue);

    return ExpenseItem.fromJson(record);
  }

  /// Detecta reconexión con el servidor y envía por lotes (Batch Sync) todos los
  /// gastos pendientes, actualizando su estado a `sincronizado: true`.
  Future<int> checkConnectionAndSyncPending() async {
    if (_simulatedOfflineMode || _isSyncing) return 0;

    _isSyncing = true;
    try {
      await ApiClient.get(ApiConstants.healthEndpoint);
      isOnlineNotifier.value = true;

      final pending = await getPendingRawRecords();
      if (pending.isEmpty) {
        return 0;
      }

      // Envío por lotes (Sprint 5)
      await ApiClient.post(
        ApiConstants.batchSyncExpensesEndpoint,
        body: {'records': pending.reversed.toList()},
      );

      // Limpiar cola local tras confirmación del servidor
      await _savePendingRawRecords([]);
      return pending.length;
    } catch (_) {
      isOnlineNotifier.value = false;
      return 0;
    } finally {
      _isSyncing = false;
    }
  }
}
