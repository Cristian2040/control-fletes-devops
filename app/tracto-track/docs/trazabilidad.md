# Matriz de Trazabilidad — Tracto Trak (SPF)

Relación entre Requisitos Funcionales (RF), No Funcionales (RNF), User Stories (US), pantallas móviles, endpoints REST y pruebas automatizadas.

| Código | Descripción | Pantallas | Endpoints Backend | Pruebas |
|--------|-------------|-----------|-------------------|---------|
| **RF-01 / RNF-04** | Autenticación segura por roles + JWT | C-01, A-01, C-06, A-17 | `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/auth/perfil` | `auth.test.js`, `sprint1_test.dart` |
| **RF-02 / US-03** | Registro de gasto de ruta con foto obligatoria y Strategy P3 | C-02, C-03, C-04, C-05 | `POST /api/gastos`, `GET /api/gastos`, `GET /api/gastos/:id` | `gastos.test.js`, `sprint3_test.dart` |
| **RF-03 / US-04** | Captura y almacenamiento offline sin red celular | C-02, C-03, C-04, C-05 | Almacenamiento embebido (`LocalGastoRepository`) | `sprint4_test.dart` |
| **RF-04 / US-05** | Sincronización automática/manual por lotes e idempotencia | C-02, C-05 | `POST /api/gastos` (con `folioOffline` idempotente) | `sprint5_sync_test.dart` |
| **RF-05** | Catálogos operativos (Camiones, Choferes, Clientes, Tarifas) | A-05 a A-12 | `/api/camiones`, `/api/choferes`, `/api/clientes`, `/api/tarifas` | `catalogos.test.js`, `sprint6_catalogos_test.dart` |
| **RF-05 / US-07** | Despacho y asignación de viaje (Folio `FL-###`) con desplegables | A-02, A-03, A-04 | `GET /api/tablero/resumen`, `GET /api/viajes`, `POST /api/viajes` | `viajes.test.js`, `sprint7_viajes_test.dart` |
| **RF-06 / US-08 / US-08b** | Auditoría en ruta y validación fotográfica (Aprobar / Rechazar) | A-13, A-14 | `GET /api/gastos`, `PUT/PATCH /api/gastos/:id/auditoria` | `auditoria.test.js`, `sprint8_auditoria_test.dart` |
| **US-09comp / S9-01** | Captura real de foto con cámara/galería + compresión JPEG automática | C-03, A-14 | `POST /api/gastos` (`imageStorageService`, `/uploads`) | `compresion.test.js`, `sprint9_compresion_perfil_test.dart` |
| **RNF-01 / S9-02 / S9-03** | Esquema oscuro de alto contraste + tablero adaptable teléfono/tablet | C-02, C-03, A-02 | `GET /api/tablero/resumen` | `sprint9_compresion_perfil_test.dart` |
| **RNF-02 / S9-05** | Rendimiento de endpoints `< 2000 ms` + MongoDB NoSQL | A-17 | `/health`, `/api/tablero/resumen`, `/api/viajes`, `/api/gastos`, `/api/camiones`..`/api/tarifas` | `compresion.test.js` (`S9-05`) |
| **US-13** | Liquidación automatizada de fletes (próximo Sprint 10) | A-15, A-16 | Pendiente Sprint 10 | Pendiente Sprint 10 |
