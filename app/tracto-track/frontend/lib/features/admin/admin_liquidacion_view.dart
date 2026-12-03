import 'package:flutter/material.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../shared/expense_detail_modal.dart';

class AdminLiquidacionView extends StatefulWidget {
  const AdminLiquidacionView({super.key});

  @override
  State<AdminLiquidacionView> createState() => _AdminLiquidacionViewState();
}

class _AdminLiquidacionViewState extends State<AdminLiquidacionView> {
  final TripRepository _tripRepository = TripRepository();
  final ExpenseRepository _expenseRepository = ExpenseRepository();

  int _selectedFilterTab = 0; // 0: Todas, 1: Pendiente, 2: En Curso, 3: Completada
  int _selectedFreightIndex = 0;
  bool _isLoading = true;
  bool _isUpdatingSettlement = false;

  List<TripItem> _trips = const [
    TripItem(
      id: '1',
      folio: 'FL-901',
      cliente: 'CEMEX S.A.',
      origen: 'Nuevo Laredo',
      destino: 'CDMX Centro',
      choferUsername: 'chofer1',
      choferNombre: 'Jorge González',
      unidadPlaca: 'NLZ-8823-A',
      unidadModelo: 'Kenworth T680 · 2021',
      odometroInicial: 148320,
      tarifa: 18500,
      anticipo: 9250,
      estado: 'EN RUTA',
      estadoLiquidacion: 'PENDIENTE',
    ),
    TripItem(
      id: '2',
      folio: 'FL-900',
      cliente: 'Gruma Corp.',
      origen: 'San Luis Potosí',
      destino: 'Guadalajara',
      choferUsername: 'ricardo',
      choferNombre: 'Ricardo Morales',
      unidadPlaca: 'SLP-4421-B',
      unidadModelo: 'Freightliner Cascadia · 2019',
      odometroInicial: 210450,
      tarifa: 12400,
      anticipo: 6200,
      estado: 'EN RUTA',
      estadoLiquidacion: 'EN CURSO',
    ),
  ];

