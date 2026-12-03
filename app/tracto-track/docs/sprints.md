# Registro de Sprints — Tracto Trak (SPF)

Registro de entregas por Sprint, con lo construido, pruebas y decisiones.

---

## Sprint 1 — Fundación técnica y diseño base

**Fecha:** Octubre 2026

### Entregables

#### Backend
- Estructura de carpetas completa (`src/config`, `models`, `controllers`, `routes`, `middlewares`, `services`, `strategies`)
- `package.json` con Express, Mongoose, JWT, bcrypt, Jest, Supertest, mongodb-memory-server
- `.env.example` con todas las variables documentadas
- Conexión a MongoDB (`spf_autotransporte`) en `src/config/database.js`
- 4 modelos Mongoose iniciales: `Usuario`, `Camion`, `Chofer`, `Cliente`
- `app.js` (Express + middlewares) y `server.js` (arranque)
- Endpoint `GET /health` con estado del servidor y la BD
- Middleware de manejo de errores (validación, duplicados, 404)

#### Frontend
- Proyecto Flutter creado (`tracto_trak`, org: `com.tractotrak`)
- Tema oscuro de alto contraste (`AppTheme.darkTheme`)
- Colores semánticos: verde, ámbar, azul, rojo
- Rutas nombradas para las 23 pantallas (C-01…C-06, A-01…A-17)
- `ApiClient` Singleton (patrón P1)
- Widget `OnlineIndicator` (estado de conexión visible)
- Widget `StatusBadge` (etiquetas con color semántico)
- Pantalla de login `LoginScreen` (C-01/A-01) con selector de rol
- Placeholders para todas las pantallas no implementadas
- `main.dart` configurado con tema y rutas

#### Raíz y documentación
- `.gitignore` global (Node, Flutter, OS)
- `README.md` raíz
- `docs/README.md` (índice)
- `docs/decisiones.md` (supuestos S-01 a S-08, decisiones D-01 a D-04)
- `docs/sprints.md` (este archivo)

### Pruebas
- Backend: `backend/test/health.test.js` — endpoint /health y rutas 404
- Frontend: `frontend/test/sprint1_test.dart` — app, login, tema, singleton, widgets

### Decisiones tomadas
- Ver `docs/decisiones.md`: D-01 a D-04

---

## Sprint 2 — Autenticación Completa y Gestión de Sesión

**Fecha:** Octubre 2026

### Entregables

#### Backend
- Middleware `autenticarToken` (`src/middlewares/auth.js`): verificación de token JWT en cabecera `Authorization: Bearer <token>`, manejo de expiración y extracción del payload de usuario.
- Middleware `requerirRol` (`src/middlewares/auth.js`): autorización basada en roles (`operador` / `administrador`).
- Controlador `authController.js`:
  - `POST /api/auth/register`: Registro de usuario, hasheo con bcrypt, vinculación automática de Chofer.
  - `POST /api/auth/login`: Autenticación de credenciales y emisión de token JWT.
  - `GET /api/auth/perfil`: Consulta de perfil del usuario autenticado.
- Rutas de autenticación en `src/routes/auth.js`.

#### Frontend
- Pantalla `RegisterScreen` (`lib/features/auth/screens/register_screen.dart`): Registro de choferes y administradores con selector de rol y validación completa.
- Actualización de `LoginScreen`: Conexión real con `ApiClient.login()`, manejo de estados de carga, alertas y fallback a Modo Demo.
- Persistencia de sesión con `shared_preferences` en `ApiClient`:
  - Métodos `initSession()`, `saveSession()`, `logout()`, `login()`, `register()`, `fetchPerfil()`.
  - Auto-login en `main.dart` redirigiendo al home correspondiente si existe sesión activa.
- Actualización del tema de color primario a tono azul por preferencia del usuario.

### Pruebas
- Backend: `backend/test/auth.test.js` (11 tests en total) — Registro, login, middleware JWT, token inválido/ausente.
- Frontend: `frontend/test/sprint1_test.dart` (15 tests en total) — Widgets, autenticación, tema, persistencia, ApiClient.

---

## Sprint 3 — Captura Móvil de Gastos e Insumos (RF-02, US-03, P3 Strategy)

**Fecha:** Octubre 2026

### Entregables

