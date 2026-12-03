# Arquitectura del Sistema — Tracto Track (SPF)

## 1. Visión General

Tracto Track utiliza una arquitectura desacoplada **Cliente Móvil Flutter (Offline-First)** + **API REST en TypeScript (Node.js / Express)** + **MongoDB**, integrada con servicios abiertos de mapas y clima (**OpenStreetMap**, **OSRM** y **Open-Meteo**):

```text
+------------------------------------------+        HTTP / REST + JWT        +------------------------------------------+
|        Frontend (Flutter / Dart)         | <=============================> |   Backend (Node.js + Express + TS 5.6)   |
|                                          |     JSON + JPEG Comprimido      |                                          |
|  - Auth (LoginScreen + Selector LAN)     |                                 |  - Security Middleware (NoSQL/XSS/Rate)  |
|  - Admin (Tablero, Viajes, Catálogos,    |                                 |  - Auth Middleware (JWT + RBAC)          |
|           Auditoría, Liquidación US-13)  |                                 |  - Controllers:                          |
|  - Chofer (Ruta GPS, Viajes, Captura,    |                                 |      auth, catalog, trip, expense        |
|            Mis Gastos, Perfil)           |                                 |  - Motor Liquidaciones & Reportes S10    |
|  - OfflineSyncService (Cola + Batch)     |                                 |  - Models Mongoose (6 colecciones)       |
|  - FreeMapWeatherService (OSM/OSRM/Clima)|                                 +--------------------+---------------------+
+--------------------+---------------------+                                                      |
                     |                                                                            v
        +------------+------------+                                                  +--------------------------+
        | SharedPreferences Local |                                                  | MongoDB (tracto_track)   |
        | (Cola offline + Config) |                                                  +--------------------------+
        +-------------------------+
```

## 2. Capas de Seguridad Implementadas

1. **Cabeceras de Seguridad HTTP (`securityHeadersMiddleware`)**: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Content-Security-Policy` y ocultamiento de `X-Powered-By`.
2. **Sanitización Profunda (`sanitizeRequestMiddleware`)**: Bloquea operadores MongoDB (`$ne`, `$gt`, `$where`, `$or`), inyección por notación de punto (`.`), bytes nulos `\0` y etiquetas XSS (`<script>`).
3. **Rate Limiting y Protección Anti-Fuerza Bruta**: Límite global de `180 req/min` en `/api`, límite específico de `12 req/min` en `/api/auth/login` y bloqueo temporal HTTP `429` tras 5 intentos fallidos consecutivos.
4. **JWT + RBAC (`authenticateJWT`, `authorizeRoles('admin')`)**: Impide que un usuario con rol `chofer` acceda a creación de catálogos, asignación de viajes, auditoría de gastos, liquidaciones o reportes consolidados (HTTP `403 Forbidden`).
5. **Validación Binaria de Imágenes (*Magic Bytes*)**: `validateStrictlyImageBase64` verifica firmas reales JPEG/PNG/WEBP y bloquea PDFs, ejecutables `.exe` o HTML disfrazados.

## 3. Patrones de Diseño Aplicados

- **P1 — Singleton (`OfflineSyncService.instance`)**: En `frontend/lib/core/network/offline_sync_service.dart` utiliza constructor privado (`_internal()`) e instancia única global para centralizar el estado `ONLINE/OFFLINE`, la cola persistente en `SharedPreferences` y la sincronización en segundo plano hacia `POST /api/expenses/batch-sync`.
- **P2 — Observer (`ValueNotifier` + `ValueListenableBuilder`)**: En `OfflineSyncService` (`isOnlineNotifier`, `pendingCountNotifier`) y `ApiConstants` (`connectionModeNotifier`, `lanIpNotifier`) notifica reactivamente a las pantallas y al encabezado global ante cambios de conectividad, pendientes por sincronizar o modo de red.
- **P3 — Strategy (`ExpenseSubmissionStrategy`)**: En `frontend/lib/core/patterns/expense_submission_strategy.dart` define una interfaz común de envío de comprobantes con estrategias intercambiables en tiempo de ejecución (`OnlineExpenseSubmissionStrategy` hacia MongoDB Atlas y `OfflineQueueExpenseSubmissionStrategy` hacia la cola local embebida), orquestadas por `ExpenseSubmissionContext` dentro de `ExpenseRepository`. *(Adicionalmente, el backend aplica estrategia JWT en `jwt.strategy.ts`.)*
- **Repository Pattern (Frontend)**: `AuthRepository`, `CatalogRepository`, `TripRepository` y `ExpenseRepository` aíslan el acceso HTTP de las vistas.
- **Coherencia Operativa y Financiera**: Reglas estrictas compartidas en cliente y servidor (rangos por tipo de gasto, odómetro incremental, validación de rutas y anticipo `<=` tarifa).
- **Monitoreo de Rendimiento (`RNF-02`)**: Middleware en `app.ts` que audita el tiempo de respuesta de cada endpoint verificando cumplimiento `< 2000 ms`.
