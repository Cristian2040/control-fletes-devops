# Tracto Track — Sistema de Gestión para el Autotransporte de Carga (SPF)

Aplicación móvil multiplataforma (**Flutter / Dart**) con backend **Node.js + Express + TypeScript** y base de datos **MongoDB**, diseñada para digitalizar la operación integral del autotransporte de carga federal: catálogos, despacho de viajes, navegación y telemetría GPS en tiempo real, captura de gastos con fotografía comprimida (online/offline), auditoría en ruta y motor de liquidaciones automatizadas con reportes consolidados.

---

## Vista Previa del Diseño Final

| Splash Screen | Inicio de Sesión | Panel de Control (Admin) | Ruta y GPS en Vivo (Chofer) |
| :---: | :---: | :---: | :---: |
| ![Splash](docs/images/splash-screen.png) | ![Login](docs/images/login.png) | ![Tablero Admin](docs/images/admin/Captura%20de%20pantalla%202026-11-26%20231029.png) | ![Ruta Chofer](docs/images/chofer/Captura%20de%20pantalla%202026-11-26%20231423.png) |

| Monitoreo GPS en Vivo | Auditoría Fotográfica | Liquidación Automatizada (US-13) | Captura de Gasto (RF-02) |
| :---: | :---: | :---: | :---: |
| ![Monitoreo GPS](docs/images/admin/Captura%20de%20pantalla%202026-11-26%20231103.png) | ![Auditoría](docs/images/admin/Captura%20de%20pantalla%202026-11-26%20231313.png) | ![Liquidación](docs/images/admin/Captura%20de%20pantalla%202026-11-26%20231326.png) | ![Captura Gasto](docs/images/chofer/Captura%20de%20pantalla%202026-11-26%20231501.png) |

> Consulta la galería completa con las **32 pantallas del nuevo diseño** en [docs/frontend.md](docs/frontend.md).

---

## Módulos Principales (Sprints 1 a 10 Completados)

| Módulo | Rol | Funcionalidades Clave | Estado |
|--------|-----|-----------------------|--------|
| **Autenticación y Seguridad** | Admin / Chofer | Login JWT + bcrypt, RBAC anti-bypass, anti-fuerza bruta (HTTP 429), sanitización NoSQL/XSS, selector de red Emulador/LAN | Completado |
| **Chofer en Ruta** | `chofer` | Navegación paso a paso con OpenStreetMap + clima Open-Meteo, telemetría GPS en vivo, captura de gastos con cámara/galería y compresión `US-09comp`, cola Offline-First + sincronización por lotes, bitácora y perfil | Completado |
| **Panel Administrativo** | `admin` | Tablero de control KPI (responsivo teléfono/tablet), gestión de Viajes y monitoreo GPS en vivo, Catálogos Operativos (Camiones, Choferes, Clientes, Tarifas con selector de mapa), Auditoría en Ruta y validación fotográfica | Completado |
| **Liquidaciones y Reportes** | `admin` | Motor de Liquidaciones Automatizadas (`US-13`, S10-01) y Reporte Consolidado de flotilla agrupado **Por Chofer**, **Por Camión** y **Por Flete** (S10-02) | Completado |

---

## Stack Tecnológico

- **Frontend:** Flutter (Dart 3.10+) — `http`, `shared_preferences`, `image_picker`, `flutter_map`, `latlong2`, `geolocator`
- **Backend:** Node.js + Express + **TypeScript 5.6** (`mongoose`, `jsonwebtoken`, `bcrypt`, `cors`, `dotenv`)
- **Base de Datos:** MongoDB (`tracto_track`)
- **Mapas y Clima:** OpenStreetMap + OSRM Routing + Open-Meteo Live (`FreeMapWeatherService`)
- **Seguridad:** JWT + RBAC (`authorizeRoles`), cabeceras de seguridad HTTP (`X-Frame-Options`, `X-Content-Type-Options`, CSP), sanitización anti-NoSQL/XSS, Rate Limiting, bloqueo anti-fuerza bruta y verificación binaria de imágenes (*Magic Bytes*)
- **Offline-First:** `OfflineSyncService` sobre `shared_preferences` con sincronización por lotes `POST /api/expenses/batch-sync`

---

## Estructura del Proyecto

```text
├── backend/              # API REST en TypeScript (Node.js + Express + MongoDB)
│   ├── src/
│   │   ├── config/       # database.ts, seed.ts
│   │   ├── controllers/  # auth, catalog, trip (incl. liquidaciones y reportes), expense
│   │   ├── middlewares/  # auth.middleware.ts (JWT/RBAC), security.middleware.ts
│   │   ├── models/       # user, truck, client, rate, trip, expense
│   │   ├── routes/       # auth, catalog, trip, expense
│   │   ├── services/     # auth.service.ts
│   │   └── strategies/   # jwt.strategy.ts
│   └── test/             # auth.test.ts, security.test.ts, integration_e2e.test.ts
├── frontend/             # App móvil Flutter/Dart
│   ├── lib/
│   │   ├── core/         # api_constants, api_client, free_map_weather_service, offline_sync_service
│   │   ├── data/         # models (user, catalog, trip, expense) & repositories
│   │   ├── features/     # auth/, admin/, chofer/
│   │   └── shared/       # tracto_top_header, route_map_picker_modal, trip_detail_modal, expense_detail_modal
│   └── test/             # widget_test.dart, security_validation_test.dart, integration_e2e_test.dart
└── docs/                 # Documentación técnica completa + galería visual en docs/images/
```

---

## Inicio Rápido

### Backend
```bash
cd backend
npm install
npm run seed                  # Carga datos iniciales en MongoDB
npm run dev                   # Inicia API en http://localhost:3000
npm run build                 # Compila TypeScript a dist/
npm run test:all              # Ejecuta auth + security + integration_e2e
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run                   # Ejecuta en emulador Android o dispositivo físico
flutter test                  # Ejecuta suites de widgets, seguridad e integración E2E
flutter build apk --release   # Genera APK de entrega (S10-05)
```

---

## Documentación

Consulta el [índice de documentación](docs/README.md) para acceder a arquitectura, API REST, modelo de datos, mapa de pantallas con capturas reales, matriz de trazabilidad, UAT del Sprint 10 y registro completo por Sprint.

## Control de Versiones

- **Estrategia:** Gitflow simplificado (`main`, `tracto-track-app`) + Conventional Commits
- **Repositorios:**
  - Principal: `https://github.com/FelipeEstrellaPro/tracto-track.git` (`main`)
  - DevOps Integrado: `https://github.com/Cristian2040/control-fletes-devops.git` (`tracto-track-app`)
