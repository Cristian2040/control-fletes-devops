import 'package:flutter/material.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../shared/expense_detail_modal.dart';

class AdminAuditoriaView extends StatefulWidget {
  final VoidCallback onBackToTablero;

  const AdminAuditoriaView({
    super.key,
    required this.onBackToTablero,
  });

  @override
  State<AdminAuditoriaView> createState() => _AdminAuditoriaViewState();
}

class _AdminAuditoriaViewState extends State<AdminAuditoriaView> {
  final ExpenseRepository _expenseRepository = ExpenseRepository();

  bool _isLoading = true;
  int _filterTab = 0; // 0: Pendientes, 1: Todos (Pendientes, Aprobados, Rechazados)

  List<ExpenseItem> _allExpenses = [
    const ExpenseItem(
      id: '1',
      codigoTicket: '#TT-240918-01',
      tripFolio: 'FL-901',
      choferUsername: 'chofer1',
      choferNombre: 'Jorge González',
      unidadPlaca: 'NLZ-8823-A',
      tipo: 'Diésel',
      monto: 1240.00,
      odometro: 148320,
      proveedor: 'PEMEX Nuevo Laredo',
      hora: '07:42',
      sincronizado: true,
      estadoAuditoria: 'pendiente',
    ),
    const ExpenseItem(
      id: '3',
      codigoTicket: '#TT-240918-03',
      tripFolio: 'FL-901',
      choferUsername: 'chofer1',
      choferNombre: 'Jorge González',
      unidadPlaca: 'NLZ-8823-A',
      tipo: 'Viáticos',
      monto: 650.00,
      odometro: 148600,
      proveedor: 'Caseta MTY-SLP',
      hora: '11:30',
      sincronizado: true,
      estadoAuditoria: 'pendiente',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await _expenseRepository.fetchExpenses();
      if (!mounted) return;
      setState(() {
        _allExpenses = fetched;
      });
    } catch (_) {
      // Mantiene datos semilla si el servidor no responde
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showAuditFeedback(String message, {bool isApproved = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            isApproved ? const Color(0xFF082218) : const Color(0xFF2B1216),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isApproved
                ? const Color(0xFF23D18B).withValues(alpha: 0.4)
                : const Color(0xFFF25F5C).withValues(alpha: 0.4),
          ),
        ),
        content: Row(
          children: [
            Icon(
              isApproved
                  ? Icons.check_circle_outline_rounded
                  : Icons.cancel_outlined,
              color:
                  isApproved ? const Color(0xFF23D18B) : const Color(0xFFF25F5C),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAuditModal(ExpenseItem exp) async {
    final updated = await showExpenseDetailModal(
      context,
      expense: exp,
      isAdmin: true,
      onUpdateStatus: (newStatus) async {
        return await _expenseRepository.updateAuditStatus(
          expenseId: exp.id,
          estadoAuditoria: newStatus,
        );
      },
    );

    if (updated != null && mounted) {
      setState(() {
        _allExpenses = _allExpenses
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
      });
      _showAuditFeedback(
        updated.estadoAuditoria == 'aprobado'
            ? 'Gasto ${updated.codigoTicket} (${updated.tipo}) APROBADO'
            : 'Gasto ${updated.codigoTicket} (${updated.tipo}) RECHAZADO',
        isApproved: updated.estadoAuditoria == 'aprobado',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingExpenses = _allExpenses
        .where((e) => e.estadoAuditoria.toLowerCase() == 'pendiente')
        .toList();

    final visibleList = _filterTab == 0 ? pendingExpenses : _allExpenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado: Flecha atrás + Título/Subtítulo + Badge "• PENDIENTE"
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconButton(
              onPressed: widget.onBackToTablero,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white.withValues(alpha: 0.7),
                size: 22,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Auditoría en Ruta (RF-06)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${pendingExpenses.length} ${pendingExpenses.length == 1 ? 'ticket por revisar' : 'tickets por revisar'}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Actualizar tickets',
              onPressed: _loadExpenses,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.refresh_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 19,
              ),
            ),
            // Badge ámbar "• PENDIENTE"
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF281A05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFD99B26).withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 6.5,
                    color: Color(0xFFF3B33D),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'PENDIENTE',
                    style: TextStyle(
                      color: Color(0xFFF3B33D),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Divider(
          color: Colors.white.withValues(alpha: 0.07),
          height: 1,
        ),
        const SizedBox(height: 14),

        // Texto descriptivo superior + Filtro rápido (Por Revisar | Todos)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Cotejo de tickets fotográficos en tiempo real',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _filterTab = _filterTab == 0 ? 1 : 0;
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF17191E),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Text(
                  _filterTab == 0
                      ? 'Ver todos (${_allExpenses.length})'
                      : 'Solo pendientes (${pendingExpenses.length})',
                  style: const TextStyle(
                    color: Color(0xFF64B5F6),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              ),
            ),
          )
        else if (visibleList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF131417),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF23D18B),
                  size: 30,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No hay tickets pendientes por auditar',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Todos los comprobantes enviados por los choferes han sido revisados.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          ...visibleList.map(
            (exp) => Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _AuditTicketCard(
                driverName: exp.choferNombre,
                unitPlate: exp.unidadPlaca,
                conceptAndTime: '${exp.tipo} · ${exp.hora}',
                amountText: exp.formattedAmount,
                auditStatus: exp.estadoAuditoria,
                onAuditTap: () => _openAuditModal(exp),
              ),
            ),
          ),
      ],
    );
  }
}

class _AuditTicketCard extends StatelessWidget {
  final String driverName;
  final String unitPlate;
  final String conceptAndTime;
  final String amountText;
  final String auditStatus;
  final VoidCallback onAuditTap;

  const _AuditTicketCard({
    required this.driverName,
    required this.unitPlate,
    required this.conceptAndTime,
    required this.amountText,
    required this.auditStatus,
    required this.onAuditTap,
  });

  (String label, Color color) _actionStyle() {
    switch (auditStatus.toLowerCase()) {
      case 'aprobado':
        return ('Aprobado · Ver Detalle', const Color(0xFF23D18B));
      case 'rechazado':
        return ('Rechazado · Ver Detalle', const Color(0xFFF25F5C));
      default:
        return ('Auditar Ticket', const Color(0xFFE5A93B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (actionText, actionColor) = _actionStyle();

    return Material(
      color: const Color(0xFF131417),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onAuditTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Columna izquierda: Nombre + Placa y Concepto + Hora
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            driverName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF25272C),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            unitPlate,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      conceptAndTime,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Columna derecha: Monto y enlace "Auditar Ticket"
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amountText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    actionText,
                    style: TextStyle(
                      color: actionColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
