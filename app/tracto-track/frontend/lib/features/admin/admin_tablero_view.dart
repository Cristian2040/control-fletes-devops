import 'package:flutter/material.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../shared/trip_detail_modal.dart';

class AdminTableroView extends StatefulWidget {
  final String companyName;
  final ValueChanged<int> onNavigateToTab;

  const AdminTableroView({
    super.key,
    required this.companyName,
    required this.onNavigateToTab,
  });

  @override
  State<AdminTableroView> createState() => _AdminTableroViewState();
}

class _AdminTableroViewState extends State<AdminTableroView> {
  final TripRepository _tripRepository = TripRepository();
  final ExpenseRepository _expenseRepository = ExpenseRepository();
  final CatalogRepository _catalogRepository = CatalogRepository();

  bool _isLoading = true;
  List<TripItem> _trips = const [];
  List<ExpenseItem> _expenses = const [];
  int _totalUnits = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final results = await Future.wait([
        _tripRepository.fetchTrips(),
        _expenseRepository.fetchExpenses(),
        _catalogRepository.fetchAllCatalogs(),
      ]);

      if (!mounted) return;

      final fetchedTrips = results[0] as List<TripItem>;
      final fetchedExpenses = results[1] as List<ExpenseItem>;
      final fetchedCatalogs = results[2] as AllCatalogsResponse;

