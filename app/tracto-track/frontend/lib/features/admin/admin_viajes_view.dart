import 'package:flutter/material.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../shared/trip_detail_modal.dart';

class AdminViajesView extends StatefulWidget {
  final bool openAssignModalOnLoad;

  const AdminViajesView({
    super.key,
    this.openAssignModalOnLoad = false,
  });

  @override
  State<AdminViajesView> createState() => _AdminViajesViewState();
}

class _AdminViajesViewState extends State<AdminViajesView> {
  final TripRepository _tripRepository = TripRepository();
  final CatalogRepository _catalogRepository = CatalogRepository();

  bool _isLoading = true;

  List<TripItem> _trips = [
    const TripItem(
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
    ),
    const TripItem(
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
    ),
  ];

  List<DriverCatalogItem> _drivers = [
    const DriverCatalogItem(
      id: '1',
      nombre: 'Jorge González',
      username: 'chofer1',
      licencia: 'Licencia Federal B',
      unidadAsignada: 'NLZ-8823-A',
      estadoOperativo: 'En Ruta',
      telefono: '',
    ),
    const DriverCatalogItem(
      id: '2',
      nombre: 'Ricardo Morales',
      username: 'ricardo',
      licencia: 'Licencia Federal B',
      unidadAsignada: 'SLP-4421-B',
      estadoOperativo: 'En Ruta',
      telefono: '',
    ),
  ];

  List<TruckCatalogItem> _trucks = [
    const TruckCatalogItem(
      id: '1',
      placa: 'NLZ-8823-A',
      modelo: 'Kenworth T680',
      anio: 2021,
      odometro: 148320,
      estado: 'En Ruta',
    ),
    const TruckCatalogItem(
      id: '2',
      placa: 'SLP-4421-B',
      modelo: 'Freightliner Cascadia',
      anio: 2019,
      odometro: 210450,
      estado: 'Disponible',
    ),
  ];

  List<ClientCatalogItem> _clients = [
    const ClientCatalogItem(
      id: '1',
      nombreEmpresa: 'CEMEX S.A.',
      rfc: '',
      contacto: '',
      rutaFrecuente: 'Nuevo Laredo a CDMX Centro',
      estado: 'Activo',
    ),
    const ClientCatalogItem(
      id: '2',
      nombreEmpresa: 'Gruma Corp.',
      rfc: '',
      contacto: '',
      rutaFrecuente: 'San Luis Potosí a Guadalajara',
      estado: 'Activo',
    ),
  ];

  List<RateCatalogItem> _rates = [
    const RateCatalogItem(
      id: '1',
      origen: 'Nuevo Laredo',
      destino: 'CDMX Centro',
      cliente: 'CEMEX S.A.',
      tarifaPactada: 18500,
      anticipoSugerido: 9250,
      estado: 'Vigente',
    ),
    const RateCatalogItem(
      id: '2',
      origen: 'San Luis Potosí',
      destino: 'Guadalajara',
      cliente: 'Gruma Corp.',
      tarifaPactada: 12400,
      anticipoSugerido: 6200,
      estado: 'Vigente',
    ),
  ];

  int _selectedStatusFilter = 0; // 0: Todos, 1: Pendientes, 2: En Curso, 3: Completados

  @override
  void initState() {
    super.initState();
    _loadTripsAndCatalogs();
  }

