import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/network/free_map_weather_service.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../shared/expense_detail_modal.dart';
import '../../shared/trip_detail_modal.dart';
import 'chofer_captura_gasto_screen.dart';

class ChoferRutaView extends StatefulWidget {
  final String driverName;
  final String driverUsername;
  final VoidCallback? onExpenseCreated;

  const ChoferRutaView({
    super.key,
    required this.driverName,
    this.driverUsername = 'chofer1',
    this.onExpenseCreated,
  });

  @override
  State<ChoferRutaView> createState() => _ChoferRutaViewState();
}

class _ChoferRutaViewState extends State<ChoferRutaView> {
  final TripRepository _tripRepository = TripRepository();
  final ExpenseRepository _expenseRepository = ExpenseRepository();
  final MapController _mapController = MapController();

  bool _isLoading = true;
  bool _isLoadingRouteMap = false;

  TripItem? _activeTrip;
  TripRouteAndWeatherData? _activeRouteData;
  int _currentStepIndex = 0;

  List<ExpenseItem> _allDriverExpenses = [];
  StreamSubscription<Position>? _gpsStreamSub;

  @override
  void initState() {
    super.initState();
    _loadActiveTripAndExpenses();
    _startLiveGpsTracking();
  }

  @override
  void dispose() {
    _gpsStreamSub?.cancel();
    super.dispose();
  }

