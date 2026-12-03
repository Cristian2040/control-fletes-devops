# Pruebas de Aceptación de Usuario (UAT) y Entrega Final — Sprint 10 (S10-04 / S10-05)

**Proyecto:** Tracto Track — Sistema de Gestión para el Autotransporte de Carga (SPF)  
**Sprint:** Sprint 10 — Cierre, Motor de Liquidaciones, Reporte Consolidado, E2E y Entrega  
**Versión de Entrega:** `v1.0.0+1`  
**Fecha:** Diciembre 2026

---

## 1. Matriz de Aceptación de Usuario (UAT — S10-04)

| ID UAT | Historia / Requisito | Escenario de Prueba (Product Owner) | Criterio de Aceptación | Evidencia / Módulo | Resultado |
|--------|----------------------|-------------------------------------|------------------------|--------------------|-----------|
| **UAT-01** | **RF-01 / RNF-04** | Inicio de sesión como `admin` y como `chofer1` / `chofer2`, y validación de rechazo ante campos vacíos o inyección NoSQL. | Autenticación JWT exitosa, redirección por rol (`AdminHomeScreen` vs `ChoferHomeScreen`) y bloqueo anti-fuerza bruta (HTTP 429). | `LoginScreen`, `auth.test.ts`, `security.test.ts` | **APROBADO** |
| **UAT-02** | **RF-02 / US-03** | Registro de gasto de ruta (Diésel, Fluidos, Viáticos) con fotografía obligatoria, odómetro coherente y monto dentro de rangos. | Bloquea guardado sin foto o con montos/odómetros incoherentes; genera folio `#TT-######`. | `ChoferCapturaGastoScreen`, `security_validation_test.dart` | **APROBADO** |
| **UAT-03** | **RF-03 / US-04** | Captura de comprobante en modo sin red (Modo Avión / Offline). | Guarda localmente en `OfflineSyncService` con estado `PENDIENTE SYNC` y cabecera `OFFLINE`. | `OfflineSyncService`, `integration_e2e_test.dart` | **APROBADO** |
| **UAT-04** | **RF-04 / US-05** | Reconexión a internet y envío por lotes hacia MongoDB (`POST /api/expenses/batch-sync`). | Transmite registros pendientes sin duplicados y actualiza el estado a `SINCRONIZADO`. | `OfflineSyncService`, `expense.controller.ts` | **APROBADO** |
| **UAT-05** | **RF-05** | Alta y consulta de Camiones, Choferes, Clientes y Tarifas con selección de ruta en mapa interactivo. | Validación de campos obligatorios (`*`), placas, año (`1990+`), origen distinto a destino y persistencia en MongoDB. | `AdminCatalogosView`, `RouteMapPickerModal` | **APROBADO** |
| **UAT-06** | **RF-05 / US-07** | Despacho de nuevo viaje seleccionando chofer, camión, cliente y tarifa (autocompletado) + seguimiento GPS en vivo. | Genera folio `FL-###`, actualiza estatus de unidad/chofer a `En Ruta` y muestra telemetría GPS + clima Open-Meteo. | `AdminViajesView`, `TripDetailModal`, `trip.controller.ts` | **APROBADO** |
| **UAT-07** | **RF-06 / US-08 / US-08b** | Cotejo de ticket fotográfico en Auditoría en Ruta y dictamen (`Aceptar Gasto` / `Rechazar`). | Actualiza `estadoAuditoria` en MongoDB; bloquea auto-aprobación por rol chofer (HTTP 403). | `AdminAuditoriaView`, `ExpenseDetailModal` | **APROBADO** |
| **UAT-08** | **US-09comp / S9-01** | Captura de foto con cámara o galería y compresión automática previa al envío. | Compresión real verificada (ej. `94 KB → 12 KB`), validación de firma binaria (*Magic Bytes*) en backend. | `ChoferCapturaGastoScreen`, `security.middleware.ts` | **APROBADO** |
| **UAT-09** | **RNF-01 / RNF-02** | Revisión de contraste oscuro en cabina, responsividad teléfono/tablet y latencia de endpoints `< 2000 ms`. | Interfaz de alto contraste legible; middleware RNF-02 confirma respuestas por debajo de 2 segundos. | `AdminTableroView`, `app.ts` | **APROBADO** |
| **UAT-10** | **US-13 / S10-01** | Cálculo automatizado de liquidación por flete (`Anticipo − Gastos Validados`) y cierre (`Marcar Liquidada`). | Solo descuenta tickets con estado `aprobado`; al liquidar marca el viaje como `COMPLETADO` y libera unidad/chofer. | `AdminLiquidacionView`, `GET/PATCH /api/trips/:id/settlement` | **APROBADO** |
| **UAT-11** | **S10-02** | Consulta del Reporte Consolidado de Flotilla agrupado **Por Chofer**, **Por Camión** y **Por Flete**. | Totales globales consistentes, agrupación exacta por operador y placa, y acceso restringido a rol `admin` (RBAC). | `AdminLiquidacionView`, `GET /api/trips/reports/consolidated` | **APROBADO** |

---

## 2. Validación Visual de Liquidación y Auditoría (UAT)

| Auditoría Fotográfica (A-14) | Motor de Liquidaciones (US-13) | Monitoreo GPS en Vivo |
| :---: | :---: | :---: |
| ![Validación de Fotografía](images/admin/Captura%20de%20pantalla%202026-11-26%20231313.png) | ![Liquidación Automatizada US-13](images/admin/Captura%20de%20pantalla%202026-11-26%20231326.png) | ![Monitoreo GPS en Vivo](images/admin/Captura%20de%20pantalla%202026-11-26%20231103.png) |

---

## 3. Lista de Verificación del Build de Entrega (S10-05)

- [x] Compilación limpia de TypeScript del backend (`npm run build` → `backend/dist/server.js`, 0 errores).
- [x] Suites automatizadas del backend superadas al 100% (`auth.test.ts`, `security.test.ts`, `integration_e2e.test.ts`).
- [x] Análisis estático de Flutter (`flutter analyze`) verificado sin errores bloqueantes.
- [x] Suites automatizadas de Flutter superadas al 100% (`widget_test.dart`, `security_validation_test.dart`, `integration_e2e_test.dart`).
- [x] Preparación de artefacto de entrega Android (`flutter build apk --release`).
- [x] Documentación técnica, guía de instalación y galería visual actualizadas y sincronizadas en GitHub.

---

## 4. Aprobación del Product Owner

| Rol | Responsable | Estado | Observaciones |
|-----|-------------|--------|---------------|
| **Product Owner** | Dueño de Flotilla (Transportes Flores S.A.) | **Aprobado para Entrega** | Todos los módulos operativos, seguridad RBAC, telemetría GPS y liquidación US-13 validados. |
| **Equipo de Desarrollo / QA** | Barrios Nava Yair · Hernández Barragán Cristian · Estrella Bautista Felipe · Mendoza Balderas Yaneli | **Release v1.0.0** | Build estable y suites E2E/Seguridad en verde. |
