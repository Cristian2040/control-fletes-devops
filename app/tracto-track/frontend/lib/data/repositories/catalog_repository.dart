import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../models/catalog_models.dart';

class AllCatalogsResponse {
  final List<TruckCatalogItem> trucks;
  final List<DriverCatalogItem> drivers;
  final List<ClientCatalogItem> clients;
  final List<RateCatalogItem> rates;

  const AllCatalogsResponse({
    required this.trucks,
    required this.drivers,
    required this.clients,
    required this.rates,
  });
}

class CatalogRepository {
  Future<AllCatalogsResponse> fetchAllCatalogs() async {
    final data = await ApiClient.get(ApiConstants.catalogsEndpoint);

    final trucksList = (data['trucks'] as List? ?? [])
        .map((e) => TruckCatalogItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final driversList = (data['drivers'] as List? ?? [])
        .map((e) => DriverCatalogItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final clientsList = (data['clients'] as List? ?? [])
        .map((e) => ClientCatalogItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final ratesList = (data['rates'] as List? ?? [])
        .map((e) => RateCatalogItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return AllCatalogsResponse(
      trucks: trucksList,
      drivers: driversList,
      clients: clientsList,
      rates: ratesList,
    );
  }

  Future<TruckCatalogItem> createTruck({
    required String placa,
    required String modelo,
    required int anio,
    int odometro = 0,
    String estado = 'Disponible',
  }) async {
    final data = await ApiClient.post(
      ApiConstants.trucksEndpoint,
      body: {
        'placa': placa,
        'modelo': modelo,
        'anio': anio,
        'odometro': odometro,
        'estado': estado,
      },
    );
    return TruckCatalogItem.fromJson(data['truck'] as Map<String, dynamic>);
  }

  Future<DriverCatalogItem> createDriver({
    required String nombre,
    required String username,
    required String password,
    String licencia = 'Licencia Federal B',
    String unidadAsignada = 'Sin asignar',
    String telefono = '',
    String estadoOperativo = 'Disponible',
  }) async {
    final data = await ApiClient.post(
      ApiConstants.driversEndpoint,
      body: {
        'nombre': nombre,
        'username': username,
        'password': password,
        'licencia': licencia,
        'unidadAsignada': unidadAsignada,
        'telefono': telefono,
        'estadoOperativo': estadoOperativo,
      },
    );
    return DriverCatalogItem.fromJson(data['driver'] as Map<String, dynamic>);
  }

  Future<ClientCatalogItem> createClient({
    required String nombreEmpresa,
    String rfc = '',
    String contacto = '',
    String rutaFrecuente = 'Ruta Nacional',
  }) async {
    final data = await ApiClient.post(
      ApiConstants.clientsEndpoint,
      body: {
        'nombreEmpresa': nombreEmpresa,
        'rfc': rfc,
        'contacto': contacto,
        'rutaFrecuente': rutaFrecuente,
      },
    );
    return ClientCatalogItem.fromJson(data['client'] as Map<String, dynamic>);
  }

  Future<RateCatalogItem> createRate({
    required String origen,
    required String destino,
    required double tarifaPactada,
    String cliente = 'General',
    double? anticipoSugerido,
    double? origenLat,
    double? origenLng,
    double? destinoLat,
    double? destinoLng,
    double? distanciaKm,
  }) async {
    final data = await ApiClient.post(
      ApiConstants.ratesEndpoint,
      body: {
        'origen': origen,
        'destino': destino,
        'cliente': cliente,
        'tarifaPactada': tarifaPactada,
        'anticipoSugerido': ?anticipoSugerido,
        'origenLat': ?origenLat,
        'origenLng': ?origenLng,
        'destinoLat': ?destinoLat,
        'destinoLng': ?destinoLng,
        'distanciaKm': ?distanciaKm,
      },
    );
    return RateCatalogItem.fromJson(data['rate'] as Map<String, dynamic>);
  }

  // --------------------------------------------------------------------------
  // EDICIÓN DE CATÁLOGOS (Sprint 6 - PUT /api/catalogs/.../:id)
  // --------------------------------------------------------------------------
  Future<TruckCatalogItem> updateTruck({
    required String id,
    required String placa,
    required String modelo,
    required int anio,
    required int odometro,
    required String estado,
  }) async {
    final data = await ApiClient.put(
      '${ApiConstants.trucksEndpoint}/$id',
      body: {
        'placa': placa,
        'modelo': modelo,
        'anio': anio,
        'odometro': odometro,
        'estado': estado,
      },
    );
    return TruckCatalogItem.fromJson(data['truck'] as Map<String, dynamic>);
  }

  Future<DriverCatalogItem> updateDriver({
    required String id,
    required String nombre,
    required String licencia,
    required String unidadAsignada,
    required String estadoOperativo,
    String? password,
  }) async {
    final data = await ApiClient.put(
      '${ApiConstants.driversEndpoint}/$id',
      body: {
        'nombre': nombre,
        'licencia': licencia,
        'unidadAsignada': unidadAsignada,
        'estadoOperativo': estadoOperativo,
        if (password != null && password.trim().isNotEmpty)
          'password': password.trim(),
      },
    );
    return DriverCatalogItem.fromJson(data['driver'] as Map<String, dynamic>);
  }

  Future<ClientCatalogItem> updateClient({
    required String id,
    required String nombreEmpresa,
    required String rfc,
    required String contacto,
    required String rutaFrecuente,
    required String estado,
  }) async {
    final data = await ApiClient.put(
      '${ApiConstants.clientsEndpoint}/$id',
      body: {
        'nombreEmpresa': nombreEmpresa,
        'rfc': rfc,
        'contacto': contacto,
        'rutaFrecuente': rutaFrecuente,
        'estado': estado,
      },
    );
    return ClientCatalogItem.fromJson(data['client'] as Map<String, dynamic>);
  }

  Future<RateCatalogItem> updateRate({
    required String id,
    required String origen,
    required String destino,
    required String cliente,
    required double tarifaPactada,
    required double anticipoSugerido,
    required String estado,
  }) async {
    final data = await ApiClient.put(
      '${ApiConstants.ratesEndpoint}/$id',
      body: {
        'origen': origen,
        'destino': destino,
        'cliente': cliente,
        'tarifaPactada': tarifaPactada,
        'anticipoSugerido': anticipoSugerido,
        'estado': estado,
      },
    );
    return RateCatalogItem.fromJson(data['rate'] as Map<String, dynamic>);
  }

  // --------------------------------------------------------------------------
  // ELIMINACIÓN DE CATÁLOGOS (DELETE /api/catalogs/.../:id)
  // --------------------------------------------------------------------------
  Future<String> deleteTruck(String id) async {
    final data = await ApiClient.delete('${ApiConstants.trucksEndpoint}/$id');
    return (data['message'] ?? 'Camión eliminado correctamente').toString();
  }

  Future<String> deleteDriver(String id) async {
    final data = await ApiClient.delete('${ApiConstants.driversEndpoint}/$id');
    return (data['message'] ?? 'Chofer eliminado correctamente').toString();
  }

  Future<String> deleteClient(String id) async {
    final data = await ApiClient.delete('${ApiConstants.clientsEndpoint}/$id');
    return (data['message'] ?? 'Cliente eliminado correctamente').toString();
  }

  Future<String> deleteRate(String id) async {
    final data = await ApiClient.delete('${ApiConstants.ratesEndpoint}/$id');
    return (data['message'] ?? 'Tarifa eliminada correctamente').toString();
  }
}