  /// Carga los viajes del chofer, selecciona únicamente el VIAJE ACTIVO (EN CURSO / EN RUTA,
  /// o el próximo PENDIENTE si aún no hay uno en curso, excluyendo los COMPLETADOS),
  /// carga su mapa con indicaciones estilo Uber y filtra los gastos de ese viaje activo.
  Future<void> _loadActiveTripAndExpenses() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _tripRepository.fetchTrips(
          choferUsername: widget.driverUsername,
        ),
        _expenseRepository.fetchExpenses(
          choferUsername: widget.driverUsername,
        ),
      ]);

      if (!mounted) return;
      final fetchedTrips = results[0] as List<TripItem>;
      final fetchedExpenses = results[1] as List<ExpenseItem>;

      // Priorizar el viaje que está EN CURSO ('EN CURSO' o 'EN RUTA')
      final inCourseTrips =
          fetchedTrips.where((t) => t.isEnCurso).toList();
      // Si no tiene ninguno en curso, mostrar el pendiente más reciente para que pueda iniciarlo
      final pendingTrips =
          fetchedTrips.where((t) => t.isPendiente).toList();

      final TripItem? chosenActive = inCourseTrips.isNotEmpty
          ? inCourseTrips.first
          : (pendingTrips.isNotEmpty ? pendingTrips.first : null);

      setState(() {
        _activeTrip = chosenActive;
        _allDriverExpenses = fetchedExpenses;
        _isLoading = false;
      });

      if (chosenActive != null) {
        await _loadMapAndInstructionsForTrip(chosenActive);
      } else {
        setState(() {
          _activeRouteData = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMapAndInstructionsForTrip(
    TripItem trip, {
    LatLng? customPosition,
  }) async {
    setState(() => _isLoadingRouteMap = true);
    try {
      LatLng? savedPos = customPosition;
      if (savedPos == null &&
          !trip.isPendiente &&
          trip.currentLat != null &&
          trip.currentLng != null) {
        savedPos = LatLng(trip.currentLat!, trip.currentLng!);
      }

      LatLng? exactOrigin;
      if (trip.origenLat != null && trip.origenLng != null) {
        exactOrigin = LatLng(trip.origenLat!, trip.origenLng!);
      }
      LatLng? exactDest;
      if (trip.destinoLat != null && trip.destinoLng != null) {
        exactDest = LatLng(trip.destinoLat!, trip.destinoLng!);
      }

      final routeData = await FreeMapWeatherService.loadTripRouteAndWeather(
        origenCity: trip.origen,
        destinoCity: trip.destino,
        exactOriginCoords: exactOrigin,
        exactDestCoords: exactDest,
        overrideDriverPosition: savedPos,
        tryDeviceGps: !trip.isPendiente && savedPos == null,
      );

      if (!mounted) return;
      setState(() {
        _activeRouteData = routeData;
        _currentStepIndex = 0;
        _isLoadingRouteMap = false;
      });

      // Enviar telemetría al backend para que el dueño de la flotilla lo monitoree
      if (trip.isEnCurso) {
        _transmitTelemetry(trip, routeData);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _activeRouteData == null) return;
        try {
          final bounds = LatLngBounds.fromPoints(
            _activeRouteData!.routePolyline,
          );
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(32),
            ),
          );
        } catch (_) {}
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingRouteMap = false);
      }
    }
  }

  Future<void> _startLiveGpsTracking() async {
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
          distanceFilter: 150,
        ),
      ).listen((pos) async {
        final trip = _activeTrip;
        if (!mounted || trip == null || !trip.isEnCurso) return;

        final liveCoords = LatLng(pos.latitude, pos.longitude);
        await _loadMapAndInstructionsForTrip(
          trip,
          customPosition: liveCoords,
        );
      });
    } catch (_) {}
  }

  Future<void> _advanceToNextManeuver() async {
    final trip = _activeTrip;
    final data = _activeRouteData;
    if (trip == null || data == null || data.turnByTurnSteps.isEmpty) return;

    final nextIdx =
        (_currentStepIndex + 1).clamp(0, data.turnByTurnSteps.length - 1);
    final nextStep = data.turnByTurnSteps[nextIdx];

    await _loadMapAndInstructionsForTrip(
      trip,
      customPosition: nextStep.location,
    );
  }

  Future<void> _transmitTelemetry(
    TripItem trip,
    TripRouteAndWeatherData data,
  ) async {
    final step = data.turnByTurnSteps.isNotEmpty
        ? data.turnByTurnSteps[
            _currentStepIndex.clamp(0, data.turnByTurnSteps.length - 1)]
        : null;

    await _tripRepository.updateLiveTelemetry(
      tripId: trip.id,
      currentLat: data.currentLocation.latitude,
      currentLng: data.currentLocation.longitude,
      remainingKm: data.remainingDistanceKm,
      remainingMinutes: data.remainingDurationHours * 60.0,
      nextInstruction:
          step?.instruction ?? 'Circulando hacia ${data.destinationLabel}',
    );
  }

  Future<void> _openTripDetails(TripItem trip) async {
    final updated = await showTripDetailModal(
      context,
      trip: trip,
      isAdminMonitor: false,
      onUpdateStatus: (newStatus) async {
        return await _tripRepository.updateTripStatus(
          tripId: trip.id,
          estado: newStatus,
        );
      },
    );

    if (updated != null && mounted) {
      await _loadActiveTripAndExpenses();
    }
  }

  Future<void> _startPendingTrip(TripItem trip) async {
    try {
      await _tripRepository.updateTripStatus(
        tripId: trip.id,
        estado: 'EN CURSO',
      );
      if (!mounted) return;
      await _loadActiveTripAndExpenses();
    } catch (_) {}
  }

  Future<void> _openCapturaGasto(TripItem? activeTrip) async {
    final created = await Navigator.of(context).push<ExpenseItem>(
      MaterialPageRoute(
        builder: (_) => ChoferCapturaGastoScreen(
          activeTrip: activeTrip,
          choferUsername: widget.driverUsername,
          choferNombre: widget.driverName,
        ),
      ),
    );

    if (created != null && mounted) {
      setState(() {
        _allDriverExpenses = [created, ..._allDriverExpenses];
      });
      await _loadActiveTripAndExpenses();
      widget.onExpenseCreated?.call();
    }
  }

  /// Filtra únicamente los gastos correspondientes al viaje activo (`tripFolio`)
  List<ExpenseItem> get _activeTripExpenses {
    final trip = _activeTrip;
    if (trip == null) return [];
    return _allDriverExpenses
        .where(
          (e) => e.tripFolio.toUpperCase() == trip.folio.toUpperCase(),
        )
        .toList();
  }

  IconData _iconForType(String tipo) {
    switch (tipo) {
      case 'Fluidos':
        return Icons.water_drop_outlined;
      case 'Viáticos':
        return Icons.restaurant_outlined;
      default:
        return Icons.local_gas_station_outlined;
    }
  }

  String _formatNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    if (str.length > 3) {
      final thousands = str.substring(0, str.length - 3);
      final hundreds = str.substring(str.length - 3);
      return '$thousands,$hundreds';
    }
    return str;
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

  @override
  Widget build(BuildContext context) {
    final activeTrip = _activeTrip;
    final activeExpenses = _activeTripExpenses;
    final statusBadge = activeTrip != null
        ? activeTrip.normalizedStatusLabel
        : 'SIN VIAJE ACTIVO';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: RefreshIndicator(
            color: const Color(0xFF23D18B),
            backgroundColor: const Color(0xFF131417),
            onRefresh: _loadActiveTripAndExpenses,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Align(
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Encabezado: OPERADOR ASIGNADO + Nombre + Badge de Estado del Viaje Activo
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'OPERADOR ASIGNADO',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.driverName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Actualizar viaje activo',
                          onPressed: _loadActiveTripAndExpenses,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: Colors.white.withValues(alpha: 0.55),
                            size: 20,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: activeTrip?.isPendiente == true
                                ? const Color(0xFF281A05)
                                : const Color(0xFF0E1D3A),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: activeTrip?.isPendiente == true
                                  ? const Color(0xFFD99B26)
                                      .withValues(alpha: 0.4)
                                  : const Color(0xFF2B63D9)
                                      .withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 6.5,
                                color: activeTrip?.isPendiente == true
                                    ? const Color(0xFFF3B33D)
                                    : const Color(0xFF4C8DFF),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                statusBadge,
                                style: TextStyle(
                                  color: activeTrip?.isPendiente == true
                                      ? const Color(0xFFF3B33D)
                                      : const Color(0xFF5997FF),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // ==========================================================
                    // 1. SECCIÓN: VIAJE ACTIVO (UN SOLO VIAJE EN CURSO)
                    // ==========================================================
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'VIAJE ACTIVO EN RUTA',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        if (activeTrip != null)
                          Text(
                            'Flete ${activeTrip.folio}',
                            style: const TextStyle(
                              color: Color(0xFF5997FF),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white54,
                            ),
                          ),
                        ),
                      )
                    else if (activeTrip == null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF131417),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.07),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              color: Colors.white.withValues(alpha: 0.35),
                              size: 32,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'No tienes un viaje activo en este momento',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Revisa tu historial en la pestaña "Viajes" o espera a que el dueño te asigne un nuevo despacho.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // Tarjeta del Viaje Activo
                      GestureDetector(
                        onTap: () => _openTripDetails(activeTrip),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131417),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFF4C8DFF)
                                  .withValues(alpha: 0.45),
                              width: 1.3,
                            ),
                          ),
                          child: Column(
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0E1D3A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'FLETE ${activeTrip.folio}',
                                      style: const TextStyle(
                                        color: Color(0xFF5997FF),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Anticipo: \$${_formatNumber(activeTrip.anticipo)} MXN',
                                    style: const TextStyle(
                                      color: Color(0xFFF3B33D),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1C1E22),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.06),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.local_shipping_outlined,
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          activeTrip.unidadPlaca,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          activeTrip.unidadModelo,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.5),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Km Actual',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.45),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_formatNumber(activeTrip.odometroInicial)} km',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Divider(
                                color: Colors.white.withValues(alpha: 0.07),
                                height: 1,
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: RichText(
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        style: const TextStyle(fontSize: 13),
                                        children: [
                                          TextSpan(
                                            text: 'Tramo: ',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.5),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                                '${activeTrip.origen} a ${activeTrip.destino}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: RichText(
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        style: const TextStyle(fontSize: 13),
                                        children: [
                                          TextSpan(
                                            text: 'Cliente: ',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.5),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          TextSpan(
                                            text: activeTrip.cliente,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (activeTrip.isPendiente) ...[
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  height: 42,
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        _startPendingTrip(activeTrip),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2196F3),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 20,
                                    ),
                                    label: const Text(
                                      'Iniciar Viaje Ahora',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ========================================================
                      // 2. SECCIÓN: MAPA DEL VIAJE ACTIVO CON INDICACIONES UBER
                      // ========================================================
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'MAPA Y NAVEGACIÓN DEL VIAJE ACTIVO',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openTripDetails(activeTrip),
                            child: const Text(
                              'Ampliar Mapa',
                              style: TextStyle(
                                color: Color(0xFF23D18B),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Banner verde de indicación giro a giro estilo Uber
                      if (_activeRouteData != null &&
                          _activeRouteData!.turnByTurnSteps.isNotEmpty) ...[
                        _buildInlineUberInstructionBanner(_activeRouteData!),
                        const SizedBox(height: 10),
                      ],

                      // Mapa interactivo incrustado del viaje activo
                      Container(
                        height: 215,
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
                          child: _isLoadingRouteMap
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF5997FF),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Cargando mapa e indicaciones de ruta...',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : _buildInlineActiveMap(activeTrip),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    Divider(
                      color: Colors.white.withValues(alpha: 0.07),
                      height: 1,
                    ),
                    const SizedBox(height: 18),

                    // ==========================================================
                    // 3. SECCIÓN: GASTOS DEL VIAJE ACTIVO
                    // ==========================================================
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            activeTrip != null
                                ? 'Gastos del Viaje Activo (${activeTrip.folio})'
                                : 'Gastos del Viaje Activo',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${activeExpenses.length} ${activeExpenses.length == 1 ? 'capturado' : 'capturados'}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (activeExpenses.isEmpty)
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
                        child: Text(
                          activeTrip != null
                              ? 'Aún no has registrado gastos para el flete ${activeTrip.folio}.'
                              : 'No hay viaje activo seleccionado.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      ...activeExpenses.map(
                        (exp) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _RecentReceiptCard(
                            icon: _iconForType(exp.tipo),
                            title: exp.tipo,
                            subtitle: exp.providerAndTime,
                            amountText: exp.formattedAmount,
                            isSynced: exp.sincronizado,
                            auditStatus: exp.estadoAuditoria,
                            onTap: () => showExpenseDetailModal(
                              context,
                              expense: exp,
                              isAdmin: false,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Botón inferior fijo blanco "+ Registrar Gasto de Ruta (RF-02)"
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed:
                  activeTrip == null ? null : () => _openCapturaGasto(activeTrip),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                disabledBackgroundColor: Colors.white24,
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  activeTrip != null
                      ? 'Registrar Gasto en ${activeTrip.folio} (RF-02)'
                      : 'Registrar Gasto de Ruta (RF-02)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInlineUberInstructionBanner(TripRouteAndWeatherData data) {
    final safeIdx =
        _currentStepIndex.clamp(0, data.turnByTurnSteps.length - 1);
    final step = data.turnByTurnSteps[safeIdx];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0A3D28),
            Color(0xFF072317),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF23D18B).withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF23D18B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  step.icon,
                  color: Colors.black,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'A ${step.formattedDistance}',
                          style: const TextStyle(
                            color: Color(0xFF23D18B),
                            fontSize: 16.5,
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
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.instruction,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${step.roadName} · Clima: ${data.destinationWeather.temperatureC.toStringAsFixed(0)}°C en ${data.destinationLabel}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _advanceToNextManeuver,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.fast_forward_rounded,
                        color: Color(0xFF23D18B),
                        size: 13,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Avanzar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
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

  Widget _buildInlineActiveMap(TripItem activeTrip) {
    final data = _activeRouteData;
    if (data == null) {
      return const Center(
        child: Text(
          'Toca para abrir el mapa de navegación',
          style: TextStyle(color: Colors.white54, fontSize: 12.5),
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
            onTap: (_, _) => _openTripDetails(activeTrip),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tractotrack.logistics.app',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: data.routePolyline,
                  strokeWidth: 4.5,
                  color: const Color(0xFF1565C0),
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: data.currentLocation,
                  width: 42,
                  height: 42,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E88E5),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.2),
                    ),
                    child: const Icon(
                      Icons.local_shipping_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
                Marker(
                  point: data.destinationLocation,
                  width: 38,
                  height: 38,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF23D18B),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.flag_rounded,
                      color: Colors.black,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${activeTrip.origen} → ${activeTrip.destino}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: () => _loadMapAndInstructionsForTrip(activeTrip),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(
                      Icons.center_focus_strong_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Controles de Zoom (+ / -) flotantes en la esquina inferior derecha del mapa del chofer
        Positioned(
          right: 8,
          bottom: 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(8),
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
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Material(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(8),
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
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Icon(
                      Icons.remove_rounded,
                      color: Colors.white,
                      size: 17,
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

class _RecentReceiptCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amountText;
  final bool isSynced;
  final String auditStatus;
  final VoidCallback? onTap;

  const _RecentReceiptCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amountText,
    this.isSynced = true,
    this.auditStatus = 'pendiente',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF131417),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1E22),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                child: Icon(
                  icon,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _SincronizadoBadge(isSynced: isSynced),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                amountText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SincronizadoBadge extends StatelessWidget {
  final bool isSynced;

  const _SincronizadoBadge({this.isSynced = true});

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isSynced ? const Color(0xFF082218) : const Color(0xFF281A05);
    final borderColor = isSynced
        ? const Color(0xFF199A68).withValues(alpha: 0.35)
        : const Color(0xFFD99B26).withValues(alpha: 0.45);
    final textColor =
        isSynced ? const Color(0xFF23D18B) : const Color(0xFFF3B33D);
    final label = isSynced ? 'SINCRONIZADO' : 'PENDIENTE SYNC';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            size: 6,
            color: textColor,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
