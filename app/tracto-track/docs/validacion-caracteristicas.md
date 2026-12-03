# Validación de Características Obligatorias — Tracto Track

Documento de trazabilidad técnica que valida el cumplimiento del **100% de las características obligatorias** de la aplicación móvil **Tracto Track**, indicando el archivo exacto, el rango de líneas y el mecanismo de verificación para cada criterio.

---

## Resumen Ejecutivo

| # | Característica Obligatoria | Estado | Evidencia Principal |
| :-: | :--- | :-: | :--- |
| 1 | **Servicios en la nube** (registro, consulta, envío, actualización, eliminación y autenticación) | ✅ Cumple | MongoDB Atlas (`mongodb+srv://`) + CRUD completo (`POST`, `GET`, `PUT`, `PATCH`, `DELETE`) + Auth JWT |
| 2 | **Protección de datos personales** (encriptación, validación, autenticación y autorización) | ✅ Cumple | `bcrypt` (cost 10), sanitización NoSQL/XSS, JWT, RBAC (`admin`/`chofer`), anti-fuerza bruta y validación *Magic Bytes* |
| 3 | **Implementación y consumo de API de terceros** | ✅ Cumple | OpenStreetMap / Nominatim (geocodificación), OSRM (rutas giro a giro) y Open-Meteo (clima en tiempo real) |
| 4 | **Configuración y utilización de permisos del dispositivo** | ✅ Cumple | `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `INTERNET` en `AndroidManifest.xml` y uso real con `ImagePicker` + `Geolocator` |
| 5 | **Interfaces funcionales y navegación completa** | ✅ Cumple | Flujos completos por rol (`Splash` → `Login` → Admin 6 módulos / Chofer 4 módulos + modales interactivos) |
| 6 | **Arquitectura y patrones de diseño seleccionados** | ✅ Cumple | Arquitectura por capas + **P1 Singleton**, **P2 Observer** y **P3 Strategy** verificados con pruebas unitarias |
| 7 | **Manejo de errores y validación de información** | ✅ Cumple | Validaciones en cliente y servidor, rangos financieros coherentes, fallback offline automático y feedback visual (`SnackBar`) |

---

## 1. Servicios en la Nube (Base de Datos CRUD Completo + Autenticación)

La persistencia de datos se aloja en la nube con **MongoDB Atlas (Cluster M0, base de datos `tracto_track`)**, conectada desde el backend mediante Mongoose y consumida por la app Flutter vía API REST.

| Operación | Capa | Archivo | Líneas | Detalle |
| :--- | :--- | :--- | :--- | :--- |
| **Conexión Cloud (MongoDB Atlas)** | Backend | `backend/src/config/database.ts` | `L10-L23` | Conexión con `process.env.MONGODB_URI` (`mongodb+srv://...`), enmascaramiento de credenciales en logs (`L16-L17`) y siembra automática (`seedInitialData`). |
| **Registro (`POST` — Alta)** | Backend | `backend/src/routes/catalog.routes.ts` | `L14-L37` | Alta de camiones, choferes (con hash `bcrypt`), clientes y tarifas. |
| **Registro (`POST` — Alta)** | Backend | `backend/src/controllers/catalog.controller.ts` | `L41-L331` | Controladores `createTruck`, `createDriver`, `createClient`, `createRate`. |
| **Registro (`POST` — Viajes/Gastos)** | Backend | `backend/src/routes/trip.routes.ts` · `expense.routes.ts` | `L30` · `L14-L17` | Asignación de viajes (`POST /api/trips`), registro de gastos (`POST /api/expenses`) y envío masivo offline (`POST /api/expenses/batch-sync`). |
| **Consulta (`GET`)** | Backend | `backend/src/routes/catalog.routes.ts` · `trip.routes.ts` · `expense.routes.ts` | `L11` · `L11-L29` · `L11` | Consulta de catálogos, viajes, liquidaciones (`GET /api/trips/:id/settlement`), reporte consolidado (`GET /api/trips/reports/consolidated`) y comprobantes de gastos. |
| **Envío desde App Móvil** | Frontend | `frontend/lib/core/network/api_client.dart` | `L58-L176` | Métodos HTTP `get`, `post`, `patch`, `put` y `delete` con inyección automática de cabecera `Authorization: Bearer <token>` (`L10-L17`). |
| **Actualización (`PUT` / `PATCH`)** | Backend | `backend/src/routes/catalog.routes.ts` | `L40-L63` | Edición CRUD de camiones, choferes, clientes y tarifas (`updateTruck`, `updateDriver`, `updateClient`, `updateRate` en `catalog.controller.ts` `L336-L429`). |
| **Actualización (`PATCH`)** | Backend | `backend/src/routes/trip.routes.ts` · `expense.routes.ts` | `L38-L55` · `L20` | Cambio de estado de viaje, telemetría GPS, cierre de liquidación y auditoría de tickets (`aprobado`/`rechazado`). |
| **Eliminación (`DELETE`)** | Backend | `backend/src/routes/catalog.routes.ts` | `L65-L89` | Endpoints `DELETE /api/catalogs/trucks/:id`, `/drivers/:id`, `/clients/:id` y `/rates/:id` (solo `admin`). |
| **Eliminación (`DELETE`)** | Backend | `backend/src/controllers/catalog.controller.ts` | `L431-L535` | `deleteTruck`, `deleteDriver` (restringido a `role: 'chofer'`), `deleteClient` y `deleteRate` con validación `ObjectId` y HTTP `404`. |
| **Eliminación (`DELETE` en UI)** | Frontend | `frontend/lib/data/repositories/catalog_repository.dart` | `L229-L250` | Métodos `deleteTruck`, `deleteDriver`, `deleteClient` y `deleteRate`. |
| **Eliminación (`DELETE` en UI)** | Frontend | `frontend/lib/features/admin/admin_catalogos_view.dart` | `L1178-L1345` | Botón de papelera en cada tarjeta (`_CatalogItemCard`) y modal de confirmación `_confirmAndDeleteCatalogItem`. |
| **Autenticación (`POST /login`, `GET /me`)** | Backend | `backend/src/routes/auth.routes.ts` · `controllers/auth.controller.ts` | `L20-L28` · `L10-L120` | Inicio de sesión por usuario o correo y verificación de sesión activa. |

