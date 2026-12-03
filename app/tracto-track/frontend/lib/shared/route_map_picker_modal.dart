import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/network/free_map_weather_service.dart';

class RouteMapPickerResult {
  final String origenName;
  final LatLng origenCoords;
  final String destinoName;
  final LatLng destinoCoords;
  final double distanceKm;

  const RouteMapPickerResult({
    required this.origenName,
    required this.origenCoords,
    required this.destinoName,
    required this.destinoCoords,
    required this.distanceKm,
  });
}

/// Abre un selector interactivo de Mapa (OpenStreetMap + Nominatim + OSRM 100% gratis)
/// con Buscador de Direcciones en tiempo real, controles de Zoom (+/-) y gestos multitáctiles
/// para elegir el punto exacto de Origen y Destino con total precisión.
Future<RouteMapPickerResult?> showRouteMapPickerModal(
  BuildContext context, {
  String initialOrigen = '',
  String initialDestino = '',
}) {
  return showModalBottomSheet<RouteMapPickerResult>(
    context: context,
    isScrollControlled: true,
    enableDrag: false, // Permite arrastrar y hacer zoom en el mapa sin cerrar el modal por accidente
    backgroundColor: const Color(0xFF101216),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return _RouteMapPickerSheet(
        initialOrigen: initialOrigen,
        initialDestino: initialDestino,
      );
    },
  );
}

class _RouteMapPickerSheet extends StatefulWidget {
  final String initialOrigen;
  final String initialDestino;

  const _RouteMapPickerSheet({
    required this.initialOrigen,
    required this.initialDestino,
  });

  @override
  State<_RouteMapPickerSheet> createState() => _RouteMapPickerSheetState();
}

