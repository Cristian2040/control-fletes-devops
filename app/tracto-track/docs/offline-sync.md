# Arquitectura Offline-First y Sincronización — Tracto Trak (SPF)

Documenta el funcionamiento de **US-04 (RF-03, Sprint 4)** y **US-05 (RF-04, Sprint 5)**.

## 1. Almacenamiento Local sin Red (US-04 / RF-03)

Cuando el chofer opera en carretera sin cobertura celular (o activa el interruptor **Modo Avión / Offline** en C-02):
1. `CapturaGastoScreen` (C-03) muestra el banner ámbar *"Modo Fuera de Línea"* y cambia el botón a **"Guardar en Dispositivo (Offline)"**.
2. La fotografía del ticket se comprime automáticamente con `ImageCompressorService` (`US-09comp`) para minimizar el uso de almacenamiento local y datos celulares.
3. `ApiClient.registrarGasto()` guarda el comprobante mediante `LocalGastoRepository.guardarGastoOffline()`, que:
   - Genera un folio temporal consecutivo **`#TT-OFF-######`**.
   - Asigna `estadoSincronizacion = 'pendiente'`.
   - Persiste el JSON completo (incluida la fotografía comprimida en Base64) en `LocalGastoStorage` (`shared_preferences`).
4. En C-02 y C-05, los comprobantes pendientes aparecen priorizados en la parte superior con insignia ámbar **`PENDIENTE`**.

## 2. Detección de Reconexión y Envío por Lotes (US-05 / RF-04)

- **Servicio en Segundo Plano (`iniciarAutoSincronizacion`)**: Un `Timer.periodic` en `ApiClient` vigila periódicamente si hay conectividad y comprobantes pendientes en `LocalGastoRepository`.
- **Sincronización Manual y por Reconexión**:
  - Al restaurar el estado **`ONLINE`** o presionar **`Sincronizar ahora`** (en C-02 o C-05), se invoca `ApiClient.sincronizarPendientes()`.
  - `pendientesNotifier` e `isOnlineNotifier` (`ValueNotifier`) notifican en tiempo real a la interfaz.

## 3. Control de Concurrencia e Idempotencia

Para evitar duplicados o colisiones de folios al reconectar:
1. **Candado en Cliente (`_sincronizandoPendientes`)**: Impide ejecutar dos procesos de sincronización simultáneos si el usuario pulsa el botón mientras el servicio en segundo plano ya está transmitiendo.
2. **Idempotencia en Backend (`folioOffline`)**: El cliente envía `folioOffline: "#TT-OFF-######"`. Si el servidor detecta que ese `folioOffline` ya existe para el usuario, responde `200 OK` con el registro existente en lugar de duplicarlo.
3. **Reintento ante colisión `E11000`**: `gastoController.js` incluye un bucle de hasta 5 reintentos al generar el folio oficial `#TT-######`.
4. **Confirmación y Cambio de Estado**: Al recibir `201 Created` (o `200 OK`), `LocalGastoRepository.marcarComoSincronizado(id, nuevoFolio)` reemplaza el folio temporal por el folio oficial de MongoDB y cambia la insignia a verde **`SINCRONIZADO`**.
