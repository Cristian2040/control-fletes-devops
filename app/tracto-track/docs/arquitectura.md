# Arquitectura del Sistema — Tracto Trak (SPF)

## 1. Visión General

Tracto Trak sigue una arquitectura cliente-servidor desacoplada con soporte **Offline-First** en el cliente móvil:

```text
+-----------------------------------+          HTTP / REST + JWT          +-----------------------------------+
|      Frontend (Flutter/Dart)      | <=================================> |   Backend (Node.js / Express)     |
|                                   |         JSON + JPEG Base64          |                                   |
|  - Pantallas Chofer (C-01..C-06)  |                                     |  - Routes (/api/*, /health)       |
|  - Pantallas Admin  (A-01..A-17)  |                                     |  - Middlewares (JWT, ErrorHandler)|
|  - Módulo Mecánica                |                                     |  - Controllers                    |
|  - ApiClient (Singleton P1)       |                                     |  - Strategies (P3 Validación)     |
|  - ImageCompressorService (S9-01) |                                     |  - Services (imageStorageService) |
|  - LocalGastoRepository (Offline) |                                     |  - Models (Mongoose ODM)          |
+-----------------------------------+                                     +-----------------+-----------------+
                |                                                                           |
                v                                                                           v
   +-------------------------+                                               +-----------------------------+
   | SharedPreferences Local |                                               | MongoDB (spf_autotransporte)|
   | (Cola de gastos offline)|                                               | + backend/uploads/ (S-04)   |
   +-------------------------+                                               +-----------------------------+
```

## 2. Patrones de Diseño Aplicados

| Patrón | Ubicación | Propósito |
|--------|-----------|-----------|
| **P1 · Singleton** | `frontend/lib/core/network/api_client.dart` | Centraliza el cliente HTTP, token JWT, sesión persistida, control de modo avión/offline, semáforo de sincronización (`_sincronizandoPendientes`) y fallbacks locales. |
| **P3 · Strategy** | `backend/src/strategies/` y `frontend/lib/features/chofer/strategies/gasto_validation_strategy.dart` | Aplica reglas de validación diferenciadas según el tipo de gasto: **Diésel** y **Fluidos** exigen lectura de odómetro obligatoria; **Viáticos** la hace opcional; todos exigen fotografía del ticket (US-03). |
| **Repository Pattern** | `frontend/lib/data/repositories/local_gasto_repository.dart` | Desacopla la lógica de negocio del almacenamiento local embebido (`LocalGastoStorage`), gestionando folios temporales `#TT-OFF-######`, estado `pendiente`/`sincronizado` y actualizaciones de auditoría. |
| **Adapter (Storage S-04)** | `backend/src/services/imageStorageService.js` | Encapsula la normalización y persistencia en disco (`backend/uploads/`) de la evidencia fotográfica comprimida (`US-09comp`), permitiendo migrar a S3 o Firebase Storage mediante `STORAGE_TYPE`. |
| **Separación App / Server (D-01)** | `backend/src/app.js` y `backend/src/server.js` | Permite ejecutar pruebas de integración con Supertest sin levantar un puerto TCP real. |

## 3. Diseño Responsivo y Accesibilidad (RNF-01)

- **Esquema Oscuro de Alto Contraste (`AppTheme.darkTheme`)**: Diseñado para cabina de tractocamión (bajo deslumbramiento nocturno) con paleta semántica fija:
  - **Verde (`#4CAF50`)**: Sincronizado, Aprobado, Compresión Activa.
  - **Ámbar (`#FFC107`)**: Pendiente de sincronización, Tickets por auditar.
  - **Azul (`#4C78AB` / `#2196F3`)**: En ruta, acciones principales.
  - **Rojo (`#F44336`)**: Rechazo de ticket, cierre de sesión, errores.
- **Adaptación Teléfono / Tablet (`S9-03`)**: `TableroScreen` (A-02) usa `LayoutBuilder` para renderizar tarjetas en 1 columna en teléfono (`< 600 px`) y en cuadrícula de 2 columnas (`Wrap`) en tablet/pantalla horizontal (`>= 600 px`).
