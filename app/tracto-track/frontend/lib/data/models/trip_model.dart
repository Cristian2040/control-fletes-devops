class TripItem {
  final String id;
  final String folio;
  final String cliente;
  final String origen;
  final String destino;
  final double? origenLat;
  final double? origenLng;
  final double? destinoLat;
  final double? destinoLng;
  final String choferUsername;
  final String choferNombre;
  final String unidadPlaca;
  final String unidadModelo;
  final int odometroInicial;
  final double tarifa;
  final double anticipo;
  final String estado;
  final String estadoLiquidacion; // 'PENDIENTE' | 'EN CURSO' | 'COMPLETADA'
  final double? currentLat;
  final double? currentLng;
  final double remainingKm;
  final double remainingMinutes;
  final String nextInstruction;
  final String? lastLocationUpdate;

  const TripItem({
    required this.id,
    required this.folio,
    required this.cliente,
    required this.origen,
    required this.destino,
    this.origenLat,
    this.origenLng,
    this.destinoLat,
    this.destinoLng,
    required this.choferUsername,
    required this.choferNombre,
    required this.unidadPlaca,
    required this.unidadModelo,
    required this.odometroInicial,
    required this.tarifa,
    required this.anticipo,
    required this.estado,
    this.estadoLiquidacion = 'PENDIENTE',
    this.currentLat,
    this.currentLng,
    this.remainingKm = 0,
    this.remainingMinutes = 0,
    this.nextInstruction = '',
    this.lastLocationUpdate,
  });

  String get routeText => '$origen a $destino';
  String get driverAndUnit => '$choferNombre · $unidadPlaca';

  bool get isPendiente {
    final s = estado.toUpperCase();
    return s == 'PENDIENTE' || s == 'PROGRAMADO';
  }

  bool get isEnCurso {
    final s = estado.toUpperCase();
    return s == 'EN CURSO' || s == 'EN RUTA';
  }

  bool get isCompletado {
    final s = estado.toUpperCase();
    return s == 'COMPLETADO' || s == 'FINALIZADO';
  }

  String get normalizedStatusLabel {
    if (isPendiente) return 'PENDIENTE';
    if (isCompletado) return 'COMPLETADO';
    return 'EN CURSO';
  }

  bool get isSettlementPendiente =>
      estadoLiquidacion.toUpperCase() == 'PENDIENTE';
  bool get isSettlementEnCurso =>
      estadoLiquidacion.toUpperCase() == 'EN CURSO';
  bool get isSettlementCompletada =>
      estadoLiquidacion.toUpperCase() == 'COMPLETADA' ||
      estadoLiquidacion.toUpperCase() == 'LIQUIDADA';

  String get normalizedSettlementLabel {
    if (isSettlementCompletada) return 'COMPLETADA';
    if (isSettlementEnCurso) return 'EN CURSO';
    return 'PENDIENTE';
  }

  String get formattedTarifa {
    final intVal = tarifa.round();
    final str = intVal.toString();
    if (str.length > 3) {
      final thousands = str.substring(0, str.length - 3);
      final hundreds = str.substring(str.length - 3);
      return 'Tarifa: \$$thousands,$hundreds';
    }
    return 'Tarifa: \$$str';
  }

  factory TripItem.fromJson(Map<String, dynamic> json) {
    return TripItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      folio: (json['folio'] ?? 'FL-900').toString(),
      cliente: (json['cliente'] ?? '').toString(),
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
      choferUsername:
          (json['choferUsername'] ?? '').toString().trim().toLowerCase(),
      choferNombre: (json['choferNombre'] ?? '').toString(),
      unidadPlaca: (json['unidadPlaca'] ?? '').toString(),
      unidadModelo:
          (json['unidadModelo'] ?? 'Kenworth T680 · 2021').toString(),
      odometroInicial:
          int.tryParse((json['odometroInicial'] ?? '148320').toString()) ??
              148320,
      tarifa: double.tryParse((json['tarifa'] ?? '0').toString()) ?? 0,
      anticipo: double.tryParse((json['anticipo'] ?? '0').toString()) ?? 0,
      estado: (json['estado'] ?? 'PENDIENTE').toString(),
      estadoLiquidacion:
          (json['estadoLiquidacion'] ?? 'PENDIENTE').toString(),
      currentLat: json['currentLat'] != null
          ? double.tryParse(json['currentLat'].toString())
          : null,
      currentLng: json['currentLng'] != null
          ? double.tryParse(json['currentLng'].toString())
          : null,
      remainingKm:
          double.tryParse((json['remainingKm'] ?? '0').toString()) ?? 0,
      remainingMinutes:
          double.tryParse((json['remainingMinutes'] ?? '0').toString()) ?? 0,
      nextInstruction: (json['nextInstruction'] ?? '').toString(),
      lastLocationUpdate: json['lastLocationUpdate']?.toString(),
    );
  }
}