#### Backend
- **Modelo Mongoose `Gasto`** (`src/models/Gasto.js`):
  - Folio autoincrementado con formato `#TT-######` (Supuesto S-01).
  - Tipos: `diesel`, `fluidos`, `viaticos`.
  - Campos: `monto`, `odometro`, `proveedor`, `fotografiaUrl`, `fotografiaBase64`, `compresionOptimizada`, `chofer`, `usuario`, `placasCamion`, `estadoSincronizacion`, `estadoAuditoria`, `fecha`.
- **Patrón de Diseño P3: Strategy** (`src/strategies/`):
  - `BaseGastoValidationStrategy.js`: Clase base abstracta para validación de gastos.
  - `DieselValidationStrategy.js`: Exige odómetro obligatorio, foto y monto > 0.
  - `FluidosValidationStrategy.js`: Exige odómetro obligatorio (mantenimiento), foto y monto > 0.
  - `ViaticosValidationStrategy.js`: Odómetro opcional, foto obligatoria y monto > 0.
  - `GastoValidationContext.js`: Selección dinámica de la estrategia en tiempo de ejecución.
- **Controlador `gastoController.js`**:
  - `POST /api/gastos`: Validación con Strategy P3, generación automática de folio secuencial y guardado.
  - `GET /api/gastos`: Consulta con cálculo de total acumulado y contador para la bitácora C-05.
  - `GET /api/gastos/:id`: Consulta individual por ID o Folio.
- **Rutas de Gastos** (`src/routes/gastos.js`): Protegidas con middleware JWT `autenticarToken` montadas en `/api/gastos`.

#### Frontend
- **Patrón Strategy en Dart** (`lib/features/chofer/strategies/gasto_validation_strategy.dart`):
  - `GastoValidationStrategy`, `DieselValidationStrategy`, `FluidosValidationStrategy`, `ViaticosValidationStrategy`, `GastoValidationContext`.
- **Modelo Dart `GastoModel`** (`lib/data/models/gasto_model.dart`).
- **Ampliación de `ApiClient`**: Métodos `registrarGasto` y `obtenerGastos` con respaldo offline y datos muestra.
- **Barra de Navegación Inferior `ChoferBottomNavBar`** (`lib/features/chofer/widgets/chofer_bottom_nav_bar.dart`): Navegación entre C-02, C-05 y C-06.
- **Pantalla C-02 `RutaScreen`** (`lib/features/chofer/screens/ruta_screen.dart`):
  - Operador asignado con etiqueta `EN RUTA`.
  - Tarjeta de unidad con placas `NLZ-8823-A`, odómetro `142,500 KM`, tramo `Monterrey → CDMX`, cliente `CEMEX S.A. de C.V.`.
  - Botón principal `+ Registrar Gasto de Ruta (RF-02)`.
  - Lista de comprobantes recientes con estado `SINCRONIZADO`.
- **Pantalla C-03 `CapturaGastoScreen`** (`lib/features/chofer/screens/captura_gasto_screen.dart`):
  - Formulario express con selector de tipo (Diésel, Fluidos, Viáticos).
  - Campo dinámico de odómetro (obligatorio/opcional según Strategy).
  - Zona de fotografía con validación estricta (US-03) e indicador de compresión (US-09comp: 1.8 MB → 142 KB).
  - Botón `Guardar y Transmitir Registro`.
- **Pantalla C-04 `RegistroProcesadoScreen`** (`lib/features/chofer/screens/registro_procesado_screen.dart`):
  - Confirmación de registro con folio `#TT-######`.
  - Resumen de monto, insumo, odómetro y estado `SINCRONIZADO`.
  - Acciones: `Capturar Otro Ticket` y `Regresar a Ruta Activa`.
- **Pantalla C-05 `MisGastosScreen`** (`lib/features/chofer/screens/mis_gastos_screen.dart`):
  - Barra de totales con importe acumulado y contador de comprobantes.
  - Historial de comprobantes con badges de estado y auditoría.
- **Pantalla C-06 `PerfilChoferScreen`** (`lib/features/chofer/screens/perfil_chofer_screen.dart`):
  - Datos de identidad y licencia federal `LF-9928172`.
  - Asignación de unidad y empresa `Transportes Flores S.A.`.
  - Botón `Cerrar Sesión` con limpieza de token JWT.
- **Actualización de `AppRoutes`**: Rutas C-02 a C-06 conectadas directamente.

### Pruebas
- Backend: `backend/test/gastos.test.js` + `test/auth.test.js` + `test/health.test.js` (27 pruebas aprobadas).
- Frontend: `frontend/test/sprint3_test.dart` + `test/sprint1_test.dart` (27 pruebas aprobadas).

