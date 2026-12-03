import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../models/trip_model.dart';

class TripRepository {
  /// Obtiene los viajes. Si se pasa [choferUsername], filtra estrictamente
  /// por los viajes asignados a ese usuario de chofer.
  Future<List<TripItem>> fetchTrips({
    String? choferUsername,
  }) async {
    String url = ApiConstants.tripsEndpoint;
    if (choferUsername != null && choferUsername.trim().isNotEmpty) {
      final cleanUser = choferUsername.trim().toLowerCase();
      url = '$url?choferUsername=${Uri.encodeQueryComponent(cleanUser)}';
    }

    final data = await ApiClient.get(url);
    final list = (data['trips'] as List? ?? [])
        .map((e) => TripItem.fromJson(e as Map<String, dynamic>))
        .toList();

    // Garantizar en el cliente que solo queden los del chofer solicitado
    if (choferUsername != null && choferUsername.trim().isNotEmpty) {
      final target = choferUsername.trim().toLowerCase();
      return list
          .where((t) => t.choferUsername.toLowerCase() == target)
          .toList();
    }

    return list;
  }

  Future<TripItem> createTrip({
    String? folio,
    required String cliente,
    required String origen,
    required String destino,
    double? origenLat,
    double? origenLng,
    double? destinoLat,
    double? destinoLng,
    required String choferUsername,
    required String choferNombre,
    required String unidadPlaca,
    required double tarifa,
    double? anticipo,
    String estado = 'PENDIENTE',
  }) async {
    final data = await ApiClient.post(
      ApiConstants.tripsEndpoint,
      body: {
        if (folio != null && folio.trim().isNotEmpty) 'folio': folio.trim(),
        'cliente': cliente,
        'origen': origen,
        'destino': destino,
        'origenLat': ?origenLat,
        'origenLng': ?origenLng,
        'destinoLat': ?destinoLat,
        'destinoLng': ?destinoLng,
        'choferUsername': choferUsername.trim().toLowerCase(),
        'choferNombre': choferNombre,
        'unidadPlaca': unidadPlaca,
        'tarifa': tarifa,
        'estado': estado,
        'anticipo': ?anticipo,
      },
    );

    return TripItem.fromJson(data['trip'] as Map<String, dynamic>);
  }

  Future<TripItem> updateTripStatus({
    required String tripId,
    required String estado, // 'PENDIENTE' | 'EN CURSO' | 'COMPLETADO'
  }) async {
    final data = await ApiClient.patch(
      '${ApiConstants.tripsEndpoint}/$tripId/status',
      body: {
        'estado': estado,
      },
    );
    return TripItem.fromJson(data['trip'] as Map<String, dynamic>);
  }

  Future<TripItem> updateSettlementStatus({
    required String tripId,
    required String estadoLiquidacion, // 'PENDIENTE' | 'EN CURSO' | 'COMPLETADA'
  }) async {
    final data = await ApiClient.patch(
      '${ApiConstants.tripsEndpoint}/$tripId/settlement',
      body: {
        'estadoLiquidacion': estadoLiquidacion,
      },
    );
    return TripItem.fromJson(data['trip'] as Map<String, dynamic>);
  }

  /// Sprint 10 (S10-01): Consulta la liquidación automatizada calculada por el backend (US-13).
  Future<Map<String, dynamic>?> fetchTripSettlement(String tripId) async {
    try {
      final data = await ApiClient.get(
        '${ApiConstants.tripsEndpoint}/$tripId/settlement',
      );
      return data['settlement'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  /// Sprint 10 (S10-02): Obtiene el reporte consolidado de fletes y gastos por chofer y camión.
  Future<Map<String, dynamic>?> fetchConsolidatedReport({
    String? choferUsername,
    String? unidadPlaca,
  }) async {
    try {
      final params = <String>[];
      if (choferUsername != null && choferUsername.trim().isNotEmpty) {
        params.add(
          'choferUsername=${Uri.encodeQueryComponent(choferUsername.trim().toLowerCase())}',
        );
      }
      if (unidadPlaca != null && unidadPlaca.trim().isNotEmpty) {
        params.add(
          'unidadPlaca=${Uri.encodeQueryComponent(unidadPlaca.trim().toUpperCase())}',
        );
      }
      final query = params.isEmpty ? '' : '?${params.join('&')}';
      final data = await ApiClient.get(
        '${ApiConstants.consolidatedReportEndpoint}$query',
      );
      return data['report'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  /// Actualiza la ubicación GPS en tiempo real del chofer, cuántos km/minutos le faltan
  /// y su siguiente indicación de ruta para que el dueño de la flotilla lo monitoree.
  Future<TripItem?> updateLiveTelemetry({
    required String tripId,
    required double currentLat,
    required double currentLng,
    required double remainingKm,
    required double remainingMinutes,
    required String nextInstruction,
  }) async {
    try {
      final data = await ApiClient.patch(
        '${ApiConstants.tripsEndpoint}/$tripId/telemetry',
        body: {
          'currentLat': currentLat,
          'currentLng': currentLng,
          'remainingKm': remainingKm,
          'remainingMinutes': remainingMinutes,
          'nextInstruction': nextInstruction,
        },
      );
      return TripItem.fromJson(data['trip'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
