import 'package:flutter_test/flutter_test.dart';
import 'package:tracto_track/core/network/offline_sync_service.dart';
import 'package:tracto_track/core/patterns/expense_submission_strategy.dart';
import 'package:tracto_track/data/models/expense_model.dart';

void main() {
  group('Verificación de Patrones de Diseño (P1, P2, P3)', () {
    test('P1 — Singleton: OfflineSyncService devuelve siempre la misma instancia',
        () {
      final a = OfflineSyncService.instance;
      final b = OfflineSyncService.instance;

      expect(identical(a, b), isTrue);
    });

    test('P2 — Observer: los suscriptores reciben notificaciones al cambiar estado',
        () async {
      final service = OfflineSyncService.instance;
      final observedStates = <bool>[];

      void listener() {
        observedStates.add(service.isOnlineNotifier.value);
      }

      service.isOnlineNotifier.addListener(listener);
      try {
        await service.toggleSimulatedOfflineMode(true);
        await service.toggleSimulatedOfflineMode(false);
        expect(observedStates, containsAllInOrder([false, true]));
      } finally {
        service.isOnlineNotifier.removeListener(listener);
        await service.toggleSimulatedOfflineMode(false);
      }
    });

    test(
        'P3 — Strategy: OnlineExpenseSubmissionStrategy envía y marca sincronizado',
        () async {
      final fakeOnline = OnlineExpenseSubmissionStrategy(
        postFn: (url, {required body}) async => {
          'ok': true,
          'expense': {
            '_id': 'exp_online_1',
            'tripFolio': body['tripFolio'] ?? 'FL-901',
            'choferUsername': body['choferUsername'],
            'choferNombre': body['choferNombre'],
            'unidadPlaca': body['unidadPlaca'],
            'tipo': body['tipo'],
            'monto': body['monto'],
            'odometro': body['odometro'],
            'proveedor': body['proveedor'],
            'estadoAuditoria': 'pendiente',
            'sincronizado': true,
          },
        },
      );

      final context = ExpenseSubmissionContext(initialStrategy: fakeOnline);
      const payload = ExpenseSubmissionPayload(
        tripFolio: 'FL-901',
        choferUsername: 'chofer1',
        choferNombre: 'Jorge González',
        unidadPlaca: 'NLZ-8823-A',
        tipo: 'Diésel',
        monto: 1200,
        odometro: 150200,
        proveedor: 'Pemex Estación 45',
      );

      final result = await context.submit(payload);

      expect(context.currentStrategy.strategyName, 'OnlineRestStrategy');
      expect(result, isA<ExpenseItem>());
      expect(result.sincronizado, isTrue);
      expect(result.monto, 1200);
    });

    test(
        'P3 — Strategy: cambia dinámicamente a OfflineQueueExpenseSubmissionStrategy ante falla de red',
        () async {
      final failingOnline = OnlineExpenseSubmissionStrategy(
        postFn: (url, {required body}) async {
          throw Exception('SocketException: Failed host lookup');
        },
      );
      final offlineStrategy = OfflineQueueExpenseSubmissionStrategy();

      final context = ExpenseSubmissionContext();
      const payload = ExpenseSubmissionPayload(
        tripFolio: 'FL-901',
        choferUsername: 'chofer_strategy_test',
        choferNombre: 'Operador Prueba',
        unidadPlaca: 'NLZ-8823-A',
        tipo: 'Caseta',
        monto: 380,
        odometro: 150350,
        proveedor: 'CAPUFE',
      );

      await OfflineSyncService.instance.toggleSimulatedOfflineMode(false);
      final result = await context.submitWithAutoFallback(
        payload,
        onlineStrategy: failingOnline,
        offlineStrategy: offlineStrategy,
      );

      expect(context.currentStrategy.strategyName, 'OfflineQueueStrategy');
      expect(result.sincronizado, isFalse);
      expect(result.proveedor, 'CAPUFE');

      // Limpiar estado offline de la prueba
      await OfflineSyncService.instance.toggleSimulatedOfflineMode(false);
    });
  });
}
