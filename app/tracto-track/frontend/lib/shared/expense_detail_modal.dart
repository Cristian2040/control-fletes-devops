import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../data/models/expense_model.dart';

/// Muestra una hoja modal con todo el detalle del gasto/comprobante.
/// Si [isAdmin] es true, muestra los botones para Aceptar (Aprobar) o Rechazar el gasto.
Future<ExpenseItem?> showExpenseDetailModal(
  BuildContext context, {
  required ExpenseItem expense,
  bool isAdmin = false,
  Future<ExpenseItem> Function(String newStatus)? onUpdateStatus,
}) {
  return showModalBottomSheet<ExpenseItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF101216),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return _ExpenseDetailSheetContent(
        expense: expense,
        isAdmin: isAdmin,
        onUpdateStatus: onUpdateStatus,
      );
    },
  );
}

class _ExpenseDetailSheetContent extends StatefulWidget {
  final ExpenseItem expense;
  final bool isAdmin;
  final Future<ExpenseItem> Function(String newStatus)? onUpdateStatus;

  const _ExpenseDetailSheetContent({
    required this.expense,
    required this.isAdmin,
    this.onUpdateStatus,
  });

  @override
  State<_ExpenseDetailSheetContent> createState() =>
      _ExpenseDetailSheetContentState();
}

class _ExpenseDetailSheetContentState
    extends State<_ExpenseDetailSheetContent> {
  bool _isProcessing = false;
  late String _currentStatus;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.expense.estadoAuditoria;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'aprobado':
        return const Color(0xFF23D18B);
      case 'rechazado':
        return const Color(0xFFF25F5C);
      default:
        return const Color(0xFFF3B33D);
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'aprobado':
        return const Color(0xFF082218);
      case 'rechazado':
        return const Color(0xFF2B1216);
      default:
        return const Color(0xFF281A05);
    }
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

  Uint8List? _tryDecodeBase64Photo(String raw) {
    if (raw.isEmpty ||
        raw == 'COMPRESSED_TICKET_US09COMP' ||
        raw == 'COMPRESSED_OFFLINE_US09') {
      return null;
    }
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleDecision(String newStatus) async {
    if (widget.onUpdateStatus == null) return;
    setState(() => _isProcessing = true);
    try {
      final updated = await widget.onUpdateStatus!(newStatus);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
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
    final exp = widget.expense;
    final badgeColor = _statusColor(_currentStatus);
    final badgeBg = _statusBgColor(_currentStatus);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera con Logo Tracto Track + Título + Botón cerrar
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
                        const Text(
                          'Detalle del Comprobante',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Folio ${exp.codigoTicket} · Flete ${exp.tripFolio}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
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
              const SizedBox(height: 16),

              // Tarjeta principal de Monto + Tipo + Estado de Auditoría
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF16181D),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF20232A),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _iconForType(exp.tipo),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exp.tipo,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: badgeColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 6.5,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _currentStatus.toUpperCase(),
                                  style: TextStyle(
                                    color: badgeColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          exp.formattedAmount,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'MXN',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tabla de datos detallados del ticket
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
                    _DetailInfoRow(
                      label: 'Chofer / Operador:',
                      value: '${exp.choferNombre} (@${exp.choferUsername})',
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Camión / Unidad:',
                      value: exp.unidadPlaca,
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Flete Asignado:',
                      value: exp.tripFolio,
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Proveedor / Estación:',
                      value: exp.proveedor,
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Hora de Captura:',
                      value: '${exp.hora} hrs',
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Lectura de Odómetro:',
                      value: '${exp.odometro} km',
                    ),
                    const _DetailDivider(),
                    _DetailInfoRow(
                      label: 'Sincronización:',
                      value: exp.sincronizado
                          ? 'SINCRONIZADO (US-09comp)'
                          : 'Pendiente de red',
                      valueColor: const Color(0xFF23D18B),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Vista previa real o simulada de la evidencia fotográfica del ticket
              Builder(
                builder: (context) {
                  final photoBytes =
                      _tryDecodeBase64Photo(exp.evidenciaBase64);
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131417),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1C1F26),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                color: Color(0xFF5997FF),
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Evidencia Fotográfica Adjunta',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ticket_${exp.codigoTicket.replaceAll('#', '')}.jpg · ${exp.tamanoOriginalKb} KB → ${exp.tamanoComprimidoKb} KB',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.45),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.verified_outlined,
                              color: Color(0xFF23D18B),
                              size: 20,
                            ),
                          ],
                        ),
                        if (photoBytes != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              photoBytes,
                              width: double.infinity,
                              height: 190,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // Si es Admin: Botones para Rechazar o Aceptar el gasto
              if (widget.isAdmin)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleDecision('rechazado'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFF25F5C),
                            backgroundColor: const Color(0xFF231114),
                            side: BorderSide(
                              color: const Color(0xFFF25F5C)
                                  .withValues(alpha: 0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 19),
                          label: const Text(
                            'Rechazar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isProcessing
                              ? null
                              : () => _handleDecision('aprobado'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF23D18B),
                            foregroundColor: Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isProcessing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 20),
                          label: const Text(
                            'Aceptar Gasto',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Cerrar Detalle',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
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

class _DetailInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailInfoRow({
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

class _DetailDivider extends StatelessWidget {
  const _DetailDivider();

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
