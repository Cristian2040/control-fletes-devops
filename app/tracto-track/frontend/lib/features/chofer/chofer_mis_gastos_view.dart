import 'package:flutter/material.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../shared/expense_detail_modal.dart';

class ChoferMisGastosView extends StatefulWidget {
  final String driverName;
  final String driverUsername;

  const ChoferMisGastosView({
    super.key,
    this.driverName = 'Jorge González',
    this.driverUsername = 'chofer1',
  });

  @override
  State<ChoferMisGastosView> createState() => _ChoferMisGastosViewState();
}

class _ChoferMisGastosViewState extends State<ChoferMisGastosView> {
  final ExpenseRepository _expenseRepository = ExpenseRepository();
  bool _isLoading = true;

  List<ExpenseItem> _expenses = [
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
      id: '2',
      codigoTicket: '#TT-240918-02',
      tripFolio: 'FL-901',
      choferUsername: 'chofer1',
      choferNombre: 'Jorge González',
      unidadPlaca: 'NLZ-8823-A',
      tipo: 'Fluidos',
      monto: 380.00,
      odometro: 148450,
      proveedor: 'Taller Caminos',
      hora: '09:15',
      sincronizado: true,
      estadoAuditoria: 'aprobado',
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
      final list = await _expenseRepository.fetchExpenses(
        choferUsername: widget.driverUsername,
        choferNombre: widget.driverName,
      );
      if (!mounted) return;
      setState(() {
        _expenses = list;
      });
    } catch (_) {
      // Mantiene datos semilla si el servidor no responde
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount =
        _expenses.fold<double>(0, (sum, item) => sum + item.monto);

    return RefreshIndicator(
      color: const Color(0xFF23D18B),
      backgroundColor: const Color(0xFF131417),
      onRefresh: _loadExpenses,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Align(
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado Bitácora de Gastos
            const Text(
              'Bitácora de Gastos',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Evidencias documentadas en ruta',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            Divider(
              color: Colors.white.withValues(alpha: 0.07),
              height: 1,
            ),
            const SizedBox(height: 14),

            // Fila Total N comprobantes | $Total MXN
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total ${_expenses.length} ${_expenses.length == 1 ? 'comprobante' : 'comprobantes'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '\$${totalAmount.toStringAsFixed(2)} MXN',
                  style: const TextStyle(
                    color: Color(0xFF23D18B),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(
              color: Colors.white.withValues(alpha: 0.07),
              height: 1,
            ),
            const SizedBox(height: 18),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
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
              ),

            // Lista dinámica de todos los gastos registrados por el chofer
            ..._expenses.map(
              (exp) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: _ExpenseLogCard(
                  title: exp.tipo,
                  isSynced: exp.sincronizado,
                  auditStatus: exp.estadoAuditoria,
                  providerAndTime: exp.providerAndTime,
                  ticketCodeAndOdometer: exp.ticketCodeAndOdometer,
                  amountText: exp.formattedAmount,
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
    );
  }
}

class _ExpenseLogCard extends StatelessWidget {
  final String title;
  final bool isSynced;
  final String auditStatus;
  final String providerAndTime;
  final String ticketCodeAndOdometer;
  final String amountText;
  final VoidCallback? onTap;

  const _ExpenseLogCard({
    required this.title,
    this.isSynced = true,
    required this.auditStatus,
    required this.providerAndTime,
    required this.ticketCodeAndOdometer,
    required this.amountText,
    this.onTap,
  });

  Color _statusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'aprobado':
        return const Color(0xFF23D18B);
      case 'rechazado':
        return const Color(0xFFF25F5C);
      default:
        return Colors.white.withValues(alpha: 0.45);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF131417),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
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
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: isSynced
                                ? const Color(0xFF082218)
                                : const Color(0xFF281A05),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSynced
                                  ? const Color(0xFF199A68)
                                      .withValues(alpha: 0.35)
                                  : const Color(0xFFD99B26)
                                      .withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 6,
                                color: isSynced
                                    ? const Color(0xFF23D18B)
                                    : const Color(0xFFF3B33D),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isSynced ? 'SINCRONIZADO' : 'PENDIENTE SYNC',
                                style: TextStyle(
                                  color: isSynced
                                      ? const Color(0xFF23D18B)
                                      : const Color(0xFFF3B33D),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          auditStatus,
                          style: TextStyle(
                            color: _statusTextColor(auditStatus),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      providerAndTime,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ticketCodeAndOdometer,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                amountText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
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
