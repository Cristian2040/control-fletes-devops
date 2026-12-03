import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class PlaceSearchResult {
  final String shortName;
  final String fullAddress;
  final LatLng coords;

  const PlaceSearchResult({
    required this.shortName,
    required this.fullAddress,
    required this.coords,
  });
}

class NavigationManeuverStep {
  final String instruction;
  final String roadName;
  final double distanceKm;
  final double durationMinutes;
  final IconData icon;
  final LatLng location;

  const NavigationManeuverStep({
    required this.instruction,
    required this.roadName,
    required this.distanceKm,
    required this.durationMinutes,
    required this.icon,
    required this.location,
  });

  String get formattedDistance {
    if (distanceKm < 1.0) {
      final meters = (distanceKm * 1000).round();
      return '$meters m';
    }
    return '${distanceKm.toStringAsFixed(1)} km';
  }
}

class WeatherPointInfo {
  final String placeLabel;
  final double temperatureC;
  final double windSpeedKmh;
  final int weatherCode;
  final String description;
  final IconData icon;

  const WeatherPointInfo({
    required this.placeLabel,
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.description,
    required this.icon,
  });
}

class TripRouteAndWeatherData {
  final LatLng originLocation;
  final LatLng currentLocation;
  final String currentLocationLabel;
  final bool usingRealGps;
  final LatLng destinationLocation;
  final String destinationLabel;
  final List<LatLng> routePolyline;
  final List<NavigationManeuverStep> turnByTurnSteps;
  final double totalOriginToDestKm;
  final double remainingDistanceKm;
  final double remainingDurationHours;
  final WeatherPointInfo currentWeather;
  final WeatherPointInfo destinationWeather;

  const TripRouteAndWeatherData({
    required this.originLocation,
    required this.currentLocation,
    required this.currentLocationLabel,
    required this.usingRealGps,
    required this.destinationLocation,
    required this.destinationLabel,
    required this.routePolyline,
    required this.turnByTurnSteps,
    required this.totalOriginToDestKm,
    required this.remainingDistanceKm,
    required this.remainingDurationHours,
    required this.currentWeather,
    required this.destinationWeather,
  });

  double get progressPercentage {
    if (totalOriginToDestKm <= 0) return 0.15;
    final traveled = (totalOriginToDestKm - remainingDistanceKm)
        .clamp(0.0, totalOriginToDestKm);
    return (traveled / totalOriginToDestKm).clamp(0.05, 1.0);
  }
}

/// Servicio que consume APIs 100% gratuitas y sin API Key:
/// 1. GPS del dispositivo (`Geolocator`) o Geocodificación gratuita de **Nominatim (OpenStreetMap)**.
/// 2. Trazado de ruta carretera real + Indicaciones giro a giro (estilo Uber) mediante **OSRM (`steps=true`)**.
/// 3. Clima en tiempo real en ubicación actual y destino mediante **Open-Meteo API**.
class FreeMapWeatherService {
  static final Map<String, LatLng> _knownMexicanCities = {
    'monterrey': const LatLng(25.6866, -100.3161),
    'mty': const LatLng(25.6866, -100.3161),
    'nuevo laredo': const LatLng(27.4763, -99.5164),
    'cdmx': const LatLng(19.4326, -99.1332),
    'cdmx centro': const LatLng(19.4326, -99.1332),
    'ciudad de mexico': const LatLng(19.4326, -99.1332),
    'guadalajara': const LatLng(20.6597, -103.3496),
    'gdl': const LatLng(20.6597, -103.3496),
    'san luis potosi': const LatLng(22.1565, -100.9855),
    'san luis potosí': const LatLng(22.1565, -100.9855),
    'slp': const LatLng(22.1565, -100.9855),
    'queretaro': const LatLng(20.5888, -100.3899),
    'querétaro': const LatLng(20.5888, -100.3899),
    'veracruz': const LatLng(19.1738, -96.1342),
    'saltillo': const LatLng(25.4232, -101.0053),
    'torreon': const LatLng(25.5428, -103.4068),
    'torreón': const LatLng(25.5428, -103.4068),
    'reynosa': const LatLng(26.0806, -98.2883),
    'matamoros': const LatLng(25.8690, -97.5027),
    'tampico': const LatLng(22.2331, -97.8611),
    'puebla': const LatLng(19.0414, -98.2063),
    'leon': const LatLng(21.1221, -101.6826),
    'león': const LatLng(21.1221, -101.6826),
    'aguascalientes': const LatLng(21.8853, -102.2916),
    'chihuahua': const LatLng(28.6330, -106.0691),
    'ciudad juarez': const LatLng(31.6904, -106.4245),
    'tijuana': const LatLng(32.5149, -117.0382),
  };