class _RouteMapPickerSheetState extends State<_RouteMapPickerSheet> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  // 0: Seleccionando Origen (Azul), 1: Seleccionando Destino (Verde)
  int _activePinStep = 0;

  LatLng _originCoords = const LatLng(25.6866, -100.3161); // Monterrey
  String _originName = 'Monterrey, Nuevo León';

  LatLng _destCoords = const LatLng(19.4326, -99.1332); // CDMX
  String _destName = 'Ciudad de México';

  List<LatLng> _previewPolyline = [];
  double _distanceKm = 0;
  bool _isResolvingPlace = false;

  // Estado del buscador de direcciones
  bool _isSearchingAddress = false;
  List<PlaceSearchResult> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _initializeLocations();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocations() async {
    setState(() => _isResolvingPlace = true);
    try {
      if (widget.initialOrigen.trim().isNotEmpty) {
        _originName = widget.initialOrigen.trim();
        _originCoords =
            await FreeMapWeatherService.geocodePlace(_originName);
      }
      if (widget.initialDestino.trim().isNotEmpty) {
        _destName = widget.initialDestino.trim();
        _destCoords = await FreeMapWeatherService.geocodePlace(_destName);
      }
      await _recalculatePreviewRoute();
      _fitFullRouteOnMap();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isResolvingPlace = false);
      }
    }
  }

  Future<void> _recalculatePreviewRoute() async {
    final preview = await FreeMapWeatherService.fetchSimpleRoutePreview(
      _originCoords,
      _destCoords,
    );
    if (!mounted) return;
    setState(() {
      _previewPolyline = preview.points;
      _distanceKm = preview.distanceKm;
    });
  }

  void _zoomBy(double delta) {
    try {
      final camera = _mapController.camera;
      final targetZoom = (camera.zoom + delta).clamp(3.0, 18.5);
      _mapController.move(camera.center, targetZoom);
    } catch (_) {}
  }

  void _focusOnActivePin({double zoom = 14.5}) {
    try {
      final target = _activePinStep == 0 ? _originCoords : _destCoords;
      _mapController.move(target, zoom);
    } catch (_) {}
  }

  void _fitFullRouteOnMap() {
    try {
      final bounds = LatLngBounds.fromPoints([
        _originCoords,
        _destCoords,
        ..._previewPolyline,
      ]);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(48),
        ),
      );
    } catch (_) {}
  }

  void _onSearchQueryChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _searchResults = [];
        _isSearchingAddress = false;
      });
      return;
    }

    setState(() => _isSearchingAddress = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      final suggestions =
          await FreeMapWeatherService.searchAddressSuggestions(trimmed);
      if (!mounted) return;
      setState(() {
        _searchResults = suggestions;
        _isSearchingAddress = false;
      });
    });
  }

  Future<void> _executeImmediateSearch() async {
    final trimmed = _searchController.text.trim();
    if (trimmed.isEmpty) return;

    setState(() => _isSearchingAddress = true);
    final suggestions =
        await FreeMapWeatherService.searchAddressSuggestions(trimmed);
    if (!mounted) return;

    if (suggestions.isNotEmpty) {
      await _selectSearchSuggestion(suggestions.first);
    } else {
      setState(() => _isSearchingAddress = false);
    }
  }

  Future<void> _selectSearchSuggestion(PlaceSearchResult item) async {
    FocusScope.of(context).unfocus();
    final wasOrigin = _activePinStep == 0;

    setState(() {
      _searchResults = [];
      _isSearchingAddress = false;
      _searchController.clear();
      _isResolvingPlace = true;

      if (wasOrigin) {
        _originCoords = item.coords;
        _originName = item.shortName;
        // Avanza al Destino automáticamente para que pueda buscar o tocar el segundo punto
        _activePinStep = 1;
      } else {
        _destCoords = item.coords;
        _destName = item.shortName;
      }
    });

    // Hace zoom de alta precisión sobre la dirección buscada para que el usuario pueda ver o ajustar el punto
    try {
      _mapController.move(item.coords, 14.2);
    } catch (_) {}

    await _recalculatePreviewRoute();

    if (mounted) {
      setState(() => _isResolvingPlace = false);
    }
  }

  Future<void> _handleMapTap(LatLng tappedPoint) async {
    FocusScope.of(context).unfocus();
    final wasOrigin = _activePinStep == 0;

    setState(() {
      _searchResults = [];
      _isResolvingPlace = true;
      if (wasOrigin) {
        _originCoords = tappedPoint;
      } else {
        _destCoords = tappedPoint;
      }
    });

    final placeName =
        await FreeMapWeatherService.reverseGeocodePlace(tappedPoint);
    if (!mounted) return;

    setState(() {
      if (wasOrigin) {
        _originName = placeName;
        _activePinStep = 1;
      } else {
        _destName = placeName;
      }
    });

    await _recalculatePreviewRoute();

    if (mounted) {
      setState(() => _isResolvingPlace = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final activeColor = _activePinStep == 0
        ? const Color(0xFF2196F3)
        : const Color(0xFF23D18B);

    return SafeArea(
      child: SizedBox(
        height: screenHeight * 0.92,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera del selector de mapa
              Row(
                children: [
                  Image.asset(
                    'logos/logo-simple-sin-fondo.png',
                    height: 26,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Buscador y Mapa de Ruta Exacta',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Busca una dirección o haz zoom (+/-) para tocar con precisión',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 11.5,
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
              const SizedBox(height: 10),

              // Selector del Pin activo: 1. Punto de Origen (Azul) | 2. Punto de Destino (Verde)
              Row(
                children: [
                  Expanded(
                    child: _PinSelectorCard(
                      stepTitle: '1. ORIGEN (AZUL)',
                      placeName: _originName,
                      isSelected: _activePinStep == 0,
                      accentColor: const Color(0xFF2196F3),
                      icon: Icons.local_shipping_rounded,
                      onTap: () {
                        setState(() => _activePinStep = 0);
                        try {
                          _mapController.move(
                            _originCoords,
                            _mapController.camera.zoom < 10
                                ? 12.5
                                : _mapController.camera.zoom,
                          );
                        } catch (_) {}
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PinSelectorCard(
                      stepTitle: '2. DESTINO (VERDE)',
                      placeName: _destName,
                      isSelected: _activePinStep == 1,
                      accentColor: const Color(0xFF23D18B),
                      icon: Icons.flag_rounded,
                      onTap: () {
                        setState(() => _activePinStep = 1);
                        try {
                          _mapController.move(
                            _destCoords,
                            _mapController.camera.zoom < 10
                                ? 12.5
                                : _mapController.camera.zoom,
                          );
                        } catch (_) {}
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ==============================================================
              // BUSCADOR DE DIRECCIONES, CALLES, PARQUES INDUSTRIALES Y CIUDADES
              // ==============================================================
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF161922),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: activeColor.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Icon(
                      Icons.search_rounded,
                      color: activeColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchQueryChanged,
                        onSubmitted: (_) => _executeImmediateSearch(),
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: _activePinStep == 0
                              ? 'Buscar dirección o ciudad de ORIGEN...'
                              : 'Buscar dirección o ciudad de DESTINO...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    if (_isSearchingAddress)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: activeColor,
                          ),
                        ),
                      )
                    else if (_searchController.text.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchResults = [];
                          });
                        },
                        icon: const Icon(
                          Icons.clear_rounded,
                          color: Colors.white54,
                          size: 18,
                        ),
                      ),
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: _executeImmediateSearch,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: activeColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Buscar',
                            style: TextStyle(
                              color: activeColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Mapa interactivo con soporte de Zoom (+/-), pellizco multitáctil y lista desplegable de sugerencias
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF151821),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        // Captura todos los gestos táctiles (pellizcar zoom, arrastrar) dentro del BottomSheet
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: const LatLng(23.6345, -102.5528),
                            initialZoom: 5.5,
                            minZoom: 3.0,
                            maxZoom: 18.5,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.all &
                                  ~InteractiveFlag.rotate,
                            ),
                            onTap: (_, latLng) => _handleMapTap(latLng),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName:
                                  'com.tractotrack.logistics.app',
                            ),
                            if (_previewPolyline.isNotEmpty)
                              PolylineLayer(
                                polylines: [
                                  Polyline(
                                    points: _previewPolyline,
                                    strokeWidth: 4.5,
                                    color: const Color(0xFF1565C0),
                                  ),
                                ],
                              ),
                            MarkerLayer(
                              markers: [
                                // Marcador de Origen (Azul)
                                Marker(
                                  point: _originCoords,
                                  width: 46,
                                  height: 46,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => _activePinStep = 0);
                                      _mapController.move(_originCoords, 15.0);
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2196F3),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF2196F3)
                                                .withValues(alpha: 0.55),
                                            blurRadius: 8,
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
                                // Marcador de Destino (Verde)
                                Marker(
                                  point: _destCoords,
                                  width: 46,
                                  height: 46,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => _activePinStep = 1);
                                      _mapController.move(_destCoords, 15.0);
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF23D18B),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF23D18B)
                                                .withValues(alpha: 0.55),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.flag_rounded,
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

                        // Instrucción flotante arriba del mapa
                        Positioned(
                          top: 10,
                          left: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: activeColor.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.touch_app_rounded,
                                        color: activeColor,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _activePinStep == 0
                                              ? 'Haz zoom y toca el mapa para fijar ORIGEN'
                                              : 'Haz zoom y toca el mapa para fijar DESTINO',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_distanceKm > 0)
                                  Text(
                                    '${_distanceKm.toStringAsFixed(0)} km',
                                    style: const TextStyle(
                                      color: Color(0xFF23D18B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // ====================================================
                        // CONTROLES DE ZOOM (+ / - / ENFOCAR PIN / VER RUTA COMPLETA)
                        // ====================================================
                        Positioned(
                          right: 12,
                          bottom: 16,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MapZoomButton(
                                icon: Icons.add_rounded,
                                tooltip: 'Acercar mapa (Zoom +)',
                                onTap: () => _zoomBy(1.5),
                              ),
                              const SizedBox(height: 6),
                              _MapZoomButton(
                                icon: Icons.remove_rounded,
                                tooltip: 'Alejar mapa (Zoom -)',
                                onTap: () => _zoomBy(-1.5),
                              ),
                              const SizedBox(height: 6),
                              _MapZoomButton(
                                icon: Icons.my_location_rounded,
                                tooltip: 'Acercar al punto activo para precisión',
                                accentColor: activeColor,
                                onTap: () => _focusOnActivePin(zoom: 15.0),
                              ),
                              const SizedBox(height: 6),
                              _MapZoomButton(
                                icon: Icons.zoom_out_map_rounded,
                                tooltip: 'Ver ruta completa',
                                onTap: _fitFullRouteOnMap,
                              ),
                            ],
                          ),
                        ),

                        // ====================================================
                        // LISTA DESPLEGABLE DE SUGERENCIAS DE DIRECCIÓN (SI HAY BÚSQUEDA)
                        // ====================================================
                        if (_searchResults.isNotEmpty)
                          Positioned(
                            top: 48,
                            left: 10,
                            right: 10,
                            child: Container(
                              constraints: const BoxConstraints(maxHeight: 220),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141720),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: activeColor.withValues(alpha: 0.45),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                itemCount: _searchResults.length,
                                separatorBuilder: (_, _) => Divider(
                                  height: 1,
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                                itemBuilder: (ctx, i) {
                                  final item = _searchResults[i];
                                  return ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    leading: Icon(
                                      Icons.place_rounded,
                                      color: activeColor,
                                      size: 20,
                                    ),
                                    title: Text(
                                      item.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    subtitle: Text(
                                      item.fullAddress,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.6),
                                        fontSize: 11,
                                      ),
                                    ),
                                    onTap: () => _selectSearchSuggestion(item),
                                  );
                                },
                              ),
                            ),
                          ),

                        if (_isResolvingPlace)
                          Positioned(
                            bottom: 14,
                            left: 14,
                            right: 64,
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF5997FF),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Calculando dirección y carretera...',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Botón Confirmar Ruta Seleccionada
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isResolvingPlace
                      ? null
                      : () {
                          Navigator.of(context).pop(
                            RouteMapPickerResult(
                              origenName: _originName,
                              origenCoords: _originCoords,
                              destinoName: _destName,
                              destinoCoords: _destCoords,
                              distanceKm: _distanceKm,
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_rounded, size: 20),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Confirmar Ruta ($_originName → $_destName)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? accentColor;

  const _MapZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.84),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: (accentColor ?? Colors.white).withValues(alpha: 0.22),
            ),
          ),
          child: Tooltip(
            message: tooltip,
            child: Icon(
              icon,
              color: accentColor ?? Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _PinSelectorCard extends StatelessWidget {
  final String stepTitle;
  final String placeName;
  final bool isSelected;
  final Color accentColor;
  final IconData icon;
  final VoidCallback onTap;

  const _PinSelectorCard({
    required this.stepTitle,
    required this.placeName,
    required this.isSelected,
    required this.accentColor,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.14)
              : const Color(0xFF15171D),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? accentColor
                : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 14),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    stepTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              placeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