---

## Sprint 4 — Almacenamiento Local Offline (US-04, RF-03)

**Fecha:** Octubre 2026

### Entregables

#### Punto 1: Integrar base de datos local en el dispositivo (almacenamiento embebido de Flutter)
- **Data Source Local `LocalGastoStorage`** (`lib/data/datasources/local_gasto_storage.dart`):
  - Almacenamiento persistente basado en `SharedPreferences` con respaldo en memoria seguro (`_inMemoryStore`).
  - Serialización y deserialización de listas de comprobantes en JSON.
  - Generación de secuencias numéricas seguras para folios offline.
  - Métodos: `readAllRaw()`, `writeAllRaw()`, `insertRaw()`, `getNextSequence()`, `clearAll()`.
- **Repositorio Local `LocalGastoRepository`** (`lib/data/repositories/local_gasto_repository.dart`):
  - Manejo de objetos de dominio `GastoModel` y aislamiento de la capa de persistencia.
  - `guardarGastoOffline(GastoModel)`: Asigna folio `#TT-OFF-######` y bandera `estadoSincronizacion = 'pendiente'`.
  - Consultas: `obtenerTodos()`, `obtenerPendientes()`, `obtenerSincronizados()`, `contarPendientes()`.
  - Actualizaciones: `marcarComoSincronizado(id, nuevoFolio)` y `eliminar(id)`.

#### Punto 2: Adaptar el flujo de captura de gastos para guardar localmente sin red
- **Soporte Offline en `ApiClient`** (`lib/core/network/api_client.dart`):
  - Integración del Singleton `LocalGastoRepository`.
  - Banderas de control de conectividad: `_modoAvion`, `isModoAvion`, `isOnline` y `setModoAvion(bool)`.
  - `registrarGasto(...)`: Guarda automáticamente en el almacenamiento local embebido cuando no hay señal celular o la red falla, preservando intacta la fotografía en Base64.
  - `obtenerGastos(...)`: Combina los registros locales pendientes priorizados en la parte superior con los registros del servidor o demo, calculando totales de importe y comprobantes.
- **Formulario C-03 `CapturaGastoScreen`** (`lib/features/chofer/screens/captura_gasto_screen.dart`):
  - Indicador de estado de conexión `OnlineIndicator` visible en la barra superior.
  - Banner informativo en modo offline: "Modo Fuera de Línea (Sin Señal Celular) — El comprobante y la fotografía se guardarán de forma segura en el almacenamiento local del dispositivo (US-04 / RF-03)".
  - Botón adaptativo: "Guardar en Dispositivo (Offline)" frente a "Guardar y Transmitir Registro".

#### Punto 3: Implementar bandera de estado "pendiente de sincronización"
- **Modelo `GastoModel`** (`lib/data/models/gasto_model.dart`):
  - Getters `isPendiente`, `isSincronizado`, `estadoSincronizacionLegible` y método `copyWith()`.
- **Componente `StatusBadge`** (`lib/shared/widgets/status_badge.dart`):
  - Soporte de íconos semánticos (`showIcon: true`): nube tachada (`Icons.cloud_off`) para `'PENDIENTE DE SINCRONIZACIÓN'` y nube con check (`Icons.cloud_done`) para `'SINCRONIZADO'`.
  - Color ámbar de alto contraste (`AppColors.warning`) para estado pendiente.
- **Pantalla C-02 `RutaScreen`** (`lib/features/chofer/screens/ruta_screen.dart`):
  - `OnlineIndicator` interactivo en la barra superior que permite alternar y probar el modo offline/online con feedback táctil.
  - Alerta visual destacada cuando existen tickets pendientes guardados localmente.
  - Tarjetas de comprobantes recientes con badge dinámico `PENDIENTE` / `SINCRONIZADO`.
- **Pantalla C-04 `RegistroProcesadoScreen`** (`lib/features/chofer/screens/registro_procesado_screen.dart`):
  - Detecta si el gasto fue guardado offline (`isPendiente`).
  - Muestra ícono de guardado local, título "Registro Guardado Localmente", badge `PENDIENTE DE SINCRONIZACIÓN` y leyenda informativa de sincronización posterior.
- **Pantalla C-05 `MisGastosScreen`** (`lib/features/chofer/screens/mis_gastos_screen.dart`):
  - Barra de filtros segmentados: "Todos (N)", "Pendientes (N)", "Sincronizados (N)".
  - Badge dinámico en cada comprobante del historial.

