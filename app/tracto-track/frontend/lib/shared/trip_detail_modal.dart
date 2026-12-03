import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../core/network/free_map_weather_service.dart';
import '../data/models/trip_model.dart';
import '../data/repositories/trip_repository.dart';

/// Muestra una hoja modal con dos modos distintos según el rol:
/// 1) MODO CHOFER (`isAdminMonitor: false`):
///    - Navegación giro a giro estilo Uber Driver (`Banner verde superior con la siguiente maniobra`,
///      lista de próximas indicaciones carreteras, botón para avanzar/seguir GPS en vivo y transmisión
///      automática de posición GPS a MongoDB).
/// 2) MODO DUEÑO DE FLOTILLA (`isAdminMonitor: true`):
///    - Centro de Monitoreo Satelital en Vivo: muestra por dónde va el chofer en el mapa,
///      su porcentaje de avance, cuántos kilómetros y tiempo estimado le faltan para llegar,
///      por qué tramo/autopista circula actualmente y actualización automática cada 8 segundos.
Future<TripItem?> showTripDetailModal(
  BuildContext context, {
  required TripItem trip,
  bool isAdminMonitor = false,
  Future<TripItem> Function(String newStatus)? onUpdateStatus,
}) {
  return showModalBottomSheet<TripItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF101216),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return DraggableScrollableSheet(
        initialChildSize: 0.90,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        expand: false,
        builder: (_, scrollController) {
          return _TripDetailSheetContent(
            trip: trip,
            isAdminMonitor: isAdminMonitor,
            scrollController: scrollController,
            onUpdateStatus: onUpdateStatus,
          );
        },
      );
    },
  );
}

class _TripDetailSheetContent extends StatefulWidget {
  final TripItem trip;
  final bool isAdminMonitor;
  final ScrollController scrollController;
  final Future<TripItem> Function(String newStatus)? onUpdateStatus;

  const _TripDetailSheetContent({
    required this.trip,
    required this.isAdminMonitor,
    required this.scrollController,
    this.onUpdateStatus,
  });

  @override
  State<_TripDetailSheetContent> createState() =>
      _TripDetailSheetContentState();
}

class _TripDetailSheetContentState extends State<_TripDetailSheetContent> {
  final MapController _mapController = MapController();
  final TripRepository _tripRepository = TripRepository();

  bool _isUpdating = false;
  bool _isLoadingRouteAndWeather = true;
  late TripItem _currentTrip;
  TripRouteAndWeatherData? _routeWeatherData;

  // Estado de navegación estilo Uber para el Chofer
  int _currentStepIndex = 0;
  StreamSubscription<Position>? _gpsStreamSub;

  // Timer de monitoreo en vivo para el Dueño de Flotilla
  Timer? _adminMonitorTimer;

  @override
  void initState() {
    super.initState();
    _currentTrip = widget.trip;
    _loadRouteAndWeather();

    if (widget.isAdminMonitor) {
      // El Dueño de la Flotilla consulta cada 8 segundos por dónde va el chofer
      _adminMonitorTimer = Timer.periodic(
        const Duration(seconds: 8),
        (_) => _refreshAdminLiveMonitoring(),
      );
    } else {
      // El Chofer escucha su GPS en vivo mientras avanza
      _startDriverLiveGpsTracking();
    }
  }

