class TruckCatalogItem {
  final String id;
  final String placa;
  final String modelo;
  final int anio;
  final int odometro;
  final String estado;

  const TruckCatalogItem({
    required this.id,
    required this.placa,
    required this.modelo,
    required this.anio,
    required this.odometro,
    required this.estado,
  });

  String get subtitle => '$modelo · $anio';

  factory TruckCatalogItem.fromJson(Map<String, dynamic> json) {
    return TruckCatalogItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      placa: (json['placa'] ?? '').toString(),
      modelo: (json['modelo'] ?? '').toString(),
      anio: int.tryParse((json['anio'] ?? '2024').toString()) ?? 2024,
      odometro: int.tryParse((json['odometro'] ?? '0').toString()) ?? 0,
      estado: (json['estado'] ?? 'Disponible').toString(),
    );
  }
}

class DriverCatalogItem {
  final String id;
  final String nombre;
  final String username;
  final String licencia;
  final String unidadAsignada;
  final String estadoOperativo;
  final String telefono;

  const DriverCatalogItem({
    required this.id,
    required this.nombre,
    required this.username,
    required this.licencia,
    required this.unidadAsignada,
    required this.estadoOperativo,
    required this.telefono,
  });

  String get subtitle => '$licencia · $unidadAsignada (@$username)';

  factory DriverCatalogItem.fromJson(Map<String, dynamic> json) {
    return DriverCatalogItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      nombre: (json['nombre'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      licencia: (json['licencia'] ?? 'Licencia Federal B').toString(),
      unidadAsignada: (json['unidadAsignada'] ?? 'Sin asignar').toString(),
      estadoOperativo: (json['estadoOperativo'] ?? 'Disponible').toString(),
      telefono: (json['telefono'] ?? '').toString(),
    );
  }
}

class ClientCatalogItem {
  final String id;
  final String nombreEmpresa;
  final String rfc;
  final String contacto;
  final String rutaFrecuente;
  final String estado;

  const ClientCatalogItem({
    required this.id,
    required this.nombreEmpresa,
    required this.rfc,
    required this.contacto,
    required this.rutaFrecuente,
    required this.estado,
  });

  String get subtitle => 'Ruta frecuente: $rutaFrecuente';

  factory ClientCatalogItem.fromJson(Map<String, dynamic> json) {
    return ClientCatalogItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      nombreEmpresa: (json['nombreEmpresa'] ?? '').toString(),
      rfc: (json['rfc'] ?? '').toString(),
      contacto: (json['contacto'] ?? '').toString(),
      rutaFrecuente: (json['rutaFrecuente'] ?? 'Ruta Nacional').toString(),
      estado: (json['estado'] ?? 'Activo').toString(),
    );
  }
}

class RateCatalogItem {
  final String id;
  final String origen;
  final String destino;
  final double? origenLat;
  final double? origenLng;
  final double? destinoLat;
  final double? destinoLng;
  final double distanciaKm;
  final String cliente;
  final double tarifaPactada;
  final double anticipoSugerido;
  final String estado;

  const RateCatalogItem({
    required this.id,
    required this.origen,
    required this.destino,
    this.origenLat,
    this.origenLng,
    this.destinoLat,
    this.destinoLng,
    this.distanciaKm = 0,
    required this.cliente,
    required this.tarifaPactada,
    required this.anticipoSugerido,
    required this.estado,
  });

  String get title => '$origen → $destino';
  String get subtitle => distanciaKm > 0
      ? 'Tarifa: \$${tarifaPactada.toStringAsFixed(0)} MXN · ${distanciaKm.toStringAsFixed(0)} km · $cliente'
      : 'Tarifa pactada: \$${tarifaPactada.toStringAsFixed(0)} MXN · $cliente';

  factory RateCatalogItem.fromJson(Map<String, dynamic> json) {
    return RateCatalogItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      origen: (json['origen'] ?? '').toString(),
      destino: (json['destino'] ?? '').toString(),
      origenLat: json['origenLat'] != null
          ? double.tryParse(json['origenLat'].toString())
          : null,
      origenLng: json['origenLng'] != null
          ? double.tryParse(json['origenLng'].toString())
          : null,
      destinoLat: json['destinoLat'] != null
          ? double.tryParse(json['destinoLat'].toString())
          : null,
      destinoLng: json['destinoLng'] != null
          ? double.tryParse(json['destinoLng'].toString())
          : null,
      distanciaKm:
          double.tryParse((json['distanciaKm'] ?? '0').toString()) ?? 0,
      cliente: (json['cliente'] ?? 'General').toString(),
      tarifaPactada:
          double.tryParse((json['tarifaPactada'] ?? '0').toString()) ?? 0,
      anticipoSugerido:
          double.tryParse((json['anticipoSugerido'] ?? '0').toString()) ?? 0,
      estado: (json['estado'] ?? 'Vigente').toString(),
    );
  }
}
