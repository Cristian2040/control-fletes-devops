# Mapa de Pantallas Frontend (Flutter) — Tracto Trak (SPF)

Todas las rutas se encuentran centralizadas en `frontend/lib/core/routes/app_routes.dart`.

## Módulo Chofer (C-01 a C-06)

| Código | Pantalla | Ruta | Archivo / Widget | Referencia | Estado |
|--------|----------|------|------------------|------------|--------|
| **C-01** | Inicio de sesión – Chofer | `/` | `features/auth/screens/login_screen.dart` (`LoginScreen`) | RNF-04 | Implementado |
| **C-02** | Ruta – Inicio del chofer | `/chofer/home` | `features/chofer/screens/ruta_screen.dart` (`RutaScreen`) | RF-02, US-04, US-05 | Implementado |
| **C-03** | Captura de Gasto en Ruta | `/chofer/gasto` | `features/chofer/screens/captura_gasto_screen.dart` (`CapturaGastoScreen`) | RF-02, US-03, US-09comp | Implementado |
| **C-04** | Registro Procesado | `/chofer/registro` | `features/chofer/screens/registro_procesado_screen.dart` (`RegistroProcesadoScreen`) | RF-02, US-04 | Implementado |
| **C-05** | Bitácora – Mis Gastos | `/chofer/bitacora` | `features/chofer/screens/mis_gastos_screen.dart` (`MisGastosScreen`) | RF-02, US-05 | Implementado |
| **C-06** | Perfil de Operador | `/chofer/perfil` | `features/chofer/screens/perfil_chofer_screen.dart` (`PerfilChoferScreen`) | RNF-04 | Implementado |

## Módulo Administrador (A-01 a A-17)

| Código | Pantalla | Ruta | Archivo / Widget | Referencia | Estado |
|--------|----------|------|------------------|------------|--------|
| **A-01** | Inicio de sesión – Dueño | `/` | `features/auth/screens/login_screen.dart` (`LoginScreen`) | RNF-04 | Implementado |
| **A-02** | Tablero – Panel de Control | `/admin/home` | `features/admin/screens/tablero_screen.dart` (`TableroScreen`) | RNF-01, RF-05, RF-06, US-13 | Implementado |
| **A-03** | Módulo de Viajes y Fletes | `/admin/viajes` | `features/admin/screens/viajes_screen.dart` (`ViajesScreen`) | RF-05, US-07 | Implementado |
| **A-04** | Asignación de Viaje | `/admin/asignacion` | `features/admin/screens/asignacion_viaje_screen.dart` (`AsignacionViajeScreen`) | RF-05, US-07 | Implementado |
| **A-05..A-08** | Catálogos (Camiones, Choferes, Clientes, Tarifas) | `/admin/catalogos` | `features/admin/screens/catalogos_screen.dart` (`CatalogosScreen`) | RF-05 | Implementado |
| **A-09** | Alta en Catálogo – Camiones | `/admin/alta/camion` | `features/admin/screens/alta_camion_screen.dart` (`AltaCamionScreen`) | RF-05 | Implementado |
| **A-10** | Alta en Catálogo – Choferes | `/admin/alta/chofer` | `features/admin/screens/alta_chofer_screen.dart` (`AltaChoferScreen`) | RF-05 | Implementado |
| **A-11** | Alta en Catálogo – Clientes | `/admin/alta/cliente` | `features/admin/screens/alta_cliente_screen.dart` (`AltaClienteScreen`) | RF-05 | Implementado |
| **A-12** | Alta en Catálogo – Tarifas | `/admin/alta/tarifa` | `features/admin/screens/alta_tarifa_screen.dart` (`AltaTarifaScreen`) | RF-05 | Implementado |
| **A-13** | Auditoría en Ruta | `/admin/auditoria` | `features/admin/screens/auditoria_screen.dart` (`AuditoriaScreen`) | RF-06 | Implementado |
| **A-14** | Validación de Fotografía | `/admin/validacion` | `features/admin/screens/validacion_fotografia_screen.dart` (`ValidacionFotografiaScreen`) | US-08, US-08b, US-09comp | Implementado |
| **A-15** | Liquidación – Selector | `/admin/liquidacion` | `AdminPlaceholderScreen` | US-13 | Sprint 10 |
| **A-16** | Liquidación – Resumen | `/admin/liquidacion/resumen` | `AdminPlaceholderScreen` | US-13 | Sprint 10 |
| **A-17** | Perfil de Administrador | `/admin/perfil` | `features/admin/screens/perfil_admin_screen.dart` (`PerfilAdminScreen`) | RNF-02, RNF-04 | Implementado |

## Módulo Mecánica y Registro

- **Registro de Usuarios**: `/register` → `features/auth/screens/register_screen.dart`
- **Órdenes de Mecánica**: `/mecanica`, `/mecanica/nueva`, `/mecanica/detalle` → `features/mecanica/screens/`
