import 'package:flutter/material.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/trip_repository.dart';
import '../../shared/trip_detail_modal.dart';

class ChoferViajesView extends StatefulWidget {
  final String driverName;
  final String driverUsername;

  const ChoferViajesView({
    super.key,
    required this.driverName,
    required this.driverUsername,
  });

  @override
  State<ChoferViajesView> createState() => _ChoferViajesViewState();
}

class _ChoferViajesViewState extends State<ChoferViajesView> {
  final TripRepository _tripRepository = TripRepository();

  int _selectedStatusTab = 0; // 0: Pendientes, 1: En Curso, 2: Completados
  bool _isLoading = true;
  List<TripItem> _myTrips = [];

  @override
  void initState() {
    super.initState();
    _loadMyTrips();
  }

  Future<void> _loadMyTrips() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await _tripRepository.fetchTrips(
        choferUsername: widget.driverUsername,
      );
      if (!mounted) return;
      setState(() {
        _myTrips = fetched;
        // Si no tiene pendientes pero sí tiene en curso, posiciona en En Curso la primera vez
        final hasPending = _myTrips.any((t) => t.isPendiente);
        final hasInProgress = _myTrips.any((t) => t.isEnCurso);
        if (!hasPending && hasInProgress && _selectedStatusTab == 0) {
          _selectedStatusTab = 1;
        }
      });
    } catch (_) {
      // Sin conexión
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openTripDetails(TripItem trip) async {
    final updated = await showTripDetailModal(
      context,
      trip: trip,
      onUpdateStatus: (newStatus) async {
        return await _tripRepository.updateTripStatus(
          tripId: trip.id,
          estado: newStatus,
        );
      },
    );

    if (updated != null && mounted) {
      setState(() {
        _myTrips = _myTrips
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
        if (updated.isEnCurso) {
          _selectedStatusTab = 1;
        } else if (updated.isCompletado) {
          _selectedStatusTab = 2;
        }
      });
    }
  }

  String _formatNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    if (str.length > 3) {
      final thousands = str.substring(0, str.length - 3);
      final hundreds = str.substring(str.length - 3);
      return '$thousands,$hundreds';
    }
    return str;
  }

  @override
  Widget build(BuildContext context) {
    final pendientes = _myTrips.where((t) => t.isPendiente).toList();
    final enCurso = _myTrips.where((t) => t.isEnCurso).toList();
    final completados = _myTrips.where((t) => t.isCompletado).toList();

    final currentList = switch (_selectedStatusTab) {
      0 => pendientes,
      1 => enCurso,
      _ => completados,
    };

    final tabLabels = [
      'Pendientes (${pendientes.length})',
      'En Curso (${enCurso.length})',
      'Completados (${completados.length})',
    ];

    return RefreshIndicator(
      color: const Color(0xFF23D18B),
      backgroundColor: const Color(0xFF131417),
      onRefresh: _loadMyTrips,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Align(
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mis Viajes Asignados',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Operador: ${widget.driverName} (@${widget.driverUsername})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar viajes',
                    onPressed: _loadMyTrips,
                    icon: Icon(
                      Icons.refresh_rounded,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(
                color: Colors.white.withValues(alpha: 0.07),
                height: 1,
              ),
              const SizedBox(height: 16),

              // Selector de 3 pestañas: Pendientes | En Curso | Completados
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
                  children: List.generate(tabLabels.length, (index) {
                    final isSelected = _selectedStatusTab == index;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedStatusTab = index;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF282A2F)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tabLabels[index],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.55),
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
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
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                )
              else if (currentList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131417),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.map_outlined,
                        color: Colors.white.withValues(alpha: 0.35),
                        size: 32,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _selectedStatusTab == 0
                            ? 'No tienes viajes pendientes por iniciar'
                            : _selectedStatusTab == 1
                                ? 'No tienes viajes en curso actualmente'
                                : 'Aún no tienes viajes completados',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Toca cualquiera de las otras pestañas o actualiza la lista.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...currentList.map(
                  (trip) => Padding(
                    padding: const EdgeInsets.only(bottom: 14.0),
                    child: _DriverTripStatusCard(
                      trip: trip,
                      anticipoText:
                          'Anticipo: \$${_formatNumber(trip.anticipo)} MXN',
                      odometroText: '${_formatNumber(trip.odometroInicial)} km',
                      onTap: () => _openTripDetails(trip),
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

class _DriverTripStatusCard extends StatelessWidget {
  final TripItem trip;
  final String anticipoText;
  final String odometroText;
  final VoidCallback onTap;

  const _DriverTripStatusCard({
    required this.trip,
    required this.anticipoText,
    required this.odometroText,
    required this.onTap,
  });

  (Color bg, Color text, String label) _statusStyle() {
    if (trip.isPendiente) {
      return (
        const Color(0xFF281A05),
        const Color(0xFFF3B33D),
        'PENDIENTE',
      );
    }
    if (trip.isCompletado) {
      return (
        const Color(0xFF082218),
        const Color(0xFF23D18B),
        'COMPLETADO',
      );
    }
    return (
      const Color(0xFF0E1D3A),
      const Color(0xFF5997FF),
      'EN CURSO',
    );
  }

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeCol, badgeText) = _statusStyle();

    return Material(
      color: const Color(0xFF131417),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              // Fila superior: Folio + Badge Estado + Anticipo (Adaptable a pantallas pequeñas)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E222B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'FLETE ${trip.folio}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: badgeCol.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 6, color: badgeCol),
                            const SizedBox(width: 5),
                            Text(
                              badgeText,
                              style: TextStyle(
                                color: badgeCol,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    anticipoText,
                    style: const TextStyle(
                      color: Color(0xFFF3B33D),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Fila central: Camión + Modelo + Odómetro
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1E22),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Icon(
                      Icons.local_shipping_outlined,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.unidadPlaca,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          trip.unidadModelo,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Km Actual',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        odometroText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(
                color: Colors.white.withValues(alpha: 0.07),
                height: 1,
              ),
              const SizedBox(height: 12),

              // Fila inferior: Tramo | Cliente | Ver detalle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: RichText(
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: const TextStyle(fontSize: 12.5),
                        children: [
                          TextSpan(
                            text: 'Tramo: ',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: '${trip.origen} a ${trip.destino}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        trip.cliente,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 18,
                      ),
                    ],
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
