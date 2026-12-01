# Modelo de Datos (MongoDB / Mongoose) — Tracto Trak (SPF)

Base de datos: `spf_autotransporte`. Todos los esquemas están registrados en `backend/src/models/index.js`.

---

## 1. `usuarios` (`Usuario.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `nombre` | String | Obligatorio |
| `username` | String | Obligatorio, único, minúsculas |
| `password` | String | Hasheada automáticamente con `bcryptjs` en pre-save |
| `rol` | String | Enum: `operador`, `administrador` |
| `email` | String | Opcional |
| `activo` | Boolean | Default `true` |

## 2. `camiones` (`Camion.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `placas` | String | Obligatorio, único, mayúsculas (ej. `NLZ-8823-A`) |
| `marca`, `modelo` | String | Obligatorios |
| `anio` | Number | Obligatorio |
| `capacidadCarga` | Number | Toneladas |
| `kilometraje` | Number | Default `0` |
| `estado` | String | Enum: `disponible`, `en_ruta`, `en_taller` |
| `activo` | Boolean | Default `true` |

## 3. `choferes` (`Chofer.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `nombre` | String | Obligatorio |
| `licencia` | String | Licencia federal (ej. `LF-9928172`) |
| `telefono` | String | Teléfono celular |
| `empresa` | String | Default `Transportes Flores S.A.` |
| `estado` | String | Enum: `disponible`, `en_ruta`, `inactivo` |
| `usuario` | ObjectId | Referencia a `Usuario` |

## 4. `clientes` (`Cliente.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `razonSocial` | String | Obligatorio |
| `rfc` | String | Obligatorio, único, mayúsculas |
| `diasCredito` | Number | Default `30` |
| `estado` | String | Enum: `activo`, `inactivo` |

## 5. `tarifas` (`Tarifa.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `ruta` | String | Obligatorio (ej. `Monterrey → CDMX`) |
| `tipoCarga` | String | `General` / `Refrigerada` |
| `capacidadTon` | Number | Default `25` |
| `montoBase` | Number | Obligatorio, `> 0` (MXN) |
| `estado` | String | Enum: `activa`, `inactiva` |

## 6. `viajes` (`Viaje.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `folio` | String | Único, formato `FL-###` (S-02, ej. `FL-101`) |
| `cliente`, `origen`, `destino`, `ruta` | String | `ruta` se auto-compone como `Origen → Destino` |
| `camion`, `placasCamion`, `chofer` | String | Unidad y operador asignados |
| `tarifaPactada`, `anticipoEntregado` | Number | Montos en MXN |
| `estado` | String | Enum: `en_ruta`, `completado`, `liquidado`, `cancelado` |
| `fechaSalida` | Date | Default `Date.now` |

## 7. `gastos` (`Gasto.js`)
| Campo | Tipo | Reglas / Notas |
|-------|------|----------------|
| `folio` | String | Único, formato `#TT-######` (S-01) |
| `folioOffline` | String | Folio temporal `#TT-OFF-######` para idempotencia (US-05) |
| `tipo` | String | Enum: `diesel`, `fluidos`, `viaticos` |
| `monto` | Number | Obligatorio, `> 0` |
| `odometro` | Number | Obligatorio en Diésel y Fluidos; opcional en Viáticos |
| `proveedor` | String | Estación de carga o establecimiento |
| `fotografiaUrl` | String | Ruta `/uploads/ticket_*.jpg` (S-04) |
| `fotografiaBase64` | String | Evidencia JPEG comprimida (`data:image/jpeg;base64,...`) |
| `compresionOptimizada` | Boolean | Default `true` (`US-09comp`) |
| `estadoSincronizacion` | String | Enum: `sincronizado`, `pendiente` |
| `estadoAuditoria` | String | Enum: `pendiente`, `aprobado`, `rechazado` |
| `motivoRechazo` | String | Motivo registrado en A-14 (`US-08b`) |
| `usuario`, `chofer`, `camion` | ObjectId | Referencias operativas |

## 8. `ordenes_mecanica` (`OrdenMecanica.js`)
Almacena reportes de mantenimiento preventivo/correctivo, diagnóstico, prioridad, costos de refacciones y estado de reparación.