---

## 2. Protección de Datos Personales (Encriptación, Validación, Autenticación y Autorización)

| Aspecto | Archivo | Líneas | Detalle Técnico |
| :--- | :--- | :--- | :--- |
| **Encriptación de contraseñas (`bcrypt`)** | `backend/src/controllers/catalog.controller.ts` | `L154`, `L361-L364` | Hasheo irreversible con `bcrypt.hash(password, 10)` al crear o actualizar choferes. |
| **Verificación de hash (`bcrypt`)** | `backend/src/services/auth.service.ts` | `L40-L43`, `L69` | Comparación segura con `bcrypt.compare(...)` y exclusión explícita de `passwordHash` en consultas (`.select('-passwordHash')`). |
| **Emisión y verificación de JWT** | `backend/src/strategies/jwt.strategy.ts` | `L4-L35` | Firma `generateToken(user)` con expiración controlada (`JWT_EXPIRES_IN`) y verificación `verifyToken(token)`. |
| **Autenticación por Token (`401`)** | `backend/src/middlewares/auth.middleware.ts` | `L9-L36` | Middleware `authenticateJWT`: exige cabecera `Bearer <token>` válida; bloquea peticiones sin token o con token expirado/manipulado (`HTTP 401`). |
| **Autorización por Roles / RBAC (`403`)** | `backend/src/middlewares/auth.middleware.ts` | `L38-L51` | Middleware `authorizeRoles('admin')`: impide que un `chofer` acceda a catálogos, creación/eliminación de unidades, auditoría o liquidaciones (`HTTP 403`). |
| **Cabeceras de seguridad HTTP** | `backend/src/middlewares/security.middleware.ts` | `L6-L20` | `securityHeadersMiddleware`: inyecta `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Content-Security-Policy` y oculta `X-Powered-By`. |
| **Sanitización NoSQL / XSS** | `backend/src/middlewares/security.middleware.ts` | `L26-L66` | `sanitizeRequestMiddleware`: elimina operadores MongoDB (`$ne`, `$gt`, `$where`, `.`), bytes nulos y etiquetas `<script>` en `body`, `query` y `params`. |
| **Rate Limiting y Anti-Fuerza Bruta** | `backend/src/middlewares/security.middleware.ts` | `L78-L216` | Límite global de peticiones y bloqueo temporal `HTTP 429` tras intentos fallidos consecutivos en `/api/auth/login` (`auth.controller.ts` `L78-L87`). |
| **Validación binaria de imágenes (*Magic Bytes*)** | `backend/src/middlewares/security.middleware.ts` | `L220-L295` | `validateStrictlyImageBase64`: valida firmas reales JPEG/PNG/WEBP para bloquear archivos maliciosos o PDFs disfrazados. |
| **Protección de credenciales en logs** | `backend/src/config/database.ts` | `L16-L17` | Enmascara la contraseña de `MONGODB_URI` como `***` antes de imprimir en consola. |