#### Punto 4: Pruebas automatizadas en modo avión / sin red
- **Suite de Pruebas `frontend/test/sprint4_test.dart`**:
  - Test unitarios del almacenamiento local embebido y repositorio.
  - Test del escenario BDD US-04 (RF-03): registro de gasto y fotografía sin red celular.
  - Test de alternancia de conexión y widgets C-02, C-03, C-04 y C-05.
- **Resultados de Validación**:
  - Backend: 27/27 pruebas Jest pasando (`backend/test/*.test.js`).
  - Frontend: 37/37 pruebas Flutter pasando (`test/sprint1_test.dart`, `test/sprint3_test.dart`, `test/sprint4_test.dart`).

---

## Sprint 5 — Sincronización Automática y Manual Offline-Online (US-05, RF-04)

**Fecha:** Octubre 2026

### Entregables

#### Punto 1: Sincronización Automática al Restaurar Red Celular (US-05)
- **Monitoreo Reactivo y Periódico en `ApiClient`** (`lib/core/network/api_client.dart`):
  - `iniciarAutoSincronizacion({Duration intervalo})`: Timer periódico en segundo plano que vigila registros pendientes y dispara la sincronización tan pronto hay conectividad.
  - Notificadores `ValueNotifier<int> pendientesNotifier` y `ValueNotifier<bool> isOnlineNotifier` para actualización en tiempo real de la interfaz.
  - Sincronización automática inmediata al alternar de modo avión a online mediante `setModoAvion(false)`.

#### Punto 2: Transmisión y Transición de Estados
- **Motor de Transmisión `sincronizarPendientes({bool forzar})`**:
  - Recupera comprobantes con estado `pendiente` desde `LocalGastoRepository`.
  - Transmite fotos, odómetros, montos e insumos a la API REST `/api/gastos` preservando integridad criptográfica y datos.
  - Al recibir respuesta 201 de MongoDB, actualiza el estado local a `'sincronizado'`, sustituye el folio temporal `#TT-OFF-######` por el folio definitivo `#TT-######` emitido por el backend, y actualiza los contadores.
  - Estructura `SyncResult` con conteos detallados de pendientes, sincronizados y errores.

#### Punto 3: Gatillos Manuales en Pantallas del Chofer
- **Pantalla C-02 `RutaScreen`**:
  - Banner dinámico con botón "Sincronizar ahora" (`btn_sincronizar_ahora`) visible cuando hay comprobantes pendientes en almacenamiento local.
  - Recarga automática en tiempo real al concluir la transmisión.
- **Pantalla C-05 `MisGastosScreen`**:
  - Banner superior con contador de pendientes y botón "Sincronizar ahora" (`btn_sync_pendientes_banner`).
  - Botón de refresco manual en la AppBar (`btn_refresh_mis_gastos`) y soporte para gesto pull-to-refresh (`RefreshIndicator`).

### Pruebas
- Frontend: `frontend/test/sprint5_sync_test.dart` (40/40 tests pasando en toda la suite de Flutter).

---

## Sprint 6 — Panel Móvil de Catálogos (RF-05, A-05 a A-12)

**Fecha:** Octubre 2026

### Entregables

#### Backend
- **Modelo Mongoose `Tarifa`** (`src/models/Tarifa.js`):
  - Campos: `ruta`, `tipoCarga`, `capacidadTon`, `montoBase`, `estado`, `fechaCreacion`.
  - Registrado en `src/models/index.js`.
- **Controlador `catalogoController.js`** (`src/controllers/catalogoController.js`):
  - CRUD completo para Camiones, Choferes, Clientes y Tarifas.
  - Semillero automático con datos maestros iniciales (`asegurarDatosSemilla()`).
  - Filtros de búsqueda por texto (`q`) y estado (`estado`).
- **Rutas de Catálogos** (`src/routes/catalogos.js`):
  - Endpoints montados en `/api`: `/api/camiones`, `/api/choferes`, `/api/clientes`, `/api/tarifas`.
  - Protegidas con token JWT mediante middleware `autenticarToken`.
- **Pruebas de Integración**: `backend/test/catalogos.test.js` con 9 escenarios para verificar protección JWT, creación y filtrado de las 4 entidades maestras (36/36 tests pasando).

