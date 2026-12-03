class ExpenseItem {
  final String id;
  final String codigoTicket;
  final String tripFolio;
  final String choferUsername;
  final String choferNombre;
  final String unidadPlaca;
  final String tipo; // 'Diésel' | 'Fluidos' | 'Viáticos'
  final double monto;
  final int odometro;
  final String proveedor;
  final String hora;
  final bool sincronizado;
  final String estadoAuditoria; // 'pendiente' | 'aprobado' | 'rechazado'
  final String evidenciaBase64;
  final int tamanoOriginalKb;
  final int tamanoComprimidoKb;

  const ExpenseItem({
    required this.id,
    required this.codigoTicket,
    required this.tripFolio,
    required this.choferUsername,
    required this.choferNombre,
    required this.unidadPlaca,
    required this.tipo,
    required this.monto,
    required this.odometro,
    required this.proveedor,
    required this.hora,
    this.sincronizado = true,
    this.estadoAuditoria = 'pendiente',
    this.evidenciaBase64 = '',
    this.tamanoOriginalKb = 1480,
    this.tamanoComprimidoKb = 172,
  });

  String get formattedAmount => '\$${monto.toStringAsFixed(2)}';
  String get providerAndTime => '$proveedor · $hora';
  String get ticketCodeAndOdometer => '$codigoTicket · Odómetro: $odometro km';

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    return ExpenseItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      codigoTicket: (json['codigoTicket'] ?? '#TT-240918-01').toString(),
      tripFolio: (json['tripFolio'] ?? 'FL-901').toString(),
      choferUsername: (json['choferUsername'] ?? 'chofer1').toString(),
      choferNombre: (json['choferNombre'] ?? 'Jorge González').toString(),
      unidadPlaca: (json['unidadPlaca'] ?? 'NLZ-8823-A').toString(),
      tipo: (json['tipo'] ?? 'Diésel').toString(),
      monto: double.tryParse((json['monto'] ?? '0').toString()) ?? 0,
      odometro: int.tryParse((json['odometro'] ?? '148320').toString()) ??
          148320,
      proveedor: (json['proveedor'] ?? '').toString(),
      hora: (json['hora'] ?? '09:00').toString(),
      sincronizado: json['sincronizado'] != false,
      estadoAuditoria: (json['estadoAuditoria'] ?? 'pendiente').toString(),
      evidenciaBase64: (json['evidenciaBase64'] ?? '').toString(),
      tamanoOriginalKb:
          int.tryParse((json['tamanoOriginalKb'] ?? '1480').toString()) ??
              1480,
      tamanoComprimidoKb:
          int.tryParse((json['tamanoComprimidoKb'] ?? '172').toString()) ??
              172,
    );
  }
}