  List<ExpenseItem> _allExpenses = const [
    ExpenseItem(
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
  ];

  @override
  void initState() {
    super.initState();
    _loadTripsAndExpenses();
  }

  Future<void> _loadTripsAndExpenses() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _tripRepository.fetchTrips(),
        _expenseRepository.fetchExpenses(),
      ]);
      if (!mounted) return;
      final fetchedTrips = results[0] as List<TripItem>;
      final fetchedExpenses = results[1] as List<ExpenseItem>;

      setState(() {
        if (fetchedTrips.isNotEmpty) _trips = fetchedTrips;
        if (_selectedFreightIndex >= _filteredTrips.length) {
          _selectedFreightIndex = 0;
        }
        _allExpenses = fetchedExpenses;
      });
    } catch (_) {
      // Mantiene datos semilla si el servidor no responde
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<TripItem> get _filteredTrips {
    return _trips.where((t) {
      if (_selectedFilterTab == 1) return t.isSettlementPendiente;
      if (_selectedFilterTab == 2) return t.isSettlementEnCurso;
      if (_selectedFilterTab == 3) return t.isSettlementCompletada;
      return true;
    }).toList();
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            isError ? const Color(0xFF2B1216) : const Color(0xFF082218),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isError
                ? Colors.redAccent.withValues(alpha: 0.5)
                : const Color(0xFF23D18B).withValues(alpha: 0.4),
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: isError ? Colors.redAccent : const Color(0xFF23D18B),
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

  Future<void> _handleChangeSettlementStatus(
    TripItem trip,
    String newStatus,
  ) async {
    setState(() => _isUpdatingSettlement = true);
    try {
      final updated = await _tripRepository.updateSettlementStatus(
        tripId: trip.id,
        estadoLiquidacion: newStatus,
      );
      if (!mounted) return;
      setState(() {
        _trips =
            _trips.map((item) => item.id == updated.id ? updated : item).toList();
        if (_selectedFreightIndex >= _filteredTrips.length) {
          _selectedFreightIndex = 0;
        }
      });
      _showFeedback(
        newStatus == 'COMPLETADA'
            ? 'Viaje ${updated.folio} marcado como LIQUIDADO (Completada)'
            : 'Liquidación de ${updated.folio} actualizada a $newStatus',
      );
    } catch (e) {
      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingSettlement = false);
      }
    }
  }

  String _formatThousands(double val) {
    final intVal = val.round();
    final str = intVal.toString();
    if (str.length > 3) {
      final thousands = str.substring(0, str.length - 3);
      final hundreds = str.substring(str.length - 3);
      return '\$$thousands,$hundreds MXN';
    }
    return '\$$str MXN';
  }

  (Color bg, Color text, String label) _settlementBadgeStyle(TripItem t) {
    if (t.isSettlementCompletada) {
      return (
        const Color(0xFF082218),
        const Color(0xFF23D18B),
        'LIQUIDADA · COMPLETADA',
      );
    }
    if (t.isSettlementEnCurso) {
      return (
        const Color(0xFF0E1D3A),
        const Color(0xFF5997FF),
        'EN CURSO',
      );
    }
    return (
      const Color(0xFF281A05),
      const Color(0xFFF3B33D),
      'PENDIENTE',
    );
  }

  (Color bg, Color text, String label) _tripStatusBadgeStyle(TripItem t) {
    if (t.isCompletado) {
      return (
        const Color(0xFF082218),
        const Color(0xFF23D18B),
        'VIAJE COMPLETADO',
      );
    }
    if (t.isPendiente) {
      return (
        const Color(0xFF281A05),
        const Color(0xFFF3B33D),
        'VIAJE PENDIENTE',
      );
    }
    return (
      const Color(0xFF0E1D3A),
      const Color(0xFF5997FF),
      'VIAJE EN CURSO',
    );
  }

  /// Sprint 10 (S10-02): Reporte consolidado de fletes y gastos agrupado por Chofer, Camión y Flete
  void _showConsolidatedReportModal(BuildContext context) {
    int reportGroupTab = 0; // 0: Por Chofer, 1: Por Camión, 2: Por Flete

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101216),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final totalFletes =
            _trips.fold<double>(0, (sum, t) => sum + t.tarifa);
        final totalAnticipos =
            _trips.fold<double>(0, (sum, t) => sum + t.anticipo);
        final approvedAll = _allExpenses
            .where((e) => e.estadoAuditoria.toLowerCase() == 'aprobado')
            .toList();
        final totalGastosAprobados =
            approvedAll.fold<double>(0, (sum, e) => sum + e.monto);

        // Agrupar por Chofer
        final Map<String, Map<String, dynamic>> byDriver = {};
        // Agrupar por Camión
        final Map<String, Map<String, dynamic>> byTruck = {};

        for (final t in _trips) {
          final tripExpenses = approvedAll
              .where(
                (e) =>
                    e.tripFolio.toUpperCase() == t.folio.toUpperCase() ||
                    (e.tripFolio.isEmpty &&
                        e.unidadPlaca.toUpperCase() ==
                            t.unidadPlaca.toUpperCase()),
              )
              .fold<double>(0, (s, e) => s + e.monto);

          final driverKey = t.choferNombre;
          final dEntry = byDriver.putIfAbsent(
            driverKey,
            () => {
              'nombre': t.choferNombre,
              'username': t.choferUsername,
              'viajes': 0,
              'tarifa': 0.0,
              'anticipo': 0.0,
              'gastos': 0.0,
            },
          );
          dEntry['viajes'] = (dEntry['viajes'] as int) + 1;
          dEntry['tarifa'] = (dEntry['tarifa'] as double) + t.tarifa;
          dEntry['anticipo'] = (dEntry['anticipo'] as double) + t.anticipo;
          dEntry['gastos'] = (dEntry['gastos'] as double) + tripExpenses;

          final truckKey = t.unidadPlaca;
          final trEntry = byTruck.putIfAbsent(
            truckKey,
            () => {
              'placa': t.unidadPlaca,
              'modelo': t.unidadModelo,
              'viajes': 0,
              'tarifa': 0.0,
              'anticipo': 0.0,
              'gastos': 0.0,
            },
          );
          trEntry['viajes'] = (trEntry['viajes'] as int) + 1;
          trEntry['tarifa'] = (trEntry['tarifa'] as double) + t.tarifa;
          trEntry['anticipo'] = (trEntry['anticipo'] as double) + t.anticipo;
          trEntry['gastos'] = (trEntry['gastos'] as double) + tripExpenses;
        }

        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                  'Reporte Consolidado de Flotilla',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Fletes y gastos por chofer y camión (S10-02)',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF14161B),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          children: [
                            _SummaryRow(
                              label: 'Total Fletes Activos (${_trips.length}):',
                              value: _formatThousands(totalFletes),
                              valueColor: Colors.white,
                            ),
                            const SizedBox(height: 10),
                            _SummaryRow(
                              label: 'Total Anticipos Entregados:',
                              value: _formatThousands(totalAnticipos),
                              valueColor: const Color(0xFFF3B33D),
                            ),
                            const SizedBox(height: 10),
                            _SummaryRow(
                              label:
                                  'Total Gastos Aprobados (${approvedAll.length}):',
                              value:
                                  '-\$${totalGastosAprobados.toStringAsFixed(2)} MXN',
                              valueColor: const Color(0xFFF25F5C),
                            ),
                            const SizedBox(height: 12),
                            Divider(
                              color: Colors.white.withValues(alpha: 0.08),
                              height: 1,
                            ),
                            const SizedBox(height: 12),
                            _SummaryRow(
                              label: 'Balance Neto Liquidaciones:',
                              value:
                                  '\$${(totalAnticipos - totalGastosAprobados).toStringAsFixed(2)} MXN',
                              valueColor: const Color(0xFF23D18B),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pestañas de agrupación S10-02: Por Chofer | Por Camión | Por Flete
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF14161B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          children: List.generate(3, (idx) {
                            final labels = [
                              'Por Chofer',
                              'Por Camión',
                              'Por Flete',
                            ];
                            final active = reportGroupTab == idx;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setModalState(() => reportGroupTab = idx),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? const Color(0xFF282A2F)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    labels[idx],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: active
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.5),
                                      fontSize: 12,
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (reportGroupTab == 0) ...[
                        Text(
                          'CONSOLIDADO POR CHOFER (${byDriver.length})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...byDriver.values.map((d) {
                          final anticipo = d['anticipo'] as double;
                          final gastos = d['gastos'] as double;
                          final saldo = anticipo - gastos;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF131417),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${d['nombre']} (@${d['username']})',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${d['viajes']} flete(s) · Gastos validados: \$${gastos.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.55),
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '\$${saldo.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Color(0xFF23D18B),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ] else if (reportGroupTab == 1) ...[
                        Text(
                          'CONSOLIDADO POR CAMIÓN / UNIDAD (${byTruck.length})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...byTruck.values.map((tr) {
                          final tarifa = tr['tarifa'] as double;
                          final gastos = tr['gastos'] as double;
                          final neto = tarifa - gastos;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF131417),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${tr['placa']} · ${tr['modelo']}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${tr['viajes']} flete(s) · Ingreso: ${_formatThousands(tarifa)} · Gastos: \$${gastos.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.55),
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '\$${neto.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Color(0xFF5997FF),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ] else ...[
                        Text(
                          'DESGLOSE POR FLETE (${_trips.length})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ..._trips.map((t) {
                          final driverExpenses = approvedAll
                              .where(
                                (e) =>
                                    e.tripFolio.toUpperCase() ==
                                        t.folio.toUpperCase() ||
                                    e.unidadPlaca.toUpperCase() ==
                                        t.unidadPlaca.toUpperCase(),
                              )
                              .fold<double>(0, (s, e) => s + e.monto);
                          final saldo = t.anticipo - driverExpenses;
                          final (_, statusCol, statusLabel) =
                              _settlementBadgeStyle(t);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10.0),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF131417),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${t.choferNombre} · ${t.unidadPlaca}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${t.folio} (${t.cliente}) · $statusLabel',
                                          style: TextStyle(
                                            color: statusCol,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '\$${saldo.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Color(0xFF23D18B),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleTrips = _filteredTrips;
    final safeIdx = visibleTrips.isEmpty
        ? 0
        : _selectedFreightIndex.clamp(0, visibleTrips.length - 1);
    final TripItem? currentTrip =
        visibleTrips.isNotEmpty ? visibleTrips[safeIdx] : null;

    final approvedTickets = currentTrip == null
        ? <ExpenseItem>[]
        : _allExpenses.where((e) {
            final isApproved = e.estadoAuditoria.toLowerCase() == 'aprobado';
            final matchesFolio =
                e.tripFolio.toUpperCase() == currentTrip.folio.toUpperCase();
            final matchesPlate = e.unidadPlaca.toUpperCase() ==
                currentTrip.unidadPlaca.toUpperCase();
            return isApproved && (matchesFolio || matchesPlate);
          }).toList();

    final double gastosValidadosTotal =
        approvedTickets.fold(0.0, (sum, item) => sum + item.monto);
    final double saldoFinalChofer =
        (currentTrip?.anticipo ?? 0) - gastosValidadosTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado + Botón de Reporte Consolidado (Sprint 10)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Liquidación Automatizada (US-13)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Cálculo de balances y gastos de viaje',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: const Color(0xFF161920),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _showConsolidatedReportModal(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.summarize_outlined,
                        color: Color(0xFF23D18B),
                        size: 16,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Reporte',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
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

        // Selector de Estado de Liquidación: Todas | Pendiente | En Curso | Completada
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF121316),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: Row(
            children: List.generate(4, (index) {
              final labels = ['Todas', 'Pendiente', 'En Curso', 'Completada'];
              final isSelected = _selectedFilterTab == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedFilterTab = index;
                      _selectedFreightIndex = 0;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF282A2F)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels[index],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.55),
                          fontSize: 11.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 18),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              ),
            ),
          ),

        if (currentTrip == null)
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
                Icon(
                  Icons.calculate_outlined,
                  color: Colors.white.withValues(alpha: 0.35),
                  size: 30,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No hay liquidaciones en este estado',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Selecciona otra pestaña de filtro para ver más viajes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          )
        else ...[
          // Etiqueta SELECCIONAR FLETE ASIGNADO
          Text(
            'SELECCIONAR FLETE ASIGNADO (${visibleTrips.length})',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),

          // Dropdown selector de flete
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF131417),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: safeIdx,
                isExpanded: true,
                dropdownColor: const Color(0xFF181A1F),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 20,
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                items: List.generate(visibleTrips.length, (index) {
                  final t = visibleTrips[index];
                  return DropdownMenuItem<int>(
                    value: index,
                    child: Text(
                      '${t.folio} - ${t.cliente} (${t.origen} a ${t.destino}) · [${t.normalizedSettlementLabel}]',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedFreightIndex = val;
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Tarjeta RESUMEN DE LIQUIDACIÓN con Badges de Estado de Viaje y Estado de Liquidación
          Builder(
            builder: (context) {
              final (settleBg, settleCol, settleLabel) =
                  _settlementBadgeStyle(currentTrip);
              final (tripBg, tripCol, tripLabel) =
                  _tripStatusBadgeStyle(currentTrip);

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF121316),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cabecera del Resumen con Estado del Viaje y Estado de la Liquidación
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          'RESUMEN DE LIQUIDACIÓN',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _StatusChip(
                              bgColor: tripBg,
                              textColor: tripCol,
                              label: tripLabel,
                            ),
                            _StatusChip(
                              bgColor: settleBg,
                              textColor: settleCol,
                              label: 'LIQ: $settleLabel',
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Fila 0: Chofer y Unidad
                    _SummaryRow(
                      label: 'Chofer y Unidad:',
                      value:
                          '${currentTrip.choferNombre} · ${currentTrip.unidadPlaca}',
                      valueColor: Colors.white70,
                    ),
                    const SizedBox(height: 12),

                    // Fila 1: Tarifa Cobrada al Cliente
                    _SummaryRow(
                      label: 'Tarifa Cobrada al Cliente:',
                      value: _formatThousands(currentTrip.tarifa),
                      valueColor: Colors.white,
                    ),
                    const SizedBox(height: 12),

                    // Fila 2: Anticipo Entregado al Chofer
                    _SummaryRow(
                      label: 'Anticipo Entregado al Chofer:',
                      value: _formatThousands(currentTrip.anticipo),
                      valueColor: const Color(0xFFF3B33D),
                    ),
                    const SizedBox(height: 12),

                    // Fila 3: Gastos Validados por Auditoría
                    _SummaryRow(
                      label: 'Gastos Validados por Auditoría:',
                      value: '-\$${gastosValidadosTotal.toStringAsFixed(2)} MXN',
                      valueColor: const Color(0xFFF25F5C),
                    ),
                    const SizedBox(height: 16),

                    Divider(
                      color: Colors.white.withValues(alpha: 0.07),
                      height: 1,
                    ),
                    const SizedBox(height: 16),

                    // Fila Final: Saldo Final del Chofer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: Text(
                            'Saldo Final del Chofer:',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '\$${saldoFinalChofer.toStringAsFixed(2)} MXN',
                          style: const TextStyle(
                            color: Color(0xFF23D18B),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Botones de Acción para marcar la liquidación como En Curso o Liquidada (Completada)
                    Row(
                      children: [
                        if (!currentTrip.isSettlementEnCurso)
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed: _isUpdatingSettlement
                                    ? null
                                    : () => _handleChangeSettlementStatus(
                                          currentTrip,
                                          'EN CURSO',
                                        ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF5997FF),
                                  backgroundColor: const Color(0xFF0E1D3A)
                                      .withValues(alpha: 0.55),
                                  side: BorderSide(
                                    color: const Color(0xFF5997FF)
                                        .withValues(alpha: 0.45),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.sync_rounded,
                                  size: 17,
                                ),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Marcar En Curso',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (!currentTrip.isSettlementEnCurso &&
                            !currentTrip.isSettlementCompletada)
                          const SizedBox(width: 10),
                        if (!currentTrip.isSettlementCompletada)
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: _isUpdatingSettlement
                                    ? null
                                    : () => _handleChangeSettlementStatus(
                                          currentTrip,
                                          'COMPLETADA',
                                        ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF23D18B),
                                  foregroundColor: Colors.black,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: _isUpdatingSettlement
                                    ? const SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.black,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 18,
                                      ),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Marcar Liquidada',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 22),

          // Sección: TICKETS VALIDADOS EN ESTE FLETE
          Text(
            'TICKETS VALIDADOS EN ESTE FLETE',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),

          if (approvedTickets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF131417),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              child: Text(
                'Aún no hay tickets aprobados por auditoría en este flete.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12.5,
                ),
              ),
            )
          else
            ...approvedTickets.map(
              (ticket) => Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Material(
                  color: const Color(0xFF131417),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => showExpenseDetailModal(
                      context,
                      expense: ticket,
                      isAdmin: false,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.07),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${ticket.tipo} (${ticket.hora})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            ticket.formattedAmount,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final Color bgColor;
  final Color textColor;
  final String label;

  const _StatusChip({
    required this.bgColor,
    required this.textColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: textColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