#### Frontend
- **Modelos de Catálogos** (`lib/data/models/catalogo_models.dart`):
  - `CamionModel`: placas, marca, modelo, año, capacidad Ton, odómetro, estado (`disponible`, `en_ruta`, `en_taller`).
  - `ChoferModel`: nombre, licencia federal, teléfono, empresa, estado (`disponible`, `en_ruta`, `inactivo`).
  - `ClienteModel`: razón social, RFC, días de crédito, estado (`activo`, `inactivo`).
  - `TarifaModel`: ruta/tramo, tipo de carga, capacidad Ton, monto base MXN, estado (`activa`, `inactiva`).
- **Métodos en `ApiClient`** (`lib/core/network/api_client.dart`):
  - `fetchCamiones`, `crearCamion`, `fetchChoferes`, `crearChofer`, `fetchClientes`, `crearCliente`, `fetchTarifas`, `crearTarifa`.
  - Respaldo de datos semilla en memoria (`_demoCamiones`, `_demoChoferes`, `_demoClientes`, `_demoTarifas`) para operación fluida en modo demo / offline.
- **Navegación del Administrador**:
  - `AdminBottomNavBar` (`lib/features/admin/widgets/admin_bottom_nav_bar.dart`): Barra inferior de 6 módulos (Tablero A-02, Viajes A-03, Catálogos A-05, Auditoría A-13, Liquidación A-15, Perfil A-17).
- **Pantalla Central `CatalogosScreen`** (`lib/features/admin/screens/catalogos_screen.dart`):
  - Implementa A-05 (Camiones), A-06 (Choferes), A-07 (Clientes) y A-08 (Tarifas).
  - Pestañas con `TabController` y recarga reactiva de datos.
  - Buscador reactivo superior (`input_buscar_catalogo`) con hint dinámico por entidad.
  - Tarjetas detalladas con insignias semánticas (`StatusBadge`).
  - Botón superior `+ Alta` (`btn_alta_catalogo`) que navega directamente al formulario de alta de la pestaña activa.
  - Soporte para pull-to-refresh (`RefreshIndicator`).
- **Formularios de Alta (A-09 a A-12)**:
  - `AltaCamionScreen` (A-09, `lib/features/admin/screens/alta_camion_screen.dart`): Placas, marca, modelo, año y capacidad Ton.
  - `AltaChoferScreen` (A-10, `lib/features/admin/screens/alta_chofer_screen.dart`): Nombre completo, licencia federal y teléfono celular.
  - `AltaClienteScreen` (A-11, `lib/features/admin/screens/alta_cliente_screen.dart`): Razón social, RFC y días de crédito.
  - `AltaTarifaScreen` (A-12, `lib/features/admin/screens/alta_tarifa_screen.dart`): Ruta pactada, tipo de carga, capacidad y monto base en MXN.
- **Rutas en `AppRoutes`** (`lib/core/routes/app_routes.dart`):
  - Reemplazo de placeholders por las pantallas definitivas de A-05 a A-12.

### Pruebas
- Backend: `backend/test/catalogos.test.js` (36/36 tests pasando).
- Frontend: `frontend/test/sprint6_catalogos_test.dart` (50/50 tests pasando en toda la suite de Flutter).




---

## Sprint 7 — Tablero de Control, Módulo de Viajes y Asignación de Viaje (A-02, A-03, A-04 — RNF-01, RF-05, US-07)

**Fecha:** Noviembre 2026

### Entregables

#### Backend
- **Modelo Mongoose `Viaje`** (`src/models/Viaje.js`):
  - Campos: `folio` (formato oficial `FL-###`, ej. `FL-101`), `cliente`, `origen`, `destino`, `ruta`, `camion`, `placasCamion`, `chofer`, `tarifaPactada`, `anticipoEntregado`, `estado`, `fechaSalida`.
  - Registrado en `src/models/index.js`.
- **Controlador `viajeController.js`** (`src/controllers/viajeController.js`):
  - `obtenerTableroResumen` (`GET /api/tablero/resumen`): Calcula los indicadores KPI (`viajesActivos`, `ticketsPorAuditar`, `unidadesFlota`) para el Panel de Control (A-02, RNF-01).
  - `listarViajes` (`GET /api/viajes`): Lista despachos activos y permite filtrado por texto (`q`) y `estado`.
  - `crearViaje` (`POST /api/viajes`): Genera folios consecutivos `FL-###` y emite órdenes de viaje con tarifa pactada y anticipo entregado (A-04, US-07).
