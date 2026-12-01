# Tracto Trak — Sistema de Gestión para el Autotransporte de Carga (SPF)

Aplicación móvil multiplataforma (Android/iOS) desarrollada en **Flutter** con backend **Node.js/Express** y base de datos **MongoDB**, diseñada para digitalizar el control operativo y financiero del autotransporte de carga federal.

## Módulos principales

| Módulo | Rol | Pantallas | Estado |
|--------|-----|-----------|--------|
| Autenticación | Chofer / Dueño | C-01, A-01, Registro | Implementado (Sprints 1–2) |
| Chofer en Ruta | Operador | C-02 a C-06 | Implementado (Sprints 3–5, 9) |
| Panel Administrativo | Dueño de Flota | A-02 a A-14, A-17 | Implementado (Sprints 6–9) |
| Liquidación Automatizada | Dueño de Flota | A-15, A-16 | Pendiente (Sprint 10) |
| Taller / Mecánica | Operador / Admin | Lista, Formulario, Detalle | Implementado |

## Stack tecnológico

- **Frontend:** Flutter (Dart) — Android e iOS (`http`, `shared_preferences`, `image_picker`, `image`)
- **Backend:** Node.js + Express (API REST con `helmet`, `cors`, `morgan`)
- **Base de datos:** MongoDB con Mongoose (`spf_autotransporte`)
- **Autenticación:** JWT (`jsonwebtoken`) + contraseñas cifradas con `bcryptjs` (RNF-04)
- **Offline-First & Sync:** Persistencia embebida (`LocalGastoStorage` / `LocalGastoRepository` sobre `shared_preferences`) con sincronización automática y manual por lotes (US-04, US-05)
- **Evidencia Fotográfica:** Captura real con cámara y galería (`image_picker`) + compresión automática JPEG (`ImageCompressorService`, US-09comp) + adaptador de almacenamiento `backend/uploads/` (S-04)

## Estructura del proyecto

```text
├── backend/          # API REST (Node.js + Express + MongoDB + Jest)
│   ├── src/
│   │   ├── config/       # Variables de entorno y conexión a MongoDB
│   │   ├── controllers/  # auth, gasto, catalogo, viaje, mecanica
│   │   ├── middlewares/  # JWT (auth.js) y errorHandler.js
│   │   ├── models/       # Usuario, Camion, Chofer, Cliente, Tarifa, Viaje, Gasto, OrdenMecanica
│   │   ├── routes/       # health, auth, gastos, catalogos, viajes, mecanica
│   │   ├── services/     # imageStorageService (S-04 / US-09comp)
│   │   └── strategies/   # Patrón P3 Strategy de validación de gastos
│   └── test/         # 8 suites de pruebas Jest + Supertest (68 tests)
├── frontend/         # App móvil (Flutter/Dart)
│   ├── lib/
│   │   ├── core/         # constants, network (ApiClient), routes, services, theme
│   │   ├── data/         # datasources, models, repositories
│   │   ├── features/     # auth, chofer, admin, mecanica
│   │   └── shared/       # widgets compartidos (OnlineIndicator, StatusBadge)
│   └── test/         # 7 suites de pruebas Flutter (63 tests)
└── docs/             # Documentación técnica completa
    └── context/      # PDFs fuente de especificación (NO modificar)
```

## Inicio rápido

### Backend
```bash
cd backend
cp .env.example .env          # Configurar variables de entorno (PORT, MONGODB_URI, JWT_SECRET)
npm install
npm run dev                   # Inicia el servidor con nodemon en http://localhost:3000
npm test                      # Ejecuta las 8 suites / 68 pruebas con Jest + MongoMemoryServer
npx jest --coverage           # Ejecuta pruebas con reporte de cobertura
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run                   # Ejecuta la app en emulador Android (10.0.2.2:3000) o dispositivo físico
flutter test                  # Ejecuta las 7 suites / 63 pruebas unitarias y de widgets
```

## Documentación

Consulta el [índice de documentación](docs/README.md) para acceder a la arquitectura, referencia de la API REST, modelos de datos, trazabilidad RF/RNF/US, flujo offline-sync, guía de pruebas, instalación y registro por Sprint.

## Control de versiones

- **Estrategia:** Gitflow simplificado (`main`, `tracto-track-app`, ramas `feature/*`, `fix/*`)
- **Commits:** Conventional Commits (`tipo(alcance): descripción`)
- **Repositorios:**
  - Principal: `https://github.com/FelipeEstrellaPro/tracto-track.git` (rama `main`)
  - DevOps Integrado: `https://github.com/Cristian2040/control-fletes-devops.git` (rama `tracto-track-app`)