---

## 3. Implementación y Consumo de APIs de Terceros

Todas integradas de forma nativa en **`frontend/lib/core/network/free_map_weather_service.dart`** y visualizadas en el mapa interactivo (`flutter_map`) del chofer y del selector de rutas del administrador:

| Servicio Externo | Archivo | Líneas | Endpoint Consumido y Uso |
| :--- | :--- | :--- | :--- |
| **OpenStreetMap — Nominatim (Geocodificación inversa)** | `frontend/lib/core/network/free_map_weather_service.dart` | `L162-L204` | `https://nominatim.openstreetmap.org/reverse` — Convierte coordenadas GPS `(lat, lng)` en dirección legible. |
| **OpenStreetMap — Nominatim (Búsqueda y autocompletado)** | `frontend/lib/core/network/free_map_weather_service.dart` | `L208-L260`, `L413-L448` | `https://nominatim.openstreetmap.org/search` — Busca calles, colonias y ciudades al configurar tarifas/rutas. |
| **OSRM (Routing carretero + Turn-by-Turn)** | `frontend/lib/core/network/free_map_weather_service.dart` | `L306-L355`, `L451-L530` | `https://router.project-osrm.org/route/v1/driving/...` — Calcula polilínea real por carretera, distancia en km, ETA e indicaciones giro a giro. |
| **Open-Meteo API (Clima en ruta y destino)** | `frontend/lib/core/network/free_map_weather_service.dart` | `L671-L725` | `https://api.open-meteo.com/v1/forecast` — Consulta temperatura, viento y condición meteorológica en ubicación actual y destino. |
| **Tiles de Mapa (OpenStreetMap)** | `frontend/lib/features/chofer/chofer_ruta_view.dart` | `L1119-L1145` | Renderizado del mapa interactivo con `FlutterMap` y `TileLayer` en la pantalla de ruta en vivo. |

---

## 4. Configuración y Utilización de Permisos del Dispositivo

| Permiso | Configuración en Manifiesto | Uso Real en la Aplicación |
| :--- | :--- | :--- |
| **`CAMERA`** | `frontend/android/app/src/main/AndroidManifest.xml` (`L2`) | `frontend/lib/features/chofer/chofer_captura_gasto_screen.dart` (`L29`, `L177`, `L217`, `L277-L335`): captura real de fotografía de ticket con `ImagePicker` (`ImageSource.camera` / `gallery`) y compresión automática (`US-09comp`). |
| **`ACCESS_FINE_LOCATION`** y **`ACCESS_COARSE_LOCATION`** | `frontend/android/app/src/main/AndroidManifest.xml` (`L4-L5`) | `frontend/lib/features/chofer/chofer_ruta_view.dart` (`L4`, `L176-L195`) y `free_map_weather_service.dart` (`L385-L411`): verifica servicio GPS, solicita permiso en tiempo de ejecución (`Geolocator.checkPermission` / `requestPermission`) y transmite posición en tiempo real (`getPositionStream`). |
| **`INTERNET`** | `frontend/android/app/src/main/AndroidManifest.xml` (`L3`) | Comunicación con la API REST (`api_client.dart`), MongoDB Atlas (vía backend) y APIs de mapas/clima (`free_map_weather_service.dart`). |