- **Rutas de Viajes y Tablero** (`src/routes/viajes.js`):
  - Montadas en `/api` y protegidas mediante `autenticarToken`.
- **Pruebas de Integración**: `backend/test/viajes.test.js` (56/56 pruebas Jest pasando en las 6 suites).

#### Frontend
- **Modelos de Dominio** (`lib/data/models/viaje_model.dart`):
  - `TableroResumenModel` y `ViajeModel`.
- **Métodos en `ApiClient`** (`lib/core/network/api_client.dart`):
  - `fetchTableroResumen()`, `fetchViajes()` y `crearViaje()` con respaldo en memoria (`_demoViajes`).
- **Pantallas del Administrador (A-02, A-03, A-04)**:
  - `TableroScreen` (A-02, `lib/features/admin/screens/tablero_screen.dart`): Encabezado institucional (`Transportes Flores S.A.`, `Base Monterrey`), 3 tarjetas KPI (`Viajes Activos`, `Tickets Auditoría`, `Unidades Flota`) y tarjetas de acceso directo a módulos (`Asignar Nuevo Viaje (RF-05)`, `Auditoría en Ruta (RF-06)`, `Motor de Liquidaciones (US-13)`).
  - `ViajesScreen` (A-03, `lib/features/admin/screens/viajes_screen.dart`): Listado de despachos activos con folio `FL-###`, cliente, insignia `EN RUTA`, ruta (`Origen → Destino`), chofer, tractocamión, anticipo y tarifa pactada en MXN, además del botón `+ Asignar`.
  - `AsignacionViajeScreen` (A-04, `lib/features/admin/screens/asignacion_viaje_screen.dart`): Formulario de despacho de Flete y Anticipo con botón `Emitir Orden de Viaje (US-07)`.
- **Rutas en `AppRoutes`** (`lib/core/routes/app_routes.dart`):
  - Vinculación de `adminHome` (A-02), `adminViajes` (A-03) y `adminAsignacion` (A-04).

### Pruebas
- Backend: `backend/test/viajes.test.js` (56/56 tests pasando).
- Frontend: `frontend/test/sprint7_viajes_test.dart` (54/54 tests pasando en toda la suite de Flutter).

---

## Sprint 8 — Auditoría en Ruta y Validación de Fotografía (A-13, A-14 — RF-06, US-08, US-08b, US-09comp)

**Fecha:** Noviembre 2026

### Entregables

#### Backend
- **Controlador `gastoController.js`** (`src/controllers/gastoController.js`):
  - `auditarGasto` (`PUT / PATCH /api/gastos/:id/auditoria`): Permite al administrador aprobar (`aprobado`) o rechazar (`rechazado`, con `motivoRechazo`) los comprobantes fotográficos por ID o Folio (`#TT-######`).
  - `listarGastos` (`GET /api/gastos`): Pobla datos de `chofer` y `usuario`, y devuelve el contador `pendientesAuditoria`.
- **Rutas de Gastos y Auditoría** (`src/routes/gastos.js`):
  - Endpoints `PUT /api/gastos/:id/auditoria` y `PATCH /api/gastos/:id/auditoria` protegidos con JWT.
- **Pruebas de Integración**: `backend/test/auditoria.test.js` (7 suites / 61 pruebas Jest pasando).

#### Frontend
- **Modelo `GastoModel` y `LocalGastoRepository`**:
  - Campos `choferNombre` y `motivoRechazo`, getters `isAuditoriaPendiente`, `isAprobado`, `isRechazado`.
  - Método `actualizarAuditoria(...)` en `LocalGastoRepository` para persistir dictámenes localmente.
- **Métodos en `ApiClient`** (`lib/core/network/api_client.dart`):
  - `fetchGastosAuditoria({String? estadoAuditoria})` y `auditarGasto(...)` con soporte online y respaldo local/demo.
- **Pantallas del Administrador (A-13, A-14)**:
  - `AuditoriaScreen` (A-13, `lib/features/admin/screens/auditoria_screen.dart`): Encabezado con contador de tickets por revisar, insignia `PENDIENTE`, filtros por estado (`Por Revisar`, `Aprobados`, `Rechazados`, `Todos`), tarjetas de comprobante con chofer, placas, tipo, hora, monto y enlace `Auditar Ticket`.
  - `ValidacionFotografiaScreen` (A-14, `lib/features/admin/screens/validacion_fotografia_screen.dart`): Tarjeta de evidencia fotográfica comprimida (`US-09comp`) con vista del ticket/fotografía real, tarjeta de datos declarados (`Chofer`, `Unidad`, `Odómetro Declarado`, `Monto en Comprobante`) y botones de dictamen `Rechazar Ticket (US-08b)` y `Aprobar Ticket (US-08)`.
