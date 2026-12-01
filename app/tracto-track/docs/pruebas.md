# Estrategia y Ejecución de Pruebas — Tracto Trak (SPF)

## 1. Pruebas Backend (Node.js + Jest + Supertest + MongoMemoryServer)

Las pruebas del backend son completamente aisladas: levantan una instancia efímera de MongoDB en memoria (`mongodb-memory-server`) y no alteran la base de datos real.

### Comandos
```powershell
cd backend
npm test                         # Ejecuta las 8 suites (68 pruebas)
npx jest --coverage              # Reporte de cobertura de código (>80% líneas/sentencias)
npx jest test/compresion.test.js # Ejecuta pruebas S9-01 (compresión) y S9-05 (rendimiento < 2s)
```

### Suites Implementadas (8 suites / 68 tests)
| Archivo | Alcance |
|---------|---------|
| `test/health.test.js` | Salud del servidor `/health` y manejo de rutas `404` |
| `test/auth.test.js` | Registro, login, hashing `bcrypt`, validación JWT |
| `test/gastos.test.js` | Patrón Strategy P3, foto obligatoria US-03, folios `#TT-######`, filtros |
| `test/mecanica.test.js` | CRUD de órdenes de mantenimiento mecánico |
| `test/catalogos.test.js` | Protección JWT y CRUD de Camiones, Choferes, Clientes y Tarifas (RF-05) |
| `test/viajes.test.js` | KPIs del Tablero A-02 y emisión/listado de viajes `FL-###` (US-07) |
| `test/auditoria.test.js` | Auditoría en ruta y aprobación/rechazo de tickets (RF-06, US-08, US-08b) |
| `test/compresion.test.js` | Evidencia comprimida (`S9-01`) y pruebas de rendimiento `< 2000 ms` (`S9-05`, RNF-02) |

---

## 2. Pruebas Frontend (Flutter Test)

### Comandos
```powershell
cd frontend
flutter test                                                # Ejecuta las 7 suites (63 pruebas)
flutter test test/sprint9_compresion_perfil_test.dart       # Pruebas S9-01, S9-02, S9-03 y A-17
```

### Suites Implementadas (7 suites / 63 tests)
| Archivo | Alcance |
|---------|---------|
| `test/sprint1_test.dart` | Arranque, Login C-01/A-01, tema oscuro, Singleton `ApiClient`, widgets |
| `test/sprint3_test.dart` | Strategy P3 en Dart, `GastoModel`, pantallas C-02 a C-06 |
| `test/sprint4_test.dart` | Almacenamiento local offline, folios `#TT-OFF-######`, modo avión (US-04) |
| `test/sprint5_sync_test.dart` | Sincronización automática/manual y transición a `SINCRONIZADO` (US-05) |
| `test/sprint6_catalogos_test.dart` | Panel de catálogos A-05..A-08, altas A-09..A-12 y `AdminBottomNavBar` |
| `test/sprint7_viajes_test.dart` | Tablero A-02, Viajes A-03 y Asignación A-04 con desplegables de catálogos |
| `test/sprint8_auditoria_test.dart` | Auditoría en ruta A-13 y flujo de aprobación/rechazo en A-14 |
| `test/sprint9_compresion_perfil_test.dart` | Compresión JPEG real (`S9-01`), alto contraste (`S9-02`), responsivo tablet (`S9-03`) y Perfil Admin A-17 |