---

## 5. Interfaces Funcionales y Navegación Completa

| Flujo / Módulo | Archivo | Líneas | Descripción |
| :--- | :--- | :--- | :--- |
| **Arranque, Tema y Splash + Restauración de Sesión** | `frontend/lib/main.dart` | `L10-L154` | Carga configuración de red (`L12`), restaura sesión persistente (`L66-L92`) y enruta automáticamente a `AdminHomeScreen`, `ChoferHomeScreen` o `LoginScreen`. |
| **Login + Selector de Red (Emulador / LAN)** | `frontend/lib/features/auth/login_screen.dart` | `L7-L650` | Autenticación con JWT (`_handleLogin` en `L74`), manejo de errores y configuración de IP LAN sin recompilar. |
| **Navegación Administrador (6 módulos)** | `frontend/lib/features/admin/admin_home_screen.dart` | `L12-L313` | Barra de navegación inferior: **Tablero** (`admin_tablero_view.dart` con KPIs reales y viajes activos con badge de auditoría), **Viajes** (`admin_viajes_view.dart`), **Catálogos** (`admin_catalogos_view.dart` CRUD completo), **Auditoría** (`admin_auditoria_view.dart`), **Liquidación** (`admin_liquidacion_view.dart` + reporte consolidado) y **Perfil** (`L42-L90`). |
| **Navegación Chofer (4 módulos + Captura)** | `frontend/lib/features/chofer/chofer_home_screen.dart` | `L10-L292` | Interfaz simplificada de alto contraste (`RNF-01`): **Ruta GPS** (`chofer_ruta_view.dart`), **Viajes** (`chofer_viajes_view.dart`), **Mis Gastos** (`chofer_mis_gastos_view.dart`), **Perfil** (`L40-L90`) y pantalla modal de **Captura de Gasto** (`chofer_captura_gasto_screen.dart`). |
| **Modales y Componentes Compartidos** | `frontend/lib/shared/` | — | `tracto_top_header.dart` (logo + badge reactivo `ONLINE/OFFLINE`), `trip_detail_modal.dart`, `expense_detail_modal.dart`, `route_map_picker_modal.dart`. |

---

## 6. Arquitectura y Patrones de Diseño Seleccionados (`P1`, `P2`, `P3`)

### Arquitectura
- **Frontend (Flutter):** Arquitectura modular por capas (`core/constants`, `core/network`, `core/patterns`, `data/models`, `data/repositories`, `features/auth|admin|chofer`, `shared`) con enfoque **Offline-First**.
- **Backend (Node.js + Express + TypeScript):** Arquitectura en capas (`routes` → `middlewares` → `controllers` → `services` / `strategies` → `models` Mongoose → MongoDB Atlas).

### Validación de los 3 Patrones Obligatorios

