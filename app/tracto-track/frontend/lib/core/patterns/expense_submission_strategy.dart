import '../../data/models/expense_model.dart';
import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../network/offline_sync_service.dart';

/// DTO inmutable con los datos del comprobante de gasto a enviar o encolar.
class ExpenseSubmissionPayload {
  final String? tripFolio;
  final String choferUsername;
  final String choferNombre;
  final String unidadPlaca;
  final String tipo;
  final double monto;
  final int odometro;
  final String proveedor;
  final String evidenciaBase64;
  final int tamanoOriginalKb;
  final int tamanoComprimidoKb;

  const ExpenseSubmissionPayload({
    this.tripFolio,
    required this.choferUsername,
    required this.choferNombre,
    required this.unidadPlaca,
    required this.tipo,
    required this.monto,
    required this.odometro,
    required this.proveedor,
    this.evidenciaBase64 = '',
    this.tamanoOriginalKb = 1480,
    this.tamanoComprimidoKb = 172,
  });

  Map<String, dynamic> toApiBody() {
    return <String, dynamic>{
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
    };
  }
}

/// ============================================================================
/// PATRÓN DE DISEÑO P3 — STRATEGY (ESTRATEGIA)
/// ============================================================================
/// Define la interfaz común para los algoritmos intercambiables de envío y
/// persistencia de comprobantes de gasto en Tracto Track:
///   1. [OnlineExpenseSubmissionStrategy]: envío directo vía REST a MongoDB Atlas.
///   2. [OfflineQueueExpenseSubmissionStrategy]: resguardo local embebido para
///      sincronización por lotes (Batch Sync) cuando se recupere la red.
abstract class ExpenseSubmissionStrategy {
  String get strategyName;
  Future<ExpenseItem> execute(ExpenseSubmissionPayload payload);
}

/// Estrategia concreta 1: Transmisión directa al servidor REST (MongoDB Atlas).
class OnlineExpenseSubmissionStrategy implements ExpenseSubmissionStrategy {
  final Future<Map<String, dynamic>> Function(
    String url, {
    required Map<String, dynamic> body,
  }) _postFn;

  OnlineExpenseSubmissionStrategy({
    Future<Map<String, dynamic>> Function(
      String url, {
      required Map<String, dynamic> body,
    })? postFn,
  }) : _postFn = postFn ?? ApiClient.post;

  @override
  String get strategyName => 'OnlineRestStrategy';

  @override
  Future<ExpenseItem> execute(ExpenseSubmissionPayload payload) async {
    final data = await _postFn(
      ApiConstants.expensesEndpoint,
      body: payload.toApiBody(),
    );

    OfflineSyncService.instance.isOnlineNotifier.value = true;
    return ExpenseItem.fromJson(data['expense'] as Map<String, dynamic>);
  }
}

/// Estrategia concreta 2: Resguardo en cola local offline para Batch Sync.
class OfflineQueueExpenseSubmissionStrategy
    implements ExpenseSubmissionStrategy {
  final OfflineSyncService _syncService;

  OfflineQueueExpenseSubmissionStrategy({OfflineSyncService? syncService})
      : _syncService = syncService ?? OfflineSyncService.instance;

  @override
  String get strategyName => 'OfflineQueueStrategy';

  @override
  Future<ExpenseItem> execute(ExpenseSubmissionPayload payload) async {
    _syncService.isOnlineNotifier.value = false;
    return _syncService.enqueueOfflineExpense(
      tripFolio: payload.tripFolio ?? 'FL-901',
      choferUsername: payload.choferUsername,
      choferNombre: payload.choferNombre,
      unidadPlaca: payload.unidadPlaca,
      tipo: payload.tipo,
      monto: payload.monto,
      odometro: payload.odometro,
      proveedor: payload.proveedor,
      evidenciaBase64: payload.evidenciaBase64,
      tamanoOriginalKb: payload.tamanoOriginalKb,
      tamanoComprimidoKb: payload.tamanoComprimidoKb,
    );
  }
}

/// Contexto del patrón Strategy: permite intercambiar la estrategia en tiempo de
/// ejecución o seleccionar automáticamente entre Online y Offline con fallback.
class ExpenseSubmissionContext {
  ExpenseSubmissionStrategy _strategy;

  ExpenseSubmissionContext({ExpenseSubmissionStrategy? initialStrategy})
      : _strategy = initialStrategy ?? OnlineExpenseSubmissionStrategy();

  ExpenseSubmissionStrategy get currentStrategy => _strategy;

  void setStrategy(ExpenseSubmissionStrategy strategy) {
    _strategy = strategy;
  }

  Future<ExpenseItem> submit(ExpenseSubmissionPayload payload) {
    return _strategy.execute(payload);
  }

  static bool isServerValidationError(Object error) {
    final errMsg = error.toString();
    return errMsg.contains('Monto incoherente') ||
        errMsg.contains('Archivo') ||
        errMsg.contains('No se permiten') ||
        errMsg.contains('inválido') ||
        errMsg.contains('lectura del odómetro') ||
        errMsg.contains('Token');
  }

  /// Selecciona automáticamente la estrategia según conectividad:
  /// - Si está en Modo Avión / Offline simulado -> [OfflineQueueExpenseSubmissionStrategy]
  /// - Si hay red -> [OnlineExpenseSubmissionStrategy], cambiando dinámicamente
  ///   a [OfflineQueueExpenseSubmissionStrategy] ante una caída real de red.
  Future<ExpenseItem> submitWithAutoFallback(
    ExpenseSubmissionPayload payload, {
    ExpenseSubmissionStrategy? onlineStrategy,
    ExpenseSubmissionStrategy? offlineStrategy,
  }) async {
    final offline = offlineStrategy ?? OfflineQueueExpenseSubmissionStrategy();
    if (OfflineSyncService.instance.isSimulatedOffline) {
      setStrategy(offline);
      return submit(payload);
    }

    final online = onlineStrategy ?? OnlineExpenseSubmissionStrategy();
    setStrategy(online);

    try {
      return await submit(payload);
    } catch (e) {
      if (isServerValidationError(e)) {
        rethrow;
      }
      // Cambio dinámico de estrategia en tiempo de ejecución ante falla de red
      setStrategy(offline);
      return submit(payload);
    }
  }
}
