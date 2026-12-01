# Referencia de API REST — Tracto Trak (SPF)

Base URL local por defecto: `http://localhost:3000` (Emulador Android: `http://10.0.2.2:3000`).  
Todas las rutas bajo `/api/*` (excepto login y registro) requieren cabecera:

```http
Authorization: Bearer <token_jwt>
```

---

## 1. Salud del Servidor

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| `GET` | `/health` | Pública | Retorna estado del servidor, marca de tiempo y estado de conexión a MongoDB. |
| `GET` | `/uploads/:archivo` | Pública | Sirve estáticamente las evidencias fotográficas almacenadas localmente (S-04). |

---

## 2. Autenticación (`/api/auth`)

| Método | Ruta | Auth | Body / Respuesta |
|--------|------|------|------------------|
| `POST` | `/api/auth/register` | Pública | `{ nombre, username, password, rol, email }` → `201 Created` con `{ ok, token, usuario }`. |
| `POST` | `/api/auth/login` | Pública | `{ username, password }` → `200 OK` con `{ ok, token, usuario }`. |
| `GET` | `/api/auth/perfil` | JWT | Retorna datos del usuario autenticado. |

---

## 3. Gastos y Auditoría en Ruta (`/api/gastos`) — RF-02, RF-06, US-03, US-08, US-08b, US-09comp

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| `POST` | `/api/gastos` | JWT | Registra un gasto (`tipo`, `monto`, `odometro`, `proveedor`, `fotografiaBase64`/`fotografiaUrl`, `placasCamion`, `folioOffline`). Aplica **Strategy P3**, procesa imagen (`imageStorageService`), verifica idempotencia por `folioOffline` y genera folio `#TT-######`. |
| `GET` | `/api/gastos` | JWT | Lista gastos (operador ve los propios; admin ve todos y filtra por `?choferId`, `?tipo`, `?estadoAuditoria`). Retorna `totalComprobantes`, `totalImporte`, `pendientesAuditoria` y `data.gastos`. |
| `GET` | `/api/gastos/:id` | JWT | Consulta un comprobante por `_id` o `folio` (`#TT-######`). |
| `PUT` / `PATCH` | `/api/gastos/:id/auditoria` | JWT | Dictamina un ticket (A-14): `{ estadoAuditoria: "aprobado" \| "rechazado" \| "pendiente", motivoRechazo? }`. |

---

## 4. Catálogos Operativos (`/api/*`) — RF-05 (Sprint 6)

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| `GET` | `/api/camiones` | JWT | Lista unidades de flota. Filtros: `?q`, `?estado`. |
| `POST` | `/api/camiones` | JWT | Alta de camión: `{ placas, marca, modelo, anio, capacidadCarga, estado? }`. |
| `GET` | `/api/choferes` | JWT | Lista operadores. Filtros: `?q`, `?estado`. |
| `POST` | `/api/choferes` | JWT | Alta de chofer: `{ nombre, licencia, telefono, empresa?, estado? }`. |
| `GET` | `/api/clientes` | JWT | Lista clientes. Filtros: `?q`, `?estado`. |
| `POST` | `/api/clientes` | JWT | Alta de cliente: `{ razonSocial, rfc, diasCredito, estado? }`. |
| `GET` | `/api/tarifas` | JWT | Lista tarifas pactadas. Filtro: `?q`. |
| `POST` | `/api/tarifas` | JWT | Alta de tarifa: `{ ruta, tipoCarga, montoBase, capacidadTon?, estado? }`. |

---

## 5. Tablero y Viajes / Fletes (`/api/tablero`, `/api/viajes`) — RNF-01, RF-05, US-07 (Sprint 7)

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| `GET` | `/api/tablero/resumen` | JWT | Retorna KPIs para A-02: `{ empresa, base, viajesActivos, ticketsPorAuditar, unidadesFlota }`. |
| `GET` | `/api/viajes` | JWT | Lista despachos activos (A-03). Filtros: `?q`, `?estado`. |
| `POST` | `/api/viajes` | JWT | Emite orden de viaje (A-04): `{ cliente, origen, destino, camion, chofer, tarifaPactada, anticipoEntregado }` → genera folio `FL-###`. |

---

## 6. Módulo de Mecánica (`/api/mecanica`)

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| `GET` | `/api/mecanica` | JWT | Lista órdenes de mantenimiento mecánico. |
| `POST` | `/api/mecanica` | JWT | Crea orden de mantenimiento con refacciones y diagnóstico. |
| `GET` / `PUT` / `DELETE` | `/api/mecanica/:id` | JWT | Consulta, actualiza estado o elimina una orden mecánica. |
