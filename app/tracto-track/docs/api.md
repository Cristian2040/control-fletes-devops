# Referencia de API REST — Tracto Track (SPF)

Backend implementado en **TypeScript (`backend/src/`)**.  
- Base URL local: `http://localhost:3000/api`  
- Base URL Emulador Android: `http://10.0.2.2:3000/api`  
- Base URL Dispositivo Físico en LAN: `http://<IP_LOCAL>:3000/api` (configurable desde la pantalla de Login).

Las rutas protegidas requieren cabecera `Authorization: Bearer <token_jwt>`.

---

## 1. Salud del Sistema

| Método | Ruta | Auth / Rol | Descripción |
|--------|------|------------|-------------|
| `GET` | `/api/health` | Pública | Verifica disponibilidad del servicio (`{ ok: true, service, timestamp }`). |

---

## 2. Autenticación (`/api/auth`)

| Método | Ruta | Auth / Rol | Descripción |
|--------|------|------------|-------------|
| `POST` | `/api/auth/login` | Pública (Rate Limit + Anti-BruteForce) | Autentica por `identifier` (usuario o correo) y `password`. Retorna `{ ok, token, user }`. |
| `GET` | `/api/auth/me` | JWT | Retorna el perfil del usuario autenticado. |

---

## 3. Catálogos Operativos (`/api/catalogs`) — RF-05

| Método | Ruta | Auth / Rol | Descripción |
|--------|------|------------|-------------|
| `GET` | `/api/catalogs` | JWT (`admin` / `chofer`) | Retorna los 4 catálogos maestros (`trucks`, `drivers`, `clients`, `rates`). |
| `POST` | `/api/catalogs/trucks` | JWT + `admin` | Alta de camión (valida formato de placa y año `>= 1990`). |
| `PUT` | `/api/catalogs/trucks/:id` | JWT + `admin` | Actualiza unidad de flota. |
| `DELETE` | `/api/catalogs/trucks/:id` | JWT + `admin` | Elimina permanentemente un camión del catálogo. |
| `POST` | `/api/catalogs/drivers` | JWT + `admin` | Alta de chofer y creación de sus credenciales de acceso. |
| `PUT` | `/api/catalogs/drivers/:id` | JWT + `admin` | Actualiza perfil de chofer. |
| `DELETE` | `/api/catalogs/drivers/:id` | JWT + `admin` | Elimina permanentemente un chofer (`role: 'chofer'`). |
| `POST` | `/api/catalogs/clients` | JWT + `admin` | Alta de cliente contratante. |
| `PUT` | `/api/catalogs/clients/:id` | JWT + `admin` | Actualiza cliente. |
| `DELETE` | `/api/catalogs/clients/:id` | JWT + `admin` | Elimina permanentemente un cliente. |
| `POST` | `/api/catalogs/rates` | JWT + `admin` | Alta de tarifa (valida `origen != destino` y `anticipoSugerido <= tarifaPactada`). |
| `PUT` | `/api/catalogs/rates/:id` | JWT + `admin` | Actualiza tarifa. |
| `DELETE` | `/api/catalogs/rates/:id` | JWT + `admin` | Elimina permanentemente una tarifa. |

---

## 4. Viajes, Telemetría GPS, Liquidaciones y Reportes (`/api/trips`) — RF-05, US-07, US-13, S10-01, S10-02

| Método | Ruta | Auth / Rol | Descripción |
|--------|------|------------|-------------|
| `GET` | `/api/trips` | JWT | Lista viajes. Soporta `?choferUsername=...` y `?estado=...`. |
| `POST` | `/api/trips` | JWT + `admin` | Asigna un nuevo viaje (`FL-###`), valida tarifa (`$500..$500,000`), `anticipo <= tarifa`, `origen != destino` y actualiza estado de unidad/chofer. |
| `PATCH` | `/api/trips/:id/status` | JWT | Cambia estado operativo (`PENDIENTE` → `EN CURSO` → `COMPLETADO`) y libera unidad/chofer al completar. |
| `PATCH` | `/api/trips/:id/telemetry` | JWT | Recibe telemetría GPS en vivo (`currentLat`, `currentLng`, `remainingKm`, `remainingMinutes`, `nextInstruction`). |
| `GET` | `/api/trips/:id/settlement` | JWT + `admin` | **S10-01 (US-13):** Motor de liquidaciones automatizadas; calcula `tarifa`, `anticipo`, `gastosValidados` (solo `aprobado`), `saldoFinalChofer` y `ticketsValidados`. |
| `PATCH` | `/api/trips/:id/settlement` | JWT + `admin` | Actualiza estado de liquidación (`PENDIENTE` / `EN CURSO` / `COMPLETADA`). Al marcar `COMPLETADA` cierra el viaje y libera unidad y chofer. |
| `GET` | `/api/trips/reports/consolidated` | JWT + `admin` | **S10-02:** Genera el reporte consolidado de fletes y gastos agrupado en `resumenGlobal`, `porChofer`, `porCamion` y `porFlete`. Filtros opcionales: `?choferUsername`, `?unidadPlaca`, `?estadoLiquidacion`. |

---

## 5. Gastos en Ruta, Sincronización Offline y Auditoría (`/api/expenses`) — RF-02, RF-04, RF-06, US-08, US-09comp

| Método | Ruta | Auth / Rol | Descripción |
|--------|------|------------|-------------|
| `GET` | `/api/expenses` | JWT | Lista comprobantes de gastos (filtrables por chofer, folio o estado de auditoría). |
| `POST` | `/api/expenses` | JWT | Registra un gasto con validación de coherencia financiera (Diésel `$100–$35k`, Fluidos `$50–$12k`, Viáticos `$20–$5k`), odómetro (`1–3,500,000 km`) y verificación *Magic Bytes* de la fotografía comprimida. |
| `POST` | `/api/expenses/batch-sync` | JWT | Sincronización por lotes de registros capturados offline (Sprint 5). |
| `PATCH` | `/api/expenses/:id/audit` | JWT + `admin` | Aprueba (`aprobado`) o rechaza (`rechazado`) un comprobante fotográfico (`US-08`, `US-08b`). |