- **Rutas en `AppRoutes`** (`lib/core/routes/app_routes.dart`):
  - Vinculación de `adminAuditoria` (A-13) y `adminValidacion` (A-14).

### Pruebas
- Backend: `backend/test/auditoria.test.js` (61/61 tests pasando).
- Frontend: `frontend/test/sprint8_auditoria_test.dart` (58/58 tests pasando en toda la suite de Flutter).

---

## Sprint 9 — Captura Fotográfica Real, Compresión Automática, UX Alto Contraste/Tablet, Rendimiento y Supervisión General (S9-01, S9-02, S9-03, S9-05, US-09comp, S-04, A-17)

**Fecha:** Noviembre 2026

### Entregables

#### Frontend
- **S9-01 · Captura Real con Cámara/Galería y Compresión Automática (`US-09comp`)**:
  - Integración de `image_picker` e `image` en `pubspec.yaml` y permisos `CAMERA` / `READ_MEDIA_IMAGES` en `AndroidManifest.xml`.
  - `ImageCompressorService` (`lib/core/services/image_compressor_service.dart`): Redimensiona fotografías (máx. `1024 px`) y aplica compresión JPEG (`quality: 68`) antes de guardar localmente o transmitir, reportando tamaño original, tamaño comprimido y porcentaje real de ahorro.
  - En `CapturaGastoScreen` (C-03, `lib/features/chofer/screens/captura_gasto_screen.dart`): botones **"Tomar Foto con Cámara (RF-02)"** y **"Elegir de Galería"**, miniatura real y modal de vista previa ampliada.
- **S9-02 · Interfaz Simplificada de Alto Contraste para Chofer (`RNF-01`)**:
  - Tema oscuro de alto contraste (`AppTheme.darkTheme`) validado para cabina con paleta semántica y botones de acceso rápido.
- **S9-03 · Tablero del Administrador Responsivo para Teléfono y Tablet (`RNF-01`)**:
  - `TableroScreen` (A-02, `lib/features/admin/screens/tablero_screen.dart`): Implementación de `LayoutBuilder` que adapta las tarjetas de módulos de 1 columna (teléfono `< 600 px`) a cuadrícula de 2 columnas con `Wrap` (tablet / horizontal `>= 600 px`).
- **Pantalla A-17 · Perfil de Administrador – Supervisión General (`PerfilAdminScreen`)**:
  - Implementada en `lib/features/admin/screens/perfil_admin_screen.dart` y vinculada en `AppRoutes.adminPerfil`.
  - Muestra la tarjeta de cuenta (`HQ`, `Administrador de Flota`, `ACCESO TOTAL`), `PARÁMETROS DE INFRAESTRUCTURA` (`MongoDB NoSQL (RNF-02)`, `Node.js / Express`, `HTTPS + JWT (RNF-04)`) y botón destructivo `Cerrar Sesión de Administrador`.

#### Backend
- **Adaptador de Almacenamiento y Procesamiento de Evidencia (`imageStorageService.js`, S-04)**:
  - Normalización de evidencias Base64, guardado local en `backend/uploads/` y exposición estática en `/uploads` (`src/app.js`).
- **S9-05 · Pruebas de Rendimiento (`< 2000 ms`, `RNF-02`)**:
  - Validación automatizada en `backend/test/compresion.test.js` midiendo tiempos de respuesta menores a 2 segundos en `/health`, `/api/tablero/resumen`, `/api/viajes`, `/api/gastos` y catálogos `/api/camiones`, `/api/choferes`, `/api/clientes`, `/api/tarifas`.

> **Nota sobre S9-04**: Pendiente de autorización del equipo para activar el middleware condicional de HTTPS en producción y refuerzo de roles JWT (`US-10`).

### Pruebas
- Backend: `backend/test/compresion.test.js` (**8 suites / 68 tests pasando**).
- Frontend: `frontend/test/sprint9_compresion_perfil_test.dart` (**7 suites / 63 tests pasando** en toda la suite de Flutter).

---