  /// Verifica si una coordenada GPS es la ubicación falsa por defecto del Emulador de Android
  /// (Googleplex en Mountain View, California: ~37.42, -122.08) o está fuera de la región.
  static bool isValidDriverGpsForRoute(LatLng gpsPos, LatLng originCoords) {
    // 1. Filtrar la coordenada falsa por defecto del Android Emulator (California 37.4219, -122.0840)
    final isAndroidEmulatorDefault =
        (gpsPos.latitude > 36.8 && gpsPos.latitude < 38.2) &&
        (gpsPos.longitude > -123.0 && gpsPos.longitude < -121.5);
    if (isAndroidEmulatorDefault) {
      return false;
    }

    // 2. Si el GPS reporta estar a más de 1,800 km del origen del viaje (ej. otro país/continente en emulador),
    // usar el punto de origen real de la ruta en México.
    const distanceCalc = Distance();
    final distFromOriginKm =
        distanceCalc.as(LengthUnit.Kilometer, gpsPos, originCoords).toDouble();
    if (distFromOriginKm > 1800) {
      return false;
    }

    return true;
  }

  /// Geocodificación inversa 100% gratuita con Nominatim (OpenStreetMap):
  /// Convierte cualquier coordenada tocada en el mapa en el nombre de la Ciudad / Municipio / Estado.
  static Future<String> reverseGeocodePlace(LatLng coords) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${coords.latitude}&lon=${coords.longitude}'
        '&format=json&zoom=10&addressdetails=1',
      );
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'TractoTrackLogisticsApp/1.0',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>? ?? {};

        final city = (address['city'] ??
                address['town'] ??
                address['municipality'] ??
                address['village'] ??
                address['county'] ??
                '')
            .toString()
            .trim();
        final state = (address['state'] ?? '').toString().trim();

        if (city.isNotEmpty && state.isNotEmpty && city != state) {
          return '$city, $state';
        }
        if (city.isNotEmpty) return city;
        if (state.isNotEmpty) return state;

        final displayName = (data['display_name'] ?? '').toString();
        if (displayName.isNotEmpty) {
          return displayName.split(',').take(2).join(',').trim();
        }
      }
    } catch (_) {}

    return '${coords.latitude.toStringAsFixed(4)}, ${coords.longitude.toStringAsFixed(4)}';
  }

  /// Buscador de direcciones, calles, colonias y ciudades 100% gratuito usando Nominatim (OpenStreetMap).
  /// Devuelve hasta 6 coincidencias con coordenadas exactas para hacer zoom y colocar el pin con precisión.
  static Future<List<PlaceSearchResult>> searchAddressSuggestions(
    String rawQuery,
  ) async {
    final trimmed = rawQuery.trim();
    if (trimmed.length < 2) return [];

    final results = <PlaceSearchResult>[];

    try {
      final encoded = Uri.encodeQueryComponent(trimmed);
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=$encoded&countrycodes=mx,us&format=json&addressdetails=1&limit=6',
      );
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'TractoTrackLogisticsApp/1.0',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List;
        for (final item in decoded) {
          final map = item as Map<String, dynamic>;
          final lat = double.tryParse((map['lat'] ?? '').toString());
          final lon = double.tryParse((map['lon'] ?? '').toString());
          if (lat == null || lon == null) continue;

          final displayName = (map['display_name'] ?? '').toString().trim();
          final address = map['address'] as Map<String, dynamic>? ?? {};

          final road = (address['road'] ??
                  address['pedestrian'] ??
                  address['industrial'] ??
                  address['suburb'] ??
                  address['neighbourhood'] ??
                  '')
              .toString()
              .trim();
          final city = (address['city'] ??
                  address['town'] ??
                  address['municipality'] ??
                  address['village'] ??
                  address['county'] ??
                  '')
              .toString()
              .trim();
          final state = (address['state'] ?? '').toString().trim();

          String shortLabel = '';
          if (road.isNotEmpty && city.isNotEmpty) {
            shortLabel = '$road, $city';
          } else if (city.isNotEmpty && state.isNotEmpty && city != state) {
            shortLabel = '$city, $state';
          } else if (city.isNotEmpty) {
            shortLabel = city;
          } else if (displayName.isNotEmpty) {
            shortLabel = displayName.split(',').take(2).join(',').trim();
          } else {
            shortLabel = trimmed;
          }

          results.add(
            PlaceSearchResult(
              shortName: shortLabel,
              fullAddress: displayName.isNotEmpty ? displayName : shortLabel,
              coords: LatLng(lat, lon),
            ),
          );
        }
      }
    } catch (_) {}

    // Respaldo instantáneo con ciudades principales si no hubo red o resultados
    if (results.isEmpty) {
      final lower = trimmed.toLowerCase();
      for (final entry in _knownMexicanCities.entries) {
        if (entry.key.contains(lower)) {
          final title = entry.key
              .split(' ')
              .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
              .join(' ');
          results.add(
            PlaceSearchResult(
              shortName: title,
              fullAddress: '$title, México',
              coords: entry.value,
            ),
          );
        }
      }
    }

    return results;
  }

  /// Calcula la polilínea y distancia en km entre dos coordenadas para previsualizar en el selector de mapa.
  static Future<({List<LatLng> points, double distanceKm})>
      fetchSimpleRoutePreview(LatLng start, LatLng end) async {
    final res = await _fetchOsrmDrivingRouteWithSteps(start, end, '');
    return (points: res.points, distanceKm: res.distanceKm);
  }

  /// Carga ruta, indicaciones estilo Uber y clima.
  /// Si [exactOriginCoords] y [exactDestCoords] vienen definidos desde la tarifa/viaje,
  /// utiliza las coordenadas exactas seleccionadas en el mapa sin margen de error.
  static Future<TripRouteAndWeatherData> loadTripRouteAndWeather({
    required String origenCity,
    required String destinoCity,
    LatLng? exactOriginCoords,
    LatLng? exactDestCoords,
    LatLng? overrideDriverPosition,
    bool tryDeviceGps = true,
  }) async {
    final originCoords = exactOriginCoords ?? await geocodePlace(origenCity);
    final destCoords = exactDestCoords ?? await geocodePlace(destinoCity);

    LatLng startCoords = originCoords;
    bool usingRealGps = false;
    String startLabel = 'Origen ($origenCity)';

    if (overrideDriverPosition != null &&
        isValidDriverGpsForRoute(overrideDriverPosition, originCoords)) {
      startCoords = overrideDriverPosition;
      usingRealGps = true;
      startLabel = 'Posición Actual del Chofer (GPS)';
    } else if (tryDeviceGps) {
      final gpsPos = await tryGetDeviceLocation();
      if (gpsPos != null && isValidDriverGpsForRoute(gpsPos, originCoords)) {
        startCoords = gpsPos;
        usingRealGps = true;
        startLabel = 'Tu Ubicación GPS Actual';
      }
    }

    const distanceCalc = Distance();
    final baseOriginToDestKm =
        distanceCalc.as(LengthUnit.Kilometer, originCoords, destCoords).toDouble() *
            1.22;

    final results = await Future.wait([
      _fetchOsrmDrivingRouteWithSteps(startCoords, destCoords, destinoCity),
      _fetchOpenMeteoWeather(startCoords, startLabel),
      _fetchOpenMeteoWeather(destCoords, 'Destino ($destinoCity)'),
    ]);

    final routeInfo = results[0] as ({
      List<LatLng> points,
      List<NavigationManeuverStep> steps,
      double distanceKm,
      double durationHours,
    });
    final currentWeather = results[1] as WeatherPointInfo;
    final destWeather = results[2] as WeatherPointInfo;

    final totalKm = baseOriginToDestKm > routeInfo.distanceKm
        ? baseOriginToDestKm
        : routeInfo.distanceKm;

    return TripRouteAndWeatherData(
      originLocation: originCoords,
      currentLocation: startCoords,
      currentLocationLabel: startLabel,
      usingRealGps: usingRealGps,
      destinationLocation: destCoords,
      destinationLabel: destinoCity,
      routePolyline: routeInfo.points,
      turnByTurnSteps: routeInfo.steps,
      totalOriginToDestKm: totalKm,
      remainingDistanceKm: routeInfo.distanceKm,
      remainingDurationHours: routeInfo.durationHours,
      currentWeather: currentWeather,
      destinationWeather: destWeather,
    );
  }

  static Future<LatLng?> tryGetDeviceLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 4),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  static Future<LatLng> geocodePlace(String placeName) async {
    final normalized = placeName.trim().toLowerCase();

    for (final entry in _knownMexicanCities.entries) {
      if (normalized == entry.key || normalized.contains(entry.key)) {
        return entry.value;
      }
    }

    try {
      final query = Uri.encodeQueryComponent('$placeName, Mexico');
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1',
      );
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'TractoTrackLogisticsApp/1.0',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List;
        if (decoded.isNotEmpty) {
          final first = decoded.first as Map<String, dynamic>;
          final lat = double.tryParse((first['lat'] ?? '').toString());
          final lon = double.tryParse((first['lon'] ?? '').toString());
          if (lat != null && lon != null) {
            return LatLng(lat, lon);
          }
        }
      }
    } catch (_) {}

    return const LatLng(25.6866, -100.3161);
  }

  /// Obtiene la ruta carretera real + indicaciones giro a giro (`steps=true`) desde OSRM gratis.
  static Future<
      ({
        List<LatLng> points,
        List<NavigationManeuverStep> steps,
        double distanceKm,
        double durationHours,
      })> _fetchOsrmDrivingRouteWithSteps(
    LatLng start,
    LatLng end,
    String destinationName,
  ) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );

      final response =
          await http.get(url).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final distanceMeters =
              double.tryParse((route['distance'] ?? '0').toString()) ?? 0;
          final durationSeconds =
              double.tryParse((route['duration'] ?? '0').toString()) ?? 0;

          final geometry = route['geometry'] as Map<String, dynamic>?;
          final coords = geometry?['coordinates'] as List? ?? [];

          final points = coords.map((c) {
            final pair = c as List;
            final lon = (pair[0] as num).toDouble();
            final lat = (pair[1] as num).toDouble();
            return LatLng(lat, lon);
          }).toList();

          // Extraer indicaciones giro a giro (Turn-by-Turn) de los legs de OSRM
          final legs = route['legs'] as List? ?? [];
          final parsedSteps = <NavigationManeuverStep>[];

          for (final leg in legs) {
            final rawSteps = (leg as Map<String, dynamic>)['steps'] as List? ?? [];
            for (final s in rawSteps) {
              final stepMap = s as Map<String, dynamic>;
              final stepDistMeters =
                  double.tryParse((stepMap['distance'] ?? '0').toString()) ?? 0;
              final stepDurSec =
                  double.tryParse((stepMap['duration'] ?? '0').toString()) ?? 0;
              final roadName = (stepMap['name'] ?? '').toString().trim();
              final ref = (stepMap['ref'] ?? '').toString().trim();
              final fullRoad = [
                if (ref.isNotEmpty) 'Carr. $ref',
                if (roadName.isNotEmpty) roadName,
              ].join(' · ');

              final maneuver =
                  stepMap['maneuver'] as Map<String, dynamic>? ?? {};
              final mType = (maneuver['type'] ?? 'continue').toString();
              final mModifier = (maneuver['modifier'] ?? '').toString();
              final locList = maneuver['location'] as List?;
              final stepLatLng = (locList != null && locList.length >= 2)
                  ? LatLng(
                      (locList[1] as num).toDouble(),
                      (locList[0] as num).toDouble(),
                    )
                  : start;

              final (instructionText, iconData) = _translateManeuverToSpanish(
                mType,
                mModifier,
                fullRoad.isEmpty ? 'la autopista principal' : fullRoad,
                destinationName,
              );

              if (stepDistMeters > 30 || mType == 'arrive' || mType == 'depart') {
                parsedSteps.add(
                  NavigationManeuverStep(
                    instruction: instructionText,
                    roadName:
                        fullRoad.isEmpty ? 'Ruta Federal' : fullRoad,
                    distanceKm: stepDistMeters / 1000.0,
                    durationMinutes: stepDurSec / 60.0,
                    icon: iconData,
                    location: stepLatLng,
                  ),
                );
              }
            }
          }

          if (points.isNotEmpty) {
            return (
              points: points,
              steps: parsedSteps.isNotEmpty
                  ? parsedSteps
                  : _fallbackSteps(start, end, destinationName),
              distanceKm: distanceMeters / 1000.0,
              durationHours: durationSeconds / 3600.0,
            );
          }
        }
      }
    } catch (_) {}

    const distanceCalc = Distance();
    final km = distanceCalc.as(LengthUnit.Kilometer, start, end).toDouble();
    return (
      points: [start, end],
      steps: _fallbackSteps(start, end, destinationName),
      distanceKm: km,
      durationHours: km / 75.0,
    );
  }

  static (String, IconData) _translateManeuverToSpanish(
    String type,
    String modifier,
    String road,
    String destinationName,
  ) {
    if (type == 'depart') {
      return ('Inicia ruta e incorpórate a $road', Icons.navigation_rounded);
    }
    if (type == 'arrive') {
      return (
        'Llegada a destino en $destinationName',
        Icons.flag_circle_rounded,
      );
    }
    if (type == 'roundabout' || type == 'rotary') {
      return (
        'En la glorieta, toma la salida hacia $road',
        Icons.roundabout_right_rounded,
      );
    }
    if (type == 'merge') {
      return ('Incorpórate a $road', Icons.merge_rounded);
    }
    if (type == 'on ramp' || type == 'off ramp') {
      return (
        'Toma la rampa de autopista hacia $road',
        Icons.ramp_right_rounded,
      );
    }
    if (type == 'fork') {
      if (modifier.contains('left')) {
        return (
          'En la bifurcación mantente a la izquierda por $road',
          Icons.fork_left_rounded,
        );
      }
      return (
        'En la bifurcación mantente a la derecha por $road',
        Icons.fork_right_rounded,
      );
    }

    if (modifier.contains('sharp left') || modifier == 'left') {
      return ('Gira a la izquierda hacia $road', Icons.turn_left_rounded);
    }
    if (modifier.contains('slight left')) {
      return (
        'Continúa ligeramente a la izquierda por $road',
        Icons.turn_slight_left_rounded,
      );
    }
    if (modifier.contains('sharp right') || modifier == 'right') {
      return ('Gira a la derecha hacia $road', Icons.turn_right_rounded);
    }
    if (modifier.contains('slight right')) {
      return (
        'Continúa ligeramente a la derecha por $road',
        Icons.turn_slight_right_rounded,
      );
    }
    if (modifier.contains('uturn')) {
      return ('Retorno en U hacia $road', Icons.u_turn_left_rounded);
    }

    return ('Continúa recto por $road', Icons.straight_rounded);
  }

  static List<NavigationManeuverStep> _fallbackSteps(
    LatLng start,
    LatLng end,
    String destinationName,
  ) {
    return [
      NavigationManeuverStep(
        instruction: 'Inicia marcha por Autopista Federal hacia $destinationName',
        roadName: 'Autopista Federal',
        distanceKm: 18.5,
        durationMinutes: 15,
        icon: Icons.navigation_rounded,
        location: start,
      ),
      NavigationManeuverStep(
        instruction: 'Mantente en carril de carga pesada por cuota principal',
        roadName: 'Libramiento de Cuota',
        distanceKm: 85.0,
        durationMinutes: 65,
        icon: Icons.straight_rounded,
        location: start,
      ),
      NavigationManeuverStep(
        instruction: 'Llegada a patio de descarga en $destinationName',
        roadName: destinationName,
        distanceKm: 0.0,
        durationMinutes: 0,
        icon: Icons.flag_circle_rounded,
        location: end,
      ),
    ];
  }

  static Future<WeatherPointInfo> _fetchOpenMeteoWeather(
    LatLng coords,
    String placeLabel,
  ) async {
    try {
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${coords.latitude}'
        '&longitude=${coords.longitude}'
        '&current=temperature_2m,weather_code,wind_speed_10m'
        '&timezone=auto',
      );

      final response =
          await http.get(url).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final current = data['current'] as Map<String, dynamic>? ?? {};

        final temp =
            double.tryParse((current['temperature_2m'] ?? '24').toString()) ??
                24.0;
        final wind =
            double.tryParse((current['wind_speed_10m'] ?? '14').toString()) ??
                14.0;
        final code =
            int.tryParse((current['weather_code'] ?? '0').toString()) ?? 0;

        final (desc, icon) = _interpretWeatherCode(code);

        return WeatherPointInfo(
          placeLabel: placeLabel,
          temperatureC: temp,
          windSpeedKmh: wind,
          weatherCode: code,
          description: desc,
          icon: icon,
        );
      }
    } catch (_) {}

    return WeatherPointInfo(
      placeLabel: placeLabel,
      temperatureC: 24.0,
      windSpeedKmh: 15.0,
      weatherCode: 0,
      description: 'Despejado',
      icon: Icons.wb_sunny_outlined,
    );
  }

  static (String, IconData) _interpretWeatherCode(int code) {
    if (code == 0) {
      return ('Cielo Despejado', Icons.wb_sunny_rounded);
    } else if (code >= 1 && code <= 3) {
      return ('Parcialmente Nublado', Icons.cloud_queue_rounded);
    } else if (code == 45 || code == 48) {
      return ('Neblina en Ruta', Icons.foggy);
    } else if (code >= 51 && code <= 67) {
      return ('Lluvia Ligera / Moderada', Icons.grain_rounded);
    } else if (code >= 71 && code <= 77) {
      return ('Nieve / Granizo', Icons.ac_unit_rounded);
    } else if (code >= 80 && code <= 82) {
      return ('Chubascos en Ruta', Icons.umbrella_rounded);
    } else if (code >= 95) {
      return ('Tormenta Eléctrica', Icons.thunderstorm_rounded);
    }
    return ('Clima Estable', Icons.wb_cloudy_outlined);
  }
}
