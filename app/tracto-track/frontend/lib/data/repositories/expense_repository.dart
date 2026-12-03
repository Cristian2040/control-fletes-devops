import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/network/offline_sync_service.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  Future<List<ExpenseItem>> fetchExpenses({
    String? choferUsername,
    String? choferNombre,
    String? tripFolio,
    String? estadoAuditoria,
  }) async {
    // Primero intenta sincronizar por lotes cualquier gasto offline pendiente si hay red
    await OfflineSyncService.instance.checkConnectionAndSyncPending();

    final pendingOffline = choferUsername != null
        ? await OfflineSyncService.instance
            .getPendingExpensesForDriver(choferUsername)
        : <ExpenseItem>[];

    if (OfflineSyncService.instance.isSimulatedOffline) {
      throw Exception('Modo sin conexión activo');
    }

    String url = ApiConstants.expensesEndpoint;
    final queryParams = <String, String>{};

    if (choferUsername != null && choferUsername.trim().isNotEmpty) {
      queryParams['choferUsername'] = choferUsername.trim();
    }
    if (choferNombre != null && choferNombre.trim().isNotEmpty) {
      queryParams['choferNombre'] = choferNombre.trim();
    }
    if (tripFolio != null && tripFolio.trim().isNotEmpty) {
      queryParams['tripFolio'] = tripFolio.trim();
    }
    if (estadoAuditoria != null && estadoAuditoria.trim().isNotEmpty) {
      queryParams['estadoAuditoria'] = estadoAuditoria.trim();
    }

    if (queryParams.isNotEmpty) {
      final queryString = queryParams.entries
          .map(
            (e) =>
                '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
          )
          .join('&');
      url = '$url?$queryString';
    }

    final data = await ApiClient.get(url);
    final remoteList = (data['expenses'] as List? ?? [])
        .map((e) => ExpenseItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return [...pendingOffline, ...remoteList];
  }

  /// Sprint 3, Sprint 4 & Sprint 9 (US-09comp):
  /// Si hay conexión, transmite a MongoDB; si está sin red o en Modo Avión,
  /// lo almacena localmente con bandera `sincronizado: false` ("PENDIENTE SYNC").
  Future<ExpenseItem> createExpense({
    String? tripFolio,
    required String choferUsername,
    required String choferNombre,
    required String unidadPlaca,
    required String tipo,
    required double monto,
    required int odometro,
    required String proveedor,
    String evidenciaBase64 = '',
    int tamanoOriginalKb = 1480,
    int tamanoComprimidoKb = 172,
  }) async {
    if (OfflineSyncService.instance.isSimulatedOffline) {
      return OfflineSyncService.instance.enqueueOfflineExpense(
        tripFolio: tripFolio ?? 'FL-901',
        choferUsername: choferUsername,
        choferNombre: choferNombre,
        unidadPlaca: unidadPlaca,
        tipo: tipo,
        monto: monto,
        odometro: odometro,
        proveedor: proveedor,
        evidenciaBase64: evidenciaBase64,
        tamanoOriginalKb: tamanoOriginalKb,
        tamanoComprimidoKb: tamanoComprimidoKb,
      );
    }

    try {
      final data = await ApiClient.post(
        ApiConstants.expensesEndpoint,
        body: {
          'tripFolio': ?tripFolio,
          'choferUsername': choferUsername,
          'choferNombre': choferNombre,
          'unidadPlaca': unidadPlaca,
          'tipo': tipo,
          'monto': monto,
          'odometro': odometro,
          'proveedor': proveedor,
          'evidenciaBase64': evidenciaBase64,
          'tamanoOriginalKb': tamanoOriginalKb,
          'tamanoComprimidoKb': tamanoComprimidoKb,
        },
      );

      OfflineSyncService.instance.isOnlineNotifier.value = true;
      return ExpenseItem.fromJson(data['expense'] as Map<String, dynamic>);
    } catch (e) {
      final errMsg = e.toString();
      // Si el servidor rechazó el comprobante por validación (monto incoherente, archivo que no es imagen, etc.),
      // no guardarlo en la cola offline sino mostrar el error de seguridad inmediatamente.
      if (errMsg.contains('Monto incoherente') ||
          errMsg.contains('Archivo') ||
          errMsg.contains('No se permiten') ||
          errMsg.contains('inválido') ||
          errMsg.contains('lectura del odómetro') ||
          errMsg.contains('Token')) {
        rethrow;
      }

      // Fallback automático a almacenamiento local offline solo si falló la conexión de red (Sprint 4)
      OfflineSyncService.instance.isOnlineNotifier.value = false;
      return OfflineSyncService.instance.enqueueOfflineExpense(
        tripFolio: tripFolio ?? 'FL-901',
        choferUsername: choferUsername,
        choferNombre: choferNombre,
        unidadPlaca: unidadPlaca,
        tipo: tipo,
        monto: monto,
        odometro: odometro,
        proveedor: proveedor,
        evidenciaBase64: evidenciaBase64,
        tamanoOriginalKb: tamanoOriginalKb,
        tamanoComprimidoKb: tamanoComprimidoKb,
      );
    }
  }

  Future<ExpenseItem> updateAuditStatus({
    required String expenseId,
    required String estadoAuditoria, // 'aprobado' | 'rechazado' | 'pendiente'
  }) async {
    final data = await ApiClient.patch(
      '${ApiConstants.expensesEndpoint}/$expenseId/audit',
      body: {
        'estadoAuditoria': estadoAuditoria,
      },
    );
    return ExpenseItem.fromJson(data['expense'] as Map<String, dynamic>);
  }
}