  @override
  void dispose() {
    _gpsStreamSub?.cancel();
    _adminMonitorTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRouteAndWeather() async {
    setState(() => _isLoadingRouteAndWeather = true);
    try {
      LatLng? savedDriverPos;
      if (_currentTrip.currentLat != null && _currentTrip.currentLng != null) {
        savedDriverPos = LatLng(
          _currentTrip.currentLat!,
          _currentTrip.currentLng!,
        );
      }

      LatLng? exactOrigin;
      if (_currentTrip.origenLat != null && _currentTrip.origenLng != null) {
        exactOrigin = LatLng(_currentTrip.origenLat!, _currentTrip.origenLng!);
      }
      LatLng? exactDest;
      if (_currentTrip.destinoLat != null && _currentTrip.destinoLng != null) {
        exactDest = LatLng(_currentTrip.destinoLat!, _currentTrip.destinoLng!);
      }

      final data = await FreeMapWeatherService.loadTripRouteAndWeather(
        origenCity: _currentTrip.origen,
        destinoCity: _currentTrip.destino,
        exactOriginCoords: exactOrigin,
        exactDestCoords: exactDest,
        overrideDriverPosition:
            (widget.isAdminMonitor || !_currentTrip.isPendiente)
                ? savedDriverPos
                : null,
        // Si el viaje está PENDIENTE (antes de iniciarlo), traza siempre desde el Origen oficial del viaje
        tryDeviceGps: !widget.isAdminMonitor && !_currentTrip.isPendiente,
      );

      if (!mounted) return;
      setState(() {
        _routeWeatherData = data;
        _isLoadingRouteAndWeather = false;
      });

      // Si es el chofer, transmitir su telemetría inicial al servidor para que el dueño lo vea
      if (!widget.isAdminMonitor) {
        _transmitDriverTelemetryToBackend(data);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _routeWeatherData == null) return;
        try {
          final bounds = LatLngBounds.fromPoints(
            _routeWeatherData!.routePolyline,
          );
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(36),
            ),
          );
        } catch (_) {}
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingRouteAndWeather = false);
      }
    }
  }

  /// Suscripción GPS del chofer para ir actualizando indicaciones estilo Uber mientras avanza.
  Future<void> _startDriverLiveGpsTracking() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }

      _gpsStreamSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 150, // Cada 150 metros recalcula maniobra y avisa al dueño
        ),
      ).listen((pos) async {
        if (!mounted) return;
        final liveCoords = LatLng(pos.latitude, pos.longitude);
        final updatedRoute =
            await FreeMapWeatherService.loadTripRouteAndWeather(
          origenCity: _currentTrip.origen,
          destinoCity: _currentTrip.destino,
          overrideDriverPosition: liveCoords,
          tryDeviceGps: false,
        );
        if (!mounted) return;
        setState(() {
          _routeWeatherData = updatedRoute;
          _currentStepIndex = 0;
        });
        _transmitDriverTelemetryToBackend(updatedRoute);
      });
    } catch (_) {}
  }

  /// Permite al chofer avanzar al siguiente tramo/maniobra (útil también para probar en escritorio/emulador)
  /// y transmite en vivo su nueva ubicación al Dueño de la Flotilla.
  Future<void> _advanceDriverToNextManeuver() async {
    final data = _routeWeatherData;
    if (data == null || data.turnByTurnSteps.isEmpty) return;

    final nextIdx =
        (_currentStepIndex + 1).clamp(0, data.turnByTurnSteps.length - 1);
    final targetStep = data.turnByTurnSteps[nextIdx];

    setState(() {
      _currentStepIndex = nextIdx;
    });

    try {
      _mapController.move(targetStep.location, 10.5);
    } catch (_) {}

    // Recalcular cuánto le falta desde este nuevo punto y enviarlo al Dueño de Flotilla
    final updatedData = await FreeMapWeatherService.loadTripRouteAndWeather(
      origenCity: _currentTrip.origen,
      destinoCity: _currentTrip.destino,
      overrideDriverPosition: targetStep.location,
      tryDeviceGps: false,
    );

    if (!mounted) return;
    setState(() {
      _routeWeatherData = updatedData;
      _currentStepIndex = 0;
    });
    await _transmitDriverTelemetryToBackend(updatedData);
  }

  Future<void> _transmitDriverTelemetryToBackend(
    TripRouteAndWeatherData data,
  ) async {
    final activeStep = data.turnByTurnSteps.isNotEmpty
        ? data.turnByTurnSteps[
            _currentStepIndex.clamp(0, data.turnByTurnSteps.length - 1)]
        : null;

    final updatedTrip = await _tripRepository.updateLiveTelemetry(
      tripId: _currentTrip.id,
      currentLat: data.currentLocation.latitude,
      currentLng: data.currentLocation.longitude,
      remainingKm: data.remainingDistanceKm,
      remainingMinutes: data.remainingDurationHours * 60.0,
      nextInstruction:
          activeStep?.instruction ?? 'Circulando hacia ${data.destinationLabel}',
    );

    if (updatedTrip != null && mounted) {
      setState(() {
        _currentTrip = updatedTrip;
      });
    }
  }

  /// Para el Dueño de Flotilla: consulta en segundo plano la última ubicación y km restantes del chofer
  Future<void> _refreshAdminLiveMonitoring() async {
    try {
      final allTrips = await _tripRepository.fetchTrips();
      final match = allTrips.where((t) => t.id == _currentTrip.id).toList();
      if (match.isEmpty || !mounted) return;

      final latestTrip = match.first;
      setState(() {
        _currentTrip = latestTrip;
      });

      if (latestTrip.currentLat != null && latestTrip.currentLng != null) {
        final driverPos = LatLng(
          latestTrip.currentLat!,
          latestTrip.currentLng!,
        );
        final updatedData = await FreeMapWeatherService.loadTripRouteAndWeather(
          origenCity: latestTrip.origen,
          destinoCity: latestTrip.destino,
          overrideDriverPosition: driverPos,
          tryDeviceGps: false,
        );
        if (!mounted) return;
        setState(() {
          _routeWeatherData = updatedData;
        });
      }
    } catch (_) {}
  }

  String _formatMoney(num val) {
    final intVal = val.round();
    final str = intVal.toString();
    if (str.length > 3) {
      final thousands = str.substring(0, str.length - 3);
      final hundreds = str.substring(str.length - 3);
      return '\$$thousands,$hundreds MXN';
    }
    return '\$$str MXN';
  }

  String _formatRemainingTime(double hours) {
    final totalMinutes = (hours * 60).round();
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${h}h ${m}m';
  }

  (Color bg, Color text, String label) _statusStyle(TripItem t) {
    if (t.isPendiente) {
      return (
        const Color(0xFF281A05),
        const Color(0xFFF3B33D),
        'PENDIENTE',
      );
    }
    if (t.isCompletado) {
      return (
        const Color(0xFF082218),
        const Color(0xFF23D18B),
        'COMPLETADO',
      );
    }
    return (
      const Color(0xFF0E1D3A),
      const Color(0xFF5997FF),
      'EN CURSO',
    );
  }

  Future<void> _changeStatus(String newStatus) async {
    if (widget.onUpdateStatus == null) return;
    setState(() => _isUpdating = true);
    try {
      final updated = await widget.onUpdateStatus!(newStatus);
      if (!mounted) return;
      // Si acaba de iniciar el viaje (pasa de PENDIENTE a EN CURSO),
      // permanece en el mapa de navegación activo en lugar de cerrar el modal
      if (newStatus.toUpperCase() == 'EN CURSO') {
        setState(() {
          _currentTrip = updated;
          _isUpdating = false;
        });
        await _loadRouteAndWeather();
        return;
      }
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF2B1216),
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _currentTrip;
    final (badgeBg, badgeCol, badgeText) = _statusStyle(t);

    return SafeArea(
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barra indicadora superior del BottomSheet
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // Cabecera diferenciada: Modo Chofer (Navegación estilo Uber) vs Modo Dueño (Monitoreo de Unidad)
            Row(
              children: [
                Image.asset(
                  'logos/logo-simple-sin-fondo.png',
                  height: 28,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isAdminMonitor
                            ? 'Monitoreo en Vivo · ${t.folio}'
                            : 'Navegación en Ruta · ${t.folio}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isAdminMonitor
                            ? 'Operador: ${t.choferNombre} · Unidad ${t.unidadPlaca}'
                            : '${t.origen} → ${t.destino} (${t.cliente})',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ================================================================
            // MODO 1 (SOLO CHOFER Y SOLO SI NO ESTÁ COMPLETADO):
            // BANNER DE INDICACIÓN GIRO A GIRO ESTILO UBER
            // ================================================================
            if (!widget.isAdminMonitor &&
                !t.isCompletado &&
                _routeWeatherData != null &&
                _routeWeatherData!.turnByTurnSteps.isNotEmpty) ...[
              _buildUberDriverTurnBanner(_routeWeatherData!),
              const SizedBox(height: 12),
            ],

            // ================================================================
            // MODO 2 (SOLO DUEÑO DE FLOTILLA): TELEMETRÍA DE MONITOREO EN VIVO
            // ================================================================
            if (widget.isAdminMonitor && _routeWeatherData != null) ...[
              _buildOwnerLiveMonitoringCard(_routeWeatherData!, t),
              const SizedBox(height: 12),
            ],

            // ================================================================
            // MAPA INTERACTIVO (OPENSTREETMAP 100% GRATUITO + OSRM)
            // ================================================================
            Container(
              height: 245,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF151821),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _isLoadingRouteAndWeather
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Color(0xFF5997FF),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.isAdminMonitor
                                  ? 'Localizando unidad del chofer en ruta...'
                                  : 'Calculando indicaciones estilo Uber y clima...',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _buildInteractiveMap(),
              ),
            ),
            const SizedBox(height: 14),

            // ================================================================
            // LISTA DE PRÓXIMAS INDICACIONES (SOLO PARA EL CHOFER Y SI NO ESTÁ COMPLETADO)
            // ================================================================
            if (!widget.isAdminMonitor &&
                !t.isCompletado &&
                _routeWeatherData != null &&
                _routeWeatherData!.turnByTurnSteps.length > 1) ...[
              _buildUpcomingManeuversList(_routeWeatherData!),
              const SizedBox(height: 16),
            ],

            // ================================================================
            // PRONÓSTICO DE CLIMA EN RUTA (OPEN-METEO API 100% GRATUITA)
            // ================================================================
            if (_routeWeatherData != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isAdminMonitor
                        ? 'CLIMA EN LA UBICACIÓN DEL CHOFER Y DESTINO'
                        : 'PRONÓSTICO DE CLIMA EN TU RUTA',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  Text(
                    'Open-Meteo Live',
                    style: TextStyle(
                      color: const Color(0xFF23D18B).withValues(alpha: 0.8),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _WeatherCard(
                      badgeLabel: widget.isAdminMonitor
                          ? 'DONDE VA EL CHOFER'
                          : (_routeWeatherData!.usingRealGps
                              ? 'TU UBICACIÓN ACTUAL'
                              : 'PUNTO DE SALIDA'),
                      cityTitle: _currentTrip.origen,
                      info: _routeWeatherData!.currentWeather,
                      accentColor: const Color(0xFF5997FF),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _WeatherCard(
                      badgeLabel: 'CLIMA EN DESTINO',
                      cityTitle: _currentTrip.destino,
                      info: _routeWeatherData!.destinationWeather,
                      accentColor: const Color(0xFF23D18B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // ================================================================
            // TABLA DE DATOS OPERATIVOS DEL FLETE
            // ================================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF131417),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Estado Operativo:',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: badgeCol.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            color: badgeCol,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Chofer Asignado:',
                    value: '${t.choferNombre} (@${t.choferUsername})',
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Camión / Unidad:',
                    value: '${t.unidadPlaca} (${t.unidadModelo})',
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Odómetro Registrado:',
                    value: '${t.odometroInicial} km',
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Empresa Cliente:',
                    value: t.cliente,
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Tarifa Pactada:',
                    value: _formatMoney(t.tarifa),
                    valueColor: Colors.white,
                  ),
                  const _TripDivider(),
                  _TripInfoRow(
                    label: 'Anticipo para Gastos:',
                    value: _formatMoney(t.anticipo),
                    valueColor: const Color(0xFFF3B33D),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Botones para cambiar el estado del viaje (Pendiente -> En Curso -> Completado)
            if (widget.onUpdateStatus != null) ...[
              if (t.isPendiente)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed:
                        _isUpdating ? null : () => _changeStatus('EN CURSO'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isUpdating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.play_arrow_rounded, size: 22),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Iniciar Viaje (Activar Navegación en Curso)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                )
              else if (t.isEnCurso)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed:
                        _isUpdating ? null : () => _changeStatus('COMPLETADO'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF23D18B),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isUpdating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                          ),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Finalizar Viaje (Marcar Completado)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
            ],

            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cerrar Detalle',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // WIDGET PARA EL CHOFER: BANNER DE NAVEGACIÓN GIRO A GIRO ESTILO UBER DRIVER
  // ==========================================================================
  Widget _buildUberDriverTurnBanner(TripRouteAndWeatherData data) {
    final safeIdx =
        _currentStepIndex.clamp(0, data.turnByTurnSteps.length - 1);
    final currentStep = data.turnByTurnSteps[safeIdx];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0A3D28),
            Color(0xFF072317),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF23D18B).withValues(alpha: 0.45),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Ícono grande de maniobra estilo Uber
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF23D18B),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  currentStep.icon,
                  color: Colors.black,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'A ${currentStep.formattedDistance}',
                          style: const TextStyle(
                            color: Color(0xFF23D18B),
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Faltan ${data.remainingDistanceKm.toStringAsFixed(0)} km · ${_formatRemainingTime(data.remainingDurationHours)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentStep.instruction,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Vía: ${currentStep.roadName}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Botón para avanzar al siguiente tramo / simular avance GPS
              InkWell(
                onTap: _advanceDriverToNextManeuver,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.fast_forward_rounded,
                        color: Color(0xFF23D18B),
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Avanzar Tramo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // WIDGET PARA EL CHOFER: LISTA DE PRÓXIMAS MANIOBRAS CARRETERAS
  // ==========================================================================
  Widget _buildUpcomingManeuversList(TripRouteAndWeatherData data) {
    final steps = data.turnByTurnSteps.take(4).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF13151B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRÓXIMAS INDICACIONES DE CARRETERA',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(steps.length, (i) {
            final s = steps[i];
            return Padding(
              padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 8.0 : 0),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? const Color(0xFF23D18B).withValues(alpha: 0.18)
                          : const Color(0xFF1E2028),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      s.icon,
                      color: i == 0 ? const Color(0xFF23D18B) : Colors.white70,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.instruction,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: i == 0 ? Colors.white : Colors.white70,
                        fontSize: 12,
                        fontWeight:
                            i == 0 ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    s.formattedDistance,
                    style: TextStyle(
                      color: i == 0
                          ? const Color(0xFF23D18B)
                          : Colors.white.withValues(alpha: 0.5),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ==========================================================================
  // WIDGET PARA EL DUEÑO DE FLOTILLA: PANEL DE MONITOREO DE UNIDAD EN VIVO
  // ==========================================================================
  Widget _buildOwnerLiveMonitoringCard(
    TripRouteAndWeatherData data,
    TripItem trip,
  ) {
    // 1. Si el viaje ya está COMPLETADO: mostrar confirmación de que ya se llegó al destino
    if (trip.isCompletado) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF0A3624),
              Color(0xFF071E14),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF23D18B).withValues(alpha: 0.45),
            width: 1.3,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF23D18B),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Colors.black,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VIAJE COMPLETADO · LLEGÓ AL DESTINO',
                    style: TextStyle(
                      color: Color(0xFF23D18B),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${trip.choferNombre} ya llegó a ${trip.destino}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Unidad ${trip.unidadPlaca} · Recorrido finalizado al 100%',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 2. Si el viaje aún está PENDIENTE (no ha salido): mostrar que está pendiente de iniciar
    if (trip.isPendiente) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A150B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFF3B33D).withValues(alpha: 0.4),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFF281A05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF3B33D).withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.schedule_rounded,
                color: Color(0xFFF3B33D),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PENDIENTE DE SALIDA',
                    style: TextStyle(
                      color: Color(0xFFF3B33D),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'En espera de que ${trip.choferNombre} inicie ruta en ${trip.origen}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Distancia total: ${data.remainingDistanceKm.toStringAsFixed(0)} km hacia ${trip.destino}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 3. Si el viaje está EN CURSO: mostrar progreso en vivo, cuánto le falta y tramo actual
    final remKm = trip.remainingKm > 0
        ? trip.remainingKm
        : data.remainingDistanceKm;
    final remHours = trip.remainingMinutes > 0
        ? trip.remainingMinutes / 60.0
        : data.remainingDurationHours;
    final currentInstruction = trip.nextInstruction.isNotEmpty
        ? trip.nextInstruction
        : (data.turnByTurnSteps.isNotEmpty
            ? data.turnByTurnSteps.first.instruction
            : 'Circulando por ruta asignada hacia ${trip.destino}');

    final progressPct = (data.progressPercentage * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0E1D3A),
            Color(0xFF0A1120),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF5997FF).withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.radar_rounded,
                    color: Color(0xFF5997FF),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'TELEMETRÍA GPS DEL CHOFER',
                    style: TextStyle(
                      color: Color(0xFF5997FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _refreshAdminLiveMonitoring,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sync_rounded,
                      color: Color(0xFF23D18B),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'EN VIVO ($progressPct%)',
                      style: const TextStyle(
                        color: Color(0xFF23D18B),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2 KPIs grandes para el Dueño: Cuánto le falta en KM y Cuánto le falta en Tiempo
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DISTANCIA RESTANTE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${remKm.toStringAsFixed(0)} km para llegar',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TIEMPO ESTIMADO (ETA)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '~${_formatRemainingTime(remHours)} restantes',
                          style: const TextStyle(
                            color: Color(0xFF23D18B),
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Barra de progreso del trayecto
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: data.progressPercentage,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF5997FF),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Por dónde va circulando actualmente el chofer
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tramo actual: $currentInstruction',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveMap() {
    final data = _routeWeatherData;
    if (data == null) {
      return const Center(
        child: Text(
          'No se pudo cargar el mapa de la ruta',
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
      );
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: data.currentLocation,
            initialZoom: 5.5,
            minZoom: 3.0,
            maxZoom: 18.5,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            // Tiles oficiales 100% gratuitos de OpenStreetMap (sin API Key jamás)
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tractotrack.logistics.app',
            ),

            // Polilínea de la carretera que le falta recorrer al chofer (OSRM)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: data.routePolyline,
                  strokeWidth: 4.5,
                  color: const Color(0xFF1565C0),
                ),
              ],
            ),

            // Marcadores:
            // - Si el viaje ya está COMPLETADO, el camión aparece en el destino junto con la bandera verde.
            // - Si está EN CURSO o PENDIENTE, el camión aparece en su ubicación actual y la bandera en el destino.
            MarkerLayer(
              markers: [
                if (!_currentTrip.isCompletado)
                  Marker(
                    point: data.currentLocation,
                    width: 46,
                    height: 46,
                    child: Tooltip(
                      message: data.currentLocationLabel,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.4),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E88E5)
                                  .withValues(alpha: 0.55),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                Marker(
                  point: data.destinationLocation,
                  width: 44,
                  height: 44,
                  child: Tooltip(
                    message: _currentTrip.isCompletado
                        ? 'Llegó a destino: ${data.destinationLabel}'
                        : 'Destino: ${data.destinationLabel}',
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF23D18B),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.2),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF23D18B).withValues(alpha: 0.5),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(
                        _currentTrip.isCompletado
                            ? Icons.check_rounded
                            : Icons.flag_rounded,
                        color: Colors.black,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        // Leyenda flotante arriba en el mapa
        Positioned(
          top: 10,
          left: 10,
          right: 10,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.isAdminMonitor
                            ? Icons.gps_fixed_rounded
                            : Icons.navigation_rounded,
                        color: const Color(0xFF5997FF),
                        size: 13,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _currentTrip.isCompletado
                              ? 'Destino alcanzado: ${data.destinationLabel}'
                              : (widget.isAdminMonitor
                                  ? 'Monitoreando a ${_currentTrip.choferNombre} (${_currentTrip.unidadPlaca})'
                                  : 'Guiando hacia ${data.destinationLabel}'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: Colors.black.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: _loadRouteAndWeather,
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.center_focus_strong_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Controles de Zoom (+ / -) flotantes en la esquina inferior derecha
        Positioned(
          right: 10,
          bottom: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () {
                    try {
                      final cam = _mapController.camera;
                      _mapController.move(
                        cam.center,
                        (cam.zoom + 1.5).clamp(3.0, 18.5),
                      );
                    } catch (_) {}
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Material(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () {
                    try {
                      final cam = _mapController.camera;
                      _mapController.move(
                        cam.center,
                        (cam.zoom - 1.5).clamp(3.0, 18.5),
                      );
                    } catch (_) {}
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Icon(
                      Icons.remove_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final String badgeLabel;
  final String cityTitle;
  final WeatherPointInfo info;
  final Color accentColor;

  const _WeatherCard({
    required this.badgeLabel,
    required this.cityTitle,
    required this.info,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF14161C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            badgeLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accentColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            cityTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                info.icon,
                color: accentColor,
                size: 24,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${info.temperatureC.toStringAsFixed(1)}°C',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            info.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Viento: ${info.windSpeedKmh.toStringAsFixed(0)} km/h',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TripInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripDivider extends StatelessWidget {
  const _TripDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Divider(
        color: Colors.white.withValues(alpha: 0.06),
        height: 1,
      ),
    );
  }
}