| Patrón | Implementación Exacta | Archivo | Líneas | Cómo Funciona |
| :--- | :--- | :--- | :--- | :--- |
| **P1 — Singleton** | `OfflineSyncService.instance` | `frontend/lib/core/network/offline_sync_service.dart` | `L17-L20` | Constructor privado `OfflineSyncService._internal()` y propiedad estática única `static final OfflineSyncService instance`. Garantiza una sola cola offline y un único monitor de reconexión en toda la app. |
| **P2 — Observer** | `ValueNotifier` (Sujetos) + `ValueListenableBuilder` (Observadores) | `frontend/lib/core/network/offline_sync_service.dart`<br>`frontend/lib/core/constants/api_constants.dart`<br>`frontend/lib/shared/tracto_top_header.dart`<br>`frontend/lib/features/auth/login_screen.dart` | `L25-L26`<br>`L39-L47`<br>`L76-L90`<br>`L637` | `isOnlineNotifier`, `pendingCountNotifier` y `connectionModeNotifier` notifican automáticamente a los widgets suscritos (badge `ONLINE/OFFLINE`, contadores y modo de red) cada vez que cambia el estado. |
| **P3 — Strategy** | `ExpenseSubmissionStrategy`, `OnlineExpenseSubmissionStrategy`, `OfflineQueueExpenseSubmissionStrategy`, `ExpenseSubmissionContext` | `frontend/lib/core/patterns/expense_submission_strategy.dart`<br>`frontend/lib/data/repositories/expense_repository.dart` | `L48-L176`<br>`L7-L15`, `L66-L100` | Define una interfaz común para estrategias intercambiables de envío de comprobantes. `ExpenseSubmissionContext` cambia dinámicamente en tiempo de ejecución entre envío directo a MongoDB Atlas (`OnlineExpenseSubmissionStrategy`) y encolado local (`OfflineQueueExpenseSubmissionStrategy`) si el dispositivo pierde red o activa Modo Avión. |

### Pruebas Automatizadas de los 3 Patrones
- Archivo: **`frontend/test/design_patterns_test.dart`** (`L6-L108`)
- Resultado verificado con `flutter test`: **18/18 pruebas aprobadas** (incluye validación explícita de identidad `identical(a, b)` para **P1 Singleton**, notificaciones de `addListener` para **P2 Observer**, y ejecución online + conmutación dinámica offline para **P3 Strategy**).

---

## 7. Manejo de Errores y Validación de Información

| Capa | Archivo | Líneas | Validaciones y Control de Errores |
| :--- | :--- | :--- | :--- |
| **Validación Backend — Login** | `backend/src/controllers/auth.controller.ts` | `L20-L99` | Rechaza campos vacíos, formatos inválidos, caracteres de inyección (`L57`), cuentas inactivas y bloquea por fuerza bruta (`HTTP 400 / 401 / 429`). |
| **Validación Backend — Catálogos** | `backend/src/controllers/catalog.controller.ts` | `L50-L90`, `L257-L304`, `L437-L535` | Regex de placa (`^[A-Z0-9-]+$`), año `1990..actual+1`, odómetro `0..3,500,000`, tarifas `$500..$500,000`, `origen != destino`, `anticipo <= tarifa`, validación `ObjectId` y `404` en `DELETE`. |
| **Validación Backend — Gastos** | `backend/src/controllers/expense.controller.ts` | `L109-L180` | Rangos de coherencia por categoría (Diésel, Fluidos, Viáticos), odómetro incremental, verificación *Magic Bytes* de imagen y manejo de errores `400/404/500`. |
| **Manejo de Errores HTTP + Fallback Red** | `frontend/lib/core/network/api_client.dart` | `L22-L56`, `L72-L78`, `L169-L175` | Timeout controlado, fallback automático entre LAN y emulador (`_sendWithFallback`) y propagación clara del `message` del backend en excepciones. |
| **Distinción Error de Validación vs Caída de Red** | `frontend/lib/core/patterns/expense_submission_strategy.dart` | `L139-L175` | `isServerValidationError`: si el servidor rechaza por validación (monto incoherente, archivo inválido, token), muestra el error al usuario en lugar de ocultarlo en la cola offline. |
| **Validación en Formularios Flutter + Feedback** | `frontend/lib/features/admin/admin_catalogos_view.dart`<br>`frontend/lib/features/chofer/chofer_captura_gasto_screen.dart` | `L140-L176`, `L310-L368`<br>`L70-L85`, `L330-L435` | Resaltado en rojo de campos obligatorios (`showRequiredError`), validación numérica previa al envío y notificaciones flotantes (`SnackBar`) diferenciadas para éxito y error. |
| **Middleware Global de Errores y Rendimiento** | `backend/src/app.ts` | `L16-L75` | Registro ordenado de seguridad, sanitización, rate limit, monitoreo de latencia (`RNF-02 < 2000 ms`) y manejo controlado de rutas inexistentes/errores. |
