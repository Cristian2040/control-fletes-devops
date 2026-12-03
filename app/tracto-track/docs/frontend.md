# Mapa de Pantallas y Galería del Nuevo Diseño — Tracto Track (Flutter)

Documentación visual y técnica de todas las vistas implementadas en `frontend/lib/`, integrando las **capturas oficiales del diseño final** ubicadas en `docs/images/`.

---

## 1. Acceso y Configuración de Red

| Splash Screen (`main.dart`) | Inicio de Sesión (`features/auth/login_screen.dart`) |
| :---: | :---: |
| ![Splash Screen](images/splash-screen.png) | ![Inicio de Sesión](images/login.png) |
| Pantalla de bienvenida con logotipo oficial de Tracto Track e inicialización de sesión y configuración de red (`ApiConstants.loadSavedConfig()`). | Autenticación unificada por usuario/correo y contraseña con validación estricta anti-inyección, opción *"Recuérdame"* y selector de red **Emulador / Local vs Dispositivo Físico (LAN)**. |

---

## 2. Módulo Administrador — Dueño de Flotilla (`features/admin/`)

Contenedor principal: `AdminHomeScreen` (`admin_home_screen.dart`) con barra de navegación inferior de 6 módulos (**Tablero, Viajes, Catálogos, Auditoría, Liquidación, Perfil**) y cabecera global reactiva `TractoTopHeader` (`ONLINE` / `OFFLINE`).

### 2.1 Tablero, Viajes y Monitoreo GPS en Vivo

| A-02 · Panel de Control (`admin_tablero_view.dart`) | A-03 · Módulo de Viajes y Fletes (`admin_viajes_view.dart`) | A-04 · Asignar Nuevo Viaje (`admin_viajes_view.dart`) |
| :---: | :---: | :---: |
| ![A-02 Tablero](images/admin/Captura%20de%20pantalla%202026-11-26%20231029.png) | ![A-03 Viajes](images/admin/Captura%20de%20pantalla%202026-11-26%20231040.png) | ![A-04 Asignar Viaje](images/admin/Captura%20de%20pantalla%202026-11-26%20231147.png) |
| KPIs en tiempo real (`Viajes Activos`, `Tickets Auditoría`, `Unidades Flota`) y accesos directos a los módulos (`RNF-01`). | Control de despachos con filtros (`Todos`, `Pendientes`, `En Curso`, `Completados`) y botón `+ Asignar`. | Desplegables de chofer, camión, cliente y tarifa de catálogo que autocompleta origen, destino, tarifa y anticipo (`RF-05`, `US-07`). |

| Monitoreo GPS en Vivo — En Curso (`shared/trip_detail_modal.dart`) | Monitoreo GPS — Viaje Completado (`shared/trip_detail_modal.dart`) |
| :---: | :---: |
| ![Monitoreo En Curso](images/admin/Captura%20de%20pantalla%202026-11-26%20231103.png) | ![Monitoreo Completado](images/admin/Captura%20de%20pantalla%202026-11-26%20231111.png) |
| Telemetría GPS en vivo del operador, distancia restante, ETA, ruta OpenStreetMap y clima en vivo Open-Meteo. | Confirmación visual de llegada al destino al 100%, estatus `COMPLETADO` y datos de unidad y operador. |

### 2.2 Catálogos Operativos y Altas (`admin_catalogos_view.dart` · RF-05)

| A-05 · Catálogo de Camiones | A-09 · Alta de Camión / Unidad | A-06 · Catálogo de Choferes | A-10 · Alta de Chofer / Operador |
| :---: | :---: | :---: | :---: |
| ![Camiones](images/admin/Captura%20de%20pantalla%202026-11-26%20231159.png) | ![Alta Camión](images/admin/Captura%20de%20pantalla%202026-11-26%20231207.png) | ![Choferes](images/admin/Captura%20de%20pantalla%202026-11-26%20231214.png) | ![Alta Chofer](images/admin/Captura%20de%20pantalla%202026-11-26%20231219.png) |

| A-07 · Catálogo de Clientes | A-11 · Alta de Cliente | A-08 · Catálogo de Tarifas | A-12 · Alta de Tarifa de Ruta |
| :---: | :---: | :---: | :---: |
| ![Clientes](images/admin/Captura%20de%20pantalla%202026-11-26%20231225.png) | ![Alta Cliente](images/admin/Captura%20de%20pantalla%202026-11-26%20231232.png) | ![Tarifas](images/admin/Captura%20de%20pantalla%202026-11-26%20231239.png) | ![Alta Tarifa](images/admin/Captura%20de%20pantalla%202026-11-26%20231245.png) |

| Selector Interactivo de Ruta en Mapa (`shared/route_map_picker_modal.dart`) |
| :---: |
| ![Mapa de Ruta Exacta](images/admin/Captura%20de%20pantalla%202026-11-26%20231300.png) |
| Buscador de direcciones y selección directa de Origen (azul) y Destino (verde) sobre OpenStreetMap con cálculo automático de distancia OSRM. |

