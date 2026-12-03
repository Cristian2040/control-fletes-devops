# Arquitectura Offline-First y Sincronización por Lotes — Tracto Track (SPF)

Implementada mediante `OfflineSyncService` (`frontend/lib/core/network/offline_sync_service.dart`) y `POST /api/expenses/batch-sync` (`backend/src/controllers/expense.controller.ts`).

## 1. Operación sin Conexión (`US-04 / RF-03`)
- `TractoTopHeader` escucha `OfflineSyncService.instance.isOnlineNotifier` y muestra el indicador reactivo **`ONLINE`** (verde) u **`OFFLINE`** (rojo).
- Si el chofer captura un gasto sin señal celular (o en Modo Offline simulado), `OfflineSyncService.instance.enqueueOfflineExpense(...)` guarda el comprobante y su fotografía comprimida (`US-09comp`) en `SharedPreferences` con `sincronizado: false` y etiqueta **`PENDIENTE SYNC`**.

## 2. Sincronización Automática y por Lotes (`US-05 / RF-04`)
- `OfflineSyncService` monitorea periódicamente la conectividad y los comprobantes en cola (`startBackgroundSyncMonitor`).
- Al detectar reconexión, agrupa los tickets pendientes del chofer y los envía por lote a `POST /api/expenses/batch-sync`.
- Tras recibir confirmación del servidor, actualiza el estado local a `sincronizado: true` y limpia los elementos procesados de la cola evitando duplicidades.