## Sprint 10 — Motor de Liquidaciones Automatizadas, Reporte Consolidado, Integración E2E, UAT y Entrega Final (S10-01 a S10-05 — US-13)

**Fecha:** Diciembre 2026

### Entregables

#### S10-01 · Motor de Liquidaciones Automatizadas (`US-13`)
- **Backend (`backend/src/controllers/trip.controller.ts` & `trip.routes.ts`)**:
  - `TripController.calculateSettlementSummary(trip, expenses)` y endpoint `GET /api/trips/:id/settlement` protegido con JWT + `authorizeRoles('admin')`.
  - Calcula automáticamente `tarifa`, `anticipo`, `gastosValidados` (descontando **únicamente** tickets con `estadoAuditoria: 'aprobado'`), `gastosPendientes`, `saldoFinalChofer` (`anticipo − gastosValidados`) y `saldoNetoOperacion`.
  - Endpoint `PATCH /api/trips/:id/settlement` que permite transicionar estados (`PENDIENTE` → `EN CURSO` → `COMPLETADA`) y al liquidar marca el viaje como `COMPLETADO` liberando chofer y unidad.
- **Frontend (`frontend/lib/features/admin/admin_liquidacion_view.dart` & `trip_repository.dart`)**:
  - Vista completa de liquidación con pestañas de filtro (`Todas`, `Pendiente`, `En Curso`, `Completada`), selector de flete, desglose financiero, lista de tickets aprobados interactivos y acciones `Marcar En Curso` / `Marcar Liquidada`.

#### S10-02 · Reporte Consolidado de Fletes y Gastos por Chofer y Camión
- **Backend (`GET /api/trips/reports/consolidated`)**:
  - `TripController.buildConsolidatedReport(trips, expenses)` y endpoint protegido para `admin` que retorna `resumenGlobal`, `porChofer`, `porCamion` y `porFlete`, con soporte de filtros (`?choferUsername`, `?unidadPlaca`, `?estadoLiquidacion`).
- **Frontend (`AdminLiquidacionView._showConsolidatedReportModal`)**:
  - Modal interactivo **Reporte Consolidado de Flotilla** con KPIs globales y selector de agrupación en 3 pestañas: **Por Chofer**, **Por Camión** y **Por Flete**.

#### S10-03 · Pruebas de Integración End-to-End sobre Todos los Módulos
- **Backend (`npm run test:all`)**:
  - `test/auth.test.ts` (autenticación, hashing `bcrypt` y JWT).
  - `test/security.test.ts` (7 pruebas: sanitización NoSQL/XSS, Magic Bytes, cabeceras HTTP, anti-bypass Login/JWT/RBAC y anti-fuerza bruta HTTP 429).
  - `test/integration_e2e.test.ts` (7 pruebas E2E cubriendo coherencia de gastos, odómetro, archivos no-imagen, catálogos, viajes, **S10-01 liquidaciones** y **S10-02 reporte consolidado + RBAC**).
- **Frontend (`flutter test`)**:
  - `test/widget_test.dart`, `test/security_validation_test.dart` (5 pruebas QA) y `test/integration_e2e_test.dart` (7 pruebas E2E cubriendo Admin Viajes, Catálogos, Offline-First, filtro GPS, cabecera reactiva, RBAC y **Sprint 10 Liquidación + Reporte Consolidado**).

#### S10-04 · Pruebas de Aceptación de Usuario (UAT) con el Product Owner
- Matriz completa de aceptación documentada en [`docs/uat-sprint10.md`](uat-sprint10.md) con los 11 criterios UAT aprobados y firmas de cierre.

#### S10-05 · Corrección de Bugs, Integración Visual en Documentación y Build de Entrega
- Compilación de producción TypeScript (`npm run build`), análisis estático de Flutter (`flutter analyze`) y generación de APK release (`flutter build apk --release`).
- Integración de las **32 capturas oficiales del nuevo diseño** (`docs/images/`) en `README.md`, `docs/frontend.md` y `docs/uat-sprint10.md`.

| Panel de Control Final | Liquidación Automatizada (US-13) | Ruta y Navegación GPS (Chofer) |
| :---: | :---: | :---: |
| ![Tablero](images/admin/Captura%20de%20pantalla%202026-11-26%20231029.png) | ![Liquidación](images/admin/Captura%20de%20pantalla%202026-11-26%20231326.png) | ![Ruta Chofer](images/chofer/Captura%20de%20pantalla%202026-11-26%20231423.png) |