### 2.3 Auditoría en Ruta, Liquidaciones y Perfil de Administrador

| A-13 · Auditoría en Ruta (`admin_auditoria_view.dart`) | A-14 · Validación de Fotografía (`shared/expense_detail_modal.dart`) | A-15/A-16 · Liquidación Automatizada (`admin_liquidacion_view.dart`) | A-17 · Perfil Admin (`admin_home_screen.dart`) |
| :---: | :---: | :---: | :---: |
| ![Auditoría](images/admin/Captura%20de%20pantalla%202026-11-26%20231308.png) | ![Validación Foto](images/admin/Captura%20de%20pantalla%202026-11-26%20231313.png) | ![Liquidación](images/admin/Captura%20de%20pantalla%202026-11-26%20231326.png) | ![Perfil Admin](images/admin/Captura%20de%20pantalla%202026-11-26%20231334.png) |
| Lista en tiempo real de comprobantes por revisar (`RF-06`) con filtro `Ver todos`. | Detalle completo del comprobante, evidencia comprimida (`US-09comp`) y botones `Rechazar` / `Aceptar Gasto` (`US-08`, `US-08b`). | Motor de liquidación (`US-13`, `S10-01`) con filtros de estatus, desglose, botón **`Reporte`** consolidado por chofer/camión (`S10-02`) y cierre de liquidación. | Identidad del Dueño de Flotilla y cierre seguro de sesión JWT. |

---

## 3. Módulo Chofer — Operador en Ruta (`features/chofer/`)

Contenedor principal: `ChoferHomeScreen` (`chofer_home_screen.dart`) con navegación inferior de 4 secciones (**Ruta, Viajes, Mis Gastos, Mi Perfil**) y diseño oscuro de alto contraste optimizado para cabina (`RNF-01`).

### 3.1 Ruta Activa, Navegación GPS y Clima en Carretera

| C-02 · Ruta Activa (`chofer_ruta_view.dart`) | Navegación Ampliada e Indicaciones (`shared/trip_detail_modal.dart`) | Clima en Ruta y Finalizar Viaje (`shared/trip_detail_modal.dart`) |
| :---: | :---: | :---: |
| ![Ruta Chofer](images/chofer/Captura%20de%20pantalla%202026-11-26%20231423.png) | ![Navegación Ampliada](images/chofer/Captura%20de%20pantalla%202026-11-26%20231443.png) | ![Clima y Finalizar](images/chofer/Captura%20de%20pantalla%202026-11-26%20231449.png) |
| Flete activo, unidad, odómetro, próxima maniobra, mapa en vivo y acceso rápido `+ Registrar Gasto`. | Mapa de navegación paso a paso con distancia restante, tiempo estimado y listado de próximas maniobras. | Pronóstico de clima en origen y destino (Open-Meteo Live), datos del flete y botón `Finalizar Viaje`. |

### 3.2 Captura de Gasto con Cámara Real y Mis Viajes Asignados

| C-03 · Captura de Gasto (`chofer_captura_gasto_screen.dart`) | Selector de Cámara / Galería (`US-09comp`) | Mis Viajes Asignados (`chofer_viajes_view.dart`) | Navegación desde Mis Viajes | Detalle de Viaje y Clima |
| :---: | :---: | :---: | :---: | :---: |
| ![Captura Gasto](images/chofer/Captura%20de%20pantalla%202026-11-26%20231501.png) | ![Cámara y Galería](images/chofer/Captura%20de%20pantalla%202026-11-26%20231512.png) | ![Mis Viajes](images/chofer/Captura%20de%20pantalla%202026-11-26%20231521.png) | ![Nav Viajes](images/chofer/Captura%20de%20pantalla%202026-11-26%20231529.png) | ![Detalle Viajes](images/chofer/Captura%20de%20pantalla%202026-11-26%20231536.png) |

### 3.3 Bitácora de Gastos, Detalle de Comprobantes y Perfil de Operador

| C-05 · Bitácora de Gastos (`chofer_mis_gastos_view.dart`) | Detalle de Ticket — Pendiente | Detalle de Ticket — Aprobado | C-06 · Perfil de Operador (`chofer_home_screen.dart`) |
| :---: | :---: | :---: | :---: |
| ![Bitácora](images/chofer/Captura%20de%20pantalla%202026-11-26%20231543.png) | ![Ticket Pendiente](images/chofer/Captura%20de%20pantalla%202026-11-26%20231548.png) | ![Ticket Aprobado](images/chofer/Captura%20de%20pantalla%202026-11-26%20231554.png) | ![Perfil Chofer](images/chofer/Captura%20de%20pantalla%202026-11-26%20231600.png) |
