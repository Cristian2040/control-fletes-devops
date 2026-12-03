# Modelo de Datos (MongoDB / Mongoose — TypeScript) — Tracto Track (SPF)

Colecciones definidas en `backend/src/models/`:

## 1. `users` (`user.model.ts`)
- `username` (String, único, minúsculas), `email`, `passwordHash` (`bcrypt`), `nombre`, `role` (`admin` | `chofer`), `empresa`, `licencia`, `telefono`, `unidadAsignada`, `estadoOperativo` (`Disponible` | `En Ruta`).

## 2. `trucks` (`truck.model.ts`)
- `placa` (String, único, mayúsculas), `modelo`, `anio` (`>= 1990`), `odometro`, `estado` (`Disponible` | `En Ruta` | `En Taller`).

## 3. `clients` (`client.model.ts`)
- `nombre`, `rfc`, `contacto`, `rutaFrecuente`, `activo`.

## 4. `rates` (`rate.model.ts`)
- `origen`, `destino`, `origenLat`, `origenLng`, `destinoLat`, `destinoLng`, `distanciaKm`, `cliente`, `tarifaPactada`, `anticipoSugerido`, `vigente`.

## 5. `trips` (`trip.model.ts`)
- `folio` (`FL-###`, único), `cliente`, `origen`, `destino`, coordenadas `origenLat/Lng`, `destinoLat/Lng`, `choferUsername`, `choferNombre`, `unidadPlaca`, `unidadModelo`, `odometroInicial`, `tarifa`, `anticipo`.
- **Estados:** `estado` (`PENDIENTE` | `EN CURSO` | `COMPLETADO` | `EN RUTA` | `FINALIZADO` | `PROGRAMADO`) y `estadoLiquidacion` (`PENDIENTE` | `EN CURSO` | `COMPLETADA`).
- **Telemetría GPS en vivo:** `currentLat`, `currentLng`, `remainingKm`, `remainingMinutes`, `nextInstruction`, `lastLocationUpdate`.

## 6. `expenses` (`expense.model.ts`)
- `codigoTicket` (`#TT-######`), `tripFolio`, `choferUsername`, `choferNombre`, `unidadPlaca`, `tipo` (`Diésel` | `Fluidos` | `Viáticos`), `monto`, `odometro`, `proveedor`, `hora`.
- **Evidencia comprimida (`US-09comp`):** `evidenciaBase64`, `tamanoOriginalKb`, `tamanoComprimidoKb`.
- **Sincronización y Auditoría:** `sincronizado`, `estadoAuditoria` (`pendiente` | `aprobado` | `rechazado`), `motivoAuditoria`, `auditadoEn`, `notificadoChofer`.