      setState(() {
        _trips = fetchedTrips;
        _expenses = fetchedExpenses;
        _totalUnits = fetchedCatalogs.trucks.length;
      });
    } catch (_) {
      // Si el backend no responde o estamos en pruebas sin red, conserva el último estado
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Viajes activos: aquellos en curso o pendientes (no completados), ordenando EN CURSO primero.
  List<TripItem> get _activeTrips {
    final active = _trips.where((t) => !t.isCompletado).toList();
    active.sort((a, b) {
      if (a.isEnCurso && !b.isEnCurso) return -1;
      if (!a.isEnCurso && b.isEnCurso) return 1;
      return 0;
    });
    return active;
  }

  /// Total de tickets de auditoría en estado pendiente en toda la flotilla.
  int get _pendingAuditTotal => _expenses
      .where((e) => e.estadoAuditoria.toLowerCase() == 'pendiente')
      .length;

  /// Cuenta cuántos tickets pendientes de auditoría pertenecen a un viaje activo específico.
  int _pendingAuditCountForTrip(TripItem trip) {
    final tripFolioUpper = trip.folio.trim().toUpperCase();
    final tripPlateUpper = trip.unidadPlaca.trim().toUpperCase();

    return _expenses.where((e) {
      if (e.estadoAuditoria.toLowerCase() != 'pendiente') return false;
      final eFolio = e.tripFolio.trim().toUpperCase();
      final ePlate = e.unidadPlaca.trim().toUpperCase();
      if (eFolio.isNotEmpty) {
        return eFolio == tripFolioUpper;
      }
      return ePlate.isNotEmpty && ePlate == tripPlateUpper;
    }).length;
  }

  Future<void> _openTripMonitor(TripItem trip) async {
    final updated = await showTripDetailModal(
      context,
      trip: trip,
      isAdminMonitor: true,
      onUpdateStatus: (newStatus) => _tripRepository.updateTripStatus(
        tripId: trip.id,
        estado: newStatus,
      ),
    );
    if (updated != null && mounted) {
      await _loadDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTrips = _activeTrips;
    final pendingAuditCount = _pendingAuditTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado: PANEL DE CONTROL + Nombre de empresa + Botón refrescar (sin "Base Monterrey")
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PANEL DE CONTROL (RNF-01)',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.companyName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              tooltip: 'Actualizar tablero',
              onPressed: _isLoading ? null : _loadDashboardData,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF141518),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white54,
                      ),
                    )
                  : Icon(
                      Icons.refresh_rounded,
                      color: Colors.white.withValues(alpha: 0.75),
                      size: 20,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 3 Tarjetas de KPIs con datos reales en tiempo real
        Row(
          children: [
            Expanded(
              child: _KpiStatCard(
                label: 'Viajes Activos',
                value: _isLoading ? '—' : '${activeTrips.length}',
                isHighlightedAmber: false,
                onTap: () => widget.onNavigateToTab(1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiStatCard(
                label: 'Tickets Auditoría',
                value: _isLoading ? '—' : '$pendingAuditCount',
                isHighlightedAmber: pendingAuditCount > 0,
                onTap: () => widget.onNavigateToTab(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiStatCard(
                label: 'Unidades Flota',
                value: _isLoading ? '—' : '$_totalUnits',
                isHighlightedAmber: false,
                onTap: () => widget.onNavigateToTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Divider(
          color: Colors.white.withValues(alpha: 0.07),
          height: 1,
        ),
        const SizedBox(height: 20),

        // Sección: VIAJES ACTIVOS (en lugar de Módulos del Sistema)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'VIAJES ACTIVOS',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1D3A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF5997FF).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '${activeTrips.length}',
                    style: const TextStyle(
                      color: Color(0xFF5997FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => widget.onNavigateToTab(1),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Ver todos >',
                style: TextStyle(
                  color: Color(0xFF5997FF),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_isLoading && activeTrips.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white54,
              ),
            ),
          )
        else if (activeTrips.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF121316),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: Colors.white.withValues(alpha: 0.35),
                  size: 32,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No hay viajes activos en este momento',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Asigna un nuevo flete desde el módulo de Viajes para monitorearlo aquí.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.48),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => widget.onNavigateToTab(1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Ir a Viajes',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            ),
          )
        else
          ...activeTrips.map((trip) {
            final pendingForTrip = _pendingAuditCountForTrip(trip);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ActiveTripDashboardCard(
                trip: trip,
                pendingAuditCount: pendingForTrip,
                onTapTrip: () => _openTripMonitor(trip),
                onTapAuditNotification: () => widget.onNavigateToTab(3),
              ),
            );
          }),
      ],
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlightedAmber;
  final VoidCallback? onTap;

  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.isHighlightedAmber,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isHighlightedAmber
        ? const Color(0xFF19130A)
        : const Color(0xFF141518);
    final borderColor = isHighlightedAmber
        ? const Color(0xFF5A3B12)
        : Colors.white.withValues(alpha: 0.06);
    final labelColor = isHighlightedAmber
        ? const Color(0xFFE5A93B)
        : Colors.white.withValues(alpha: 0.55);
    final valueColor = isHighlightedAmber
        ? const Color(0xFFF3B33D)
        : Colors.white;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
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

class _ActiveTripDashboardCard extends StatelessWidget {
  final TripItem trip;
  final int pendingAuditCount;
  final VoidCallback onTapTrip;
  final VoidCallback onTapAuditNotification;

  const _ActiveTripDashboardCard({
    required this.trip,
    required this.pendingAuditCount,
    required this.onTapTrip,
    required this.onTapAuditNotification,
  });

  @override
  Widget build(BuildContext context) {
    final hasAuditPending = pendingAuditCount > 0;
    final isPendiente = trip.isPendiente;

    final statusBg =
        isPendiente ? const Color(0xFF281A05) : const Color(0xFF0E1D3A);
    final statusCol =
        isPendiente ? const Color(0xFFF3B33D) : const Color(0xFF5997FF);
    final statusLabel = isPendiente ? 'PENDIENTE' : 'EN CURSO';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: const Color(0xFF121316),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTapTrip,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: hasAuditPending
                      ? const Color(0xFFF3B33D).withValues(alpha: 0.45)
                      : Colors.white.withValues(alpha: 0.08),
                  width: hasAuditPending ? 1.3 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: RichText(
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '${trip.folio}  ',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              TextSpan(
                                text: trip.cliente,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusCol.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 6, color: statusCol),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                color: statusCol,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trip.routeText,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.06),
                    height: 1,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          trip.driverAndUnit,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        trip.formattedTarifa,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),

                  // Banner de notificación cuando este viaje tiene auditorías pendientes
                  if (hasAuditPending) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: onTapAuditNotification,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF281A05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF3B33D)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              color: Color(0xFFF3B33D),
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                pendingAuditCount == 1
                                    ? '1 comprobante pendiente de auditoría'
                                    : '$pendingAuditCount comprobantes pendientes de auditoría',
                                style: const TextStyle(
                                  color: Color(0xFFF3B33D),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Text(
                              'Auditar >',
                              style: TextStyle(
                                color: Color(0xFFF3B33D),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Insignia flotante estilo notificación en la esquina superior derecha si tiene auditoría pendiente
        if (hasAuditPending)
          Positioned(
            top: -8,
            right: -6,
            child: GestureDetector(
              onTap: onTapAuditNotification,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4D4F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF07080A),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF4D4F).withValues(alpha: 0.5),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$pendingAuditCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
