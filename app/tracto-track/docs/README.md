# Documentación — Tracto Track (SPF)

Índice centralizado de la documentación técnica, funcional y visual del proyecto (actualizado al **Sprint 10 — Release v1.0.0**).

## Documentos Técnicos

| Documento | Descripción |
|-----------|-------------|
| [arquitectura.md](arquitectura.md) | Capas, comunicación REST/JWT, seguridad, telemetría GPS, mapas y patrones aplicados |
| [api.md](api.md) | Referencia completa de la API REST en TypeScript (`/api/auth`, `/api/catalogs`, `/api/trips`, `/api/expenses`) |
| [modelo-de-datos.md](modelo-de-datos.md) | Esquemas MongoDB/Mongoose (`User`, `Truck`, `Client`, `Rate`, `Trip`, `Expense`) |
| [frontend.md](frontend.md) | Catálogo completo de pantallas Flutter con **galería visual del nuevo diseño (`docs/images/`)** |
| [trazabilidad.md](trazabilidad.md) | Matriz completa RF/RNF/US → pantallas → endpoints → pruebas automatizadas |
| [validacion-caracteristicas.md](validacion-caracteristicas.md) | Validación punto por punto de las 7 características obligatorias y patrones `P1/P2/P3` con archivo y líneas exactas |
| [offline-sync.md](offline-sync.md) | Arquitectura Offline-First (`OfflineSyncService`) y sincronización por lotes (`batch-sync`) |
| [pruebas.md](pruebas.md) | Estrategia QA: pruebas de autenticación, seguridad, integración E2E y cobertura |
| [uat-sprint10.md](uat-sprint10.md) | Pruebas de Aceptación de Usuario (UAT · S10-04) y checklist del Build de Entrega (S10-05) |
| [instalacion.md](instalacion.md) | Requisitos, instalación local, emulador, dispositivo físico en LAN y generación de APK release |
| [git-workflow.md](git-workflow.md) | Estrategia de ramas, Conventional Commits y sincronización de repositorios |
| [decisiones.md](decisiones.md) | Supuestos de partida y decisiones de arquitectura |
| [sprints.md](sprints.md) | Historial completo de entregables del Sprint 1 al Sprint 10 |

## Recursos Visuales y Documentos Fuente

- **`images/`**: Capturas oficiales del diseño final de producción (`splash-screen.png`, `login.png`, `admin/` y `chofer/`), integradas en [README.md](../README.md), [frontend.md](frontend.md) y [uat-sprint10.md](uat-sprint10.md).
- **`context/`** *(solo lectura, no modificar)*:
  - `DISEÑO Y DOCUMENTACIÓN DE INTERFACES MÓVILES.pdf`
  - `Selección de Framework y Estrategia de Versionamiento.pdf`