  Future<void> _loadTripsAndCatalogs() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _tripRepository.fetchTrips(),
        _catalogRepository.fetchAllCatalogs(),
      ]);

      if (!mounted) return;
      final fetchedTrips = results[0] as List<TripItem>;
      final fetchedCatalogs = results[1] as AllCatalogsResponse;

      setState(() {
        if (fetchedTrips.isNotEmpty) _trips = fetchedTrips;
        if (fetchedCatalogs.drivers.isNotEmpty) {
          _drivers = fetchedCatalogs.drivers;
        }
        if (fetchedCatalogs.trucks.isNotEmpty) {
          _trucks = fetchedCatalogs.trucks;
        }
        if (fetchedCatalogs.clients.isNotEmpty) {
          _clients = fetchedCatalogs.clients;
        }
        if (fetchedCatalogs.rates.isNotEmpty) {
          _rates = fetchedCatalogs.rates;
        }
      });
    } catch (_) {
      // Mantiene datos semilla si el backend no responde
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        if (widget.openAssignModalOnLoad) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showAssignTripModal();
          });
        }
      }
    }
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

  // ==========================================================================
  // MODAL DE ASIGNACIÓN DE VIAJE A CHOFER REGISTRADO (RF-05)
  // ==========================================================================
  void _showAssignTripModal() {
    if (_drivers.isEmpty) {
      _showFeedback(
        'Primero registra al menos un chofer en Catálogos.',
        isError: true,
      );
      return;
    }

    DriverCatalogItem selectedDriver = _drivers.first;

    final truckPlates = _trucks.map((t) => t.placa).toSet().toList();
    if (truckPlates.isEmpty) truckPlates.add('NLZ-8823-A');

    String selectedPlate =
        truckPlates.contains(selectedDriver.unidadAsignada)
            ? selectedDriver.unidadAsignada
            : truckPlates.first;

    final clientNames = _clients.map((c) => c.nombreEmpresa).toSet().toList();
    if (clientNames.isEmpty) clientNames.add('CEMEX S.A.');
    String selectedClient = clientNames.first;

    int? selectedRateIdx;
    final origenCtrl = TextEditingController();
    final destinoCtrl = TextEditingController();
    final tarifaCtrl = TextEditingController();
    final anticipoCtrl = TextEditingController();

    double? selectedOrigenLat;
    double? selectedOrigenLng;
    double? selectedDestinoLat;
    double? selectedDestinoLng;

    bool isSaving = false;
    bool showErrors = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101216),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cabecera del modal con logo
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
                                'Asignar Nuevo Viaje (RF-05)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Despachar unidad y chofer registrado',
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
                    const SizedBox(height: 18),

                    // 1. Selección de Chofer Registrado
                    _FieldLabel('Chofer / Operador Registrado *'),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF181A1F),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedDriver.username,
                          isExpanded: true,
                          dropdownColor: const Color(0xFF181A1F),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          items: _drivers.map((d) {
                            return DropdownMenuItem<String>(
                              value: d.username,
                              child: Text(
                                '${d.nombre} (@${d.username})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (username) {
                            if (username == null) return;
                            final found = _drivers.firstWhere(
                              (d) => d.username == username,
                              orElse: () => _drivers.first,
                            );
                            setModalState(() {
                              selectedDriver = found;
                              if (truckPlates.contains(found.unidadAsignada)) {
                                selectedPlate = found.unidadAsignada;
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Unidad / Camión y Cliente
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FieldLabel('Camión / Unidad *'),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF181A1F),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedPlate,
                                    isExpanded: true,
                                    dropdownColor: const Color(0xFF181A1F),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    items: truckPlates
                                        .map(
                                          (p) => DropdownMenuItem<String>(
                                            value: p,
                                            child: Text(p),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(
                                          () => selectedPlate = val,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FieldLabel('Cliente *'),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF181A1F),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedClient,
                                    isExpanded: true,
                                    dropdownColor: const Color(0xFF181A1F),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    items: clientNames
                                        .map(
                                          (c) => DropdownMenuItem<String>(
                                            value: c,
                                            child: Text(
                                              c,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setModalState(() {
                                        selectedClient = val;
                                        // Si hay una tarifa asociada a este cliente, autocompletar automáticamente
                                        final matchIdx = _rates.indexWhere(
                                          (r) =>
                                              r.cliente.toLowerCase() ==
                                              val.toLowerCase(),
                                        );
                                        if (matchIdx != -1) {
                                          final r = _rates[matchIdx];
                                          selectedRateIdx = matchIdx;
                                          origenCtrl.text = r.origen;
                                          destinoCtrl.text = r.destino;
                                          tarifaCtrl.text = r.tarifaPactada
                                              .toStringAsFixed(0);
                                          anticipoCtrl.text = r.anticipoSugerido
                                              .toStringAsFixed(0);
                                          selectedOrigenLat = r.origenLat;
                                          selectedOrigenLng = r.origenLng;
                                          selectedDestinoLat = r.destinoLat;
                                          selectedDestinoLng = r.destinoLng;
                                        }
                                      });
                                    }
                                  },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 3. Selector rápido de Tarifa de Catálogo (autocompleta ruta y montos)
                    if (_rates.isNotEmpty) ...[
                      const _FieldLabel(
                        'Ruta / Tarifa de Catálogo (Autocompletar) *',
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF181A1F),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: showErrors && selectedRateIdx == null
                                ? Colors.redAccent
                                : Colors.white.withValues(alpha: 0.08),
                            width:
                                showErrors && selectedRateIdx == null ? 1.4 : 1,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: selectedRateIdx,
                            hint: Text(
                              'Selecciona una ruta o tarifa para autocompletar...',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.35),
                                fontSize: 13,
                              ),
                            ),
                            isExpanded: true,
                            dropdownColor: const Color(0xFF181A1F),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                            items: List.generate(_rates.length, (i) {
                              final r = _rates[i];
                              return DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                  '${r.origen} → ${r.destino} (\$${r.tarifaPactada.toStringAsFixed(0)})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                            onChanged: (idx) {
                              if (idx == null) return;
                              final r = _rates[idx];
                              setModalState(() {
                                selectedRateIdx = idx;
                                origenCtrl.text = r.origen;
                                destinoCtrl.text = r.destino;
                                tarifaCtrl.text =
                                    r.tarifaPactada.toStringAsFixed(0);
                                anticipoCtrl.text =
                                    r.anticipoSugerido.toStringAsFixed(0);
                                selectedOrigenLat = r.origenLat;
                                selectedOrigenLng = r.origenLng;
                                selectedDestinoLat = r.destinoLat;
                                selectedDestinoLng = r.destinoLng;
                                if (clientNames.contains(r.cliente)) {
                                  selectedClient = r.cliente;
                                }
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 4. Origen y Destino (Autocompletados de forma exacta desde la Tarifa seleccionada)
                    Row(
                      children: [
                        Expanded(
                          child: _TripInputField(
                            controller: origenCtrl,
                            label: 'Origen (Desde Tarifa) *',
                            hint: 'Ej. Nuevo Laredo',
                            readOnly: _rates.isNotEmpty,
                            showRequiredError:
                                showErrors && origenCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TripInputField(
                            controller: destinoCtrl,
                            label: 'Destino (Desde Tarifa) *',
                            hint: 'Ej. CDMX Centro',
                            readOnly: _rates.isNotEmpty,
                            showRequiredError:
                                showErrors && destinoCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 5. Tarifa Pactada y Anticipo Entregado
                    Row(
                      children: [
                        Expanded(
                          child: _TripInputField(
                            controller: tarifaCtrl,
                            label: 'Tarifa Pactada (MXN) *',
                            hint: 'Ej. 18500',
                            keyboardType: TextInputType.number,
                            showRequiredError:
                                showErrors && tarifaCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TripInputField(
                            controller: anticipoCtrl,
                            label: 'Anticipo al Chofer (MXN)',
                            hint: 'Ej. 9250',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Botón Confirmar Asignación
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final origen = origenCtrl.text.trim();
                                final destino = destinoCtrl.text.trim();
                                final tarifa =
                                    double.tryParse(tarifaCtrl.text.trim()) ??
                                        0;
                                final anticipoText = anticipoCtrl.text.trim();
                                final anticipo = anticipoText.isEmpty
                                    ? null
                                    : double.tryParse(anticipoText);

                                if (origen.isEmpty ||
                                    destino.isEmpty ||
                                    tarifaCtrl.text.trim().isEmpty) {
                                  setModalState(() => showErrors = true);
                                  _showFeedback(
                                    'Selecciona una tarifa o completa los campos obligatorios marcados en rojo (*)',
                                    isError: true,
                                  );
                                  return;
                                }
                                if (origen.toLowerCase() ==
                                    destino.toLowerCase()) {
                                  _showFeedback(
                                    'El origen y el destino del viaje no pueden ser idénticos.',
                                    isError: true,
                                  );
                                  return;
                                }
                                if (tarifa < 500 || tarifa > 500000) {
                                  _showFeedback(
                                    'Tarifa incoherente: el monto del flete debe estar entre \$500 y \$500,000 MXN.',
                                    isError: true,
                                  );
                                  return;
                                }
                                if (anticipoText.isNotEmpty &&
                                    (anticipo == null ||
                                        anticipo < 0 ||
                                        anticipo > tarifa)) {
                                  _showFeedback(
                                    'Anticipo incoherente: el anticipo al chofer no puede ser negativo ni superar la tarifa total.',
                                    isError: true,
                                  );
                                  return;
                                }

                                setModalState(() => isSaving = true);
                                try {
                                  final created =
                                      await _tripRepository.createTrip(
                                    cliente: selectedClient,
                                    origen: origen,
                                    destino: destino,
                                    origenLat: selectedOrigenLat,
                                    origenLng: selectedOrigenLng,
                                    destinoLat: selectedDestinoLat,
                                    destinoLng: selectedDestinoLng,
                                    choferUsername: selectedDriver.username,
                                    choferNombre: selectedDriver.nombre,
                                    unidadPlaca: selectedPlate,
                                    tarifa: tarifa,
                                    anticipo: anticipo,
                                  );

                                  if (!mounted) return;
                                  setState(() {
                                    _trips = [created, ..._trips];
                                  });
                                  Navigator.of(ctx).pop();
                                  _showFeedback(
                                    'Viaje ${created.folio} asignado a ${selectedDriver.nombre}',
                                  );
                                } catch (e) {
                                  final msg = e
                                      .toString()
                                      .replaceFirst('Exception: ', '');
                                  _showFeedback(msg, isError: true);
                                  setModalState(() => isSaving = false);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.black,
                                ),
                              )
                            : const Text(
                                'Confirmar y Despachar Viaje',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado con título, subtítulo y botón "+ Asignar"
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Módulo de Viajes y Fletes',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Control de despachos activos',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _showAssignTripModal,
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: Colors.black,
                        size: 20,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Asignar',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 13.5,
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
        const SizedBox(height: 18),
        Divider(
          color: Colors.white.withValues(alpha: 0.07),
          height: 1,
        ),
        const SizedBox(height: 20),

        // Selector de estado de Viajes: Todos | Pendientes | En Curso | Completados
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
              final labels = ['Todos', 'Pendientes', 'En Curso', 'Completados'];
              final isSelected = _selectedStatusFilter == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedStatusFilter = index;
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
        const SizedBox(height: 16),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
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

        // Lista dinámica de Viajes Asignados filtrados por pestaña y con clic para ver detalle
        ..._trips
            .where((t) {
              if (_selectedStatusFilter == 1) return t.isPendiente;
              if (_selectedStatusFilter == 2) return t.isEnCurso;
              if (_selectedStatusFilter == 3) return t.isCompletado;
              return true;
            })
            .map(
              (trip) => Padding(
                padding: const EdgeInsets.only(bottom: 14.0),
                child: _TripDispatchCard(
                  folio: trip.folio,
                  clientName: trip.cliente,
                  routeText: trip.routeText,
                  driverAndUnit: trip.driverAndUnit,
                  rateText: trip.formattedTarifa,
                  statusText: trip.normalizedStatusLabel,
                  onTap: () async {
                    final updated = await showTripDetailModal(
                      context,
                      trip: trip,
                      isAdminMonitor: true,
                      onUpdateStatus: (newStatus) async {
                        return await _tripRepository.updateTripStatus(
                          tripId: trip.id,
                          estado: newStatus,
                        );
                      },
                    );
                    if (updated != null && mounted) {
                      setState(() {
                        _trips = _trips
                            .map((item) =>
                                item.id == updated.id ? updated : item)
                            .toList();
                      });
                    }
                  },
                ),
              ),
            ),
      ],
    );
  }
}

class _TripDispatchCard extends StatelessWidget {
  final String folio;
  final String clientName;
  final String routeText;
  final String driverAndUnit;
  final String rateText;
  final String statusText;
  final VoidCallback? onTap;

  const _TripDispatchCard({
    required this.folio,
    required this.clientName,
    required this.routeText,
    required this.driverAndUnit,
    required this.rateText,
    required this.statusText,
    this.onTap,
  });

  (Color bg, Color border, Color text) _badgeColors() {
    final s = statusText.toUpperCase();
    if (s == 'PENDIENTE' || s == 'PROGRAMADO') {
      return (
        const Color(0xFF281A05),
        const Color(0xFFD99B26).withValues(alpha: 0.35),
        const Color(0xFFF3B33D),
      );
    }
    if (s == 'COMPLETADO' || s == 'FINALIZADO') {
      return (
        const Color(0xFF082218),
        const Color(0xFF199A68).withValues(alpha: 0.35),
        const Color(0xFF23D18B),
      );
    }
    return (
      const Color(0xFF0E1D3A),
      const Color(0xFF2B63D9).withValues(alpha: 0.35),
      const Color(0xFF5997FF),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeBorder, badgeTextCol) = _badgeColors();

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
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 15.5,
                              color: Colors.white,
                            ),
                            children: [
                              TextSpan(
                                text: '$folio  ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text: clientName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          routeText,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: badgeBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 6.5,
                          color: badgeTextCol,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: badgeTextCol,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(
                color: Colors.white.withValues(alpha: 0.07),
                height: 1,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      driverAndUnit,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    rateText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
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

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.75),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TripInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final bool readOnly;
  final bool showRequiredError;
  final ValueChanged<String>? onChanged;

  const _TripInputField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.readOnly = false,
    this.showRequiredError = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: showRequiredError
                ? Colors.redAccent
                : Colors.white.withValues(alpha: 0.75),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          onChanged: onChanged,
          style: TextStyle(
            color: readOnly ? const Color(0xFF23D18B) : Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.28),
              fontSize: 13.5,
            ),
            filled: true,
            fillColor: const Color(0xFF181A1F),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: showRequiredError
                    ? Colors.redAccent
                    : Colors.white.withValues(alpha: 0.08),
                width: showRequiredError ? 1.4 : 1.0,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: showRequiredError ? Colors.redAccent : Colors.white,
                width: 1.3,
              ),
            ),
          ),
        ),
        if (showRequiredError)
          const Padding(
            padding: EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'Campo obligatorio *',
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
