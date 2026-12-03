import 'package:flutter/material.dart';
import '../../data/models/catalog_models.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../shared/route_map_picker_modal.dart';

class AdminCatalogosView extends StatefulWidget {
  const AdminCatalogosView({super.key});

  @override
  State<AdminCatalogosView> createState() => _AdminCatalogosViewState();
}

class _AdminCatalogosViewState extends State<AdminCatalogosView> {
  final CatalogRepository _catalogRepository = CatalogRepository();
  final TextEditingController _searchController = TextEditingController();

  int _selectedCatalogTab = 0; // 0: Camiones, 1: Choferes, 2: Clientes, 3: Tarifas
  bool _isLoading = true;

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
    const TruckCatalogItem(
      id: '3',
      placa: 'MTY-9902-C',
      modelo: 'Peterbilt 579',
      anio: 2022,
      odometro: 95400,
      estado: 'En Taller',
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
      telefono: '+52 81 1234 5678',
    ),
    const DriverCatalogItem(
      id: '2',
      nombre: 'Ricardo Morales',
      username: 'ricardo',
      licencia: 'Licencia Federal B',
      unidadAsignada: 'SLP-4421-B',
      estadoOperativo: 'En Ruta',
      telefono: '+52 81 8765 4321',
    ),
  ];

  List<ClientCatalogItem> _clients = [
    const ClientCatalogItem(
      id: '1',
      nombreEmpresa: 'CEMEX S.A.',
      rfc: 'CEM880101AAA',
      contacto: 'Ing. Roberto Garza',
      rutaFrecuente: 'Nuevo Laredo a CDMX Centro',
      estado: 'Activo',
    ),
    const ClientCatalogItem(
      id: '2',
      nombreEmpresa: 'Gruma Corp.',
      rfc: 'GRU920512BBB',
      contacto: 'Lic. Mariana Solís',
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

  @override
  void initState() {
    super.initState();
    _loadCatalogsFromBackend();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogsFromBackend() async {
    setState(() => _isLoading = true);
    try {
      final response = await _catalogRepository.fetchAllCatalogs();
      if (!mounted) return;
      setState(() {
        _trucks = response.trucks;
        _drivers = response.drivers;
        _clients = response.clients;
        _rates = response.rates;
      });
    } catch (_) {
      // Si el backend aún no se reinició, conserva los datos locales semilla
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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

  void _openCreateModal() {
    switch (_selectedCatalogTab) {
      case 0:
        _showCreateTruckModal();
        break;
      case 1:
        _showCreateDriverModal();
        break;
      case 2:
        _showCreateClientModal();
        break;
      case 3:
        _showCreateRateModal();
        break;
    }
  }

  // ==========================================================================
  // MODAL 1: ALTA DE CAMIÓN
  // ==========================================================================
  void _showCreateTruckModal() {
    final placaCtrl = TextEditingController();
    final modeloCtrl = TextEditingController();
    final anioCtrl = TextEditingController();
    final odometroCtrl = TextEditingController();
    String selectedStatus = 'Disponible';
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
                    const _ModalHeader(
                      title: 'Alta de Camión / Unidad',
                      subtitle: 'Registrar nuevo tractocamión en la flota',
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: placaCtrl,
                      label: 'Placa / Número Económico *',
                      hint: 'Ej. MTY-4510-D',
                      textCapitalization: TextCapitalization.characters,
                      showRequiredError:
                          showErrors && placaCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (showErrors) setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 14),
                    _ModalTextField(
                      controller: modeloCtrl,
                      label: 'Marca y Modelo *',
                      hint: 'Ej. Kenworth T680',
                      showRequiredError:
                          showErrors && modeloCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (showErrors) setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: anioCtrl,
                            label: 'Año *',
                            hint: 'Ej. 2024',
                            keyboardType: TextInputType.number,
                            showRequiredError:
                                showErrors && anioCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: odometroCtrl,
                            label: 'Odómetro Inicial (KM) *',
                            hint: 'Ej. 85000',
                            keyboardType: TextInputType.number,
                            showRequiredError:
                                showErrors && odometroCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Estado Operativo',
                      value: selectedStatus,
                      items: const ['Disponible', 'En Ruta', 'En Taller'],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Camión',
                      isLoading: isSaving,
                      onPressed: () async {
                        final placa = placaCtrl.text.trim().toUpperCase();
                        final modelo = modeloCtrl.text.trim();
                        final anio = int.tryParse(anioCtrl.text.trim());
                        final odometro =
                            int.tryParse(odometroCtrl.text.trim());

                        if (placa.isEmpty ||
                            modelo.isEmpty ||
                            anioCtrl.text.trim().isEmpty ||
                            odometroCtrl.text.trim().isEmpty) {
                          setModalState(() => showErrors = true);
                          _showFeedback(
                            'Completa todos los campos obligatorios marcados en rojo (*)',
                            isError: true,
                          );
                          return;
                        }
                        if (placa.length < 4 ||
                            placa.length > 15 ||
                            !RegExp(r'^[A-Z0-9-]+$').hasMatch(placa)) {
                          _showFeedback(
                            'Placa inválida: usa entre 4 y 15 letras, números o guiones (ej. MTY-4510-D).',
                            isError: true,
                          );
                          return;
                        }
                        final maxYear = DateTime.now().year + 1;
                        if (anio == null || anio < 1990 || anio > maxYear) {
                          _showFeedback(
                            'Año incoherente: el año de la unidad debe estar entre 1990 y $maxYear.',
                            isError: true,
                          );
                          return;
                        }
                        if (odometro == null ||
                            odometro < 0 ||
                            odometro > 3500000) {
                          _showFeedback(
                            'Odómetro incoherente: debe ser un valor entre 0 y 3,500,000 km.',
                            isError: true,
                          );
                          return;
                        }

                        setModalState(() => isSaving = true);
                        try {
                          final created = await _catalogRepository.createTruck(
                            placa: placa,
                            modelo: modelo,
                            anio: anio,
                            odometro: odometro,
                            estado: selectedStatus,
                          );
                          if (!mounted) return;
                          setState(() {
                            _trucks = [created, ..._trucks];
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback('Camión $placa dado de alta con éxito');
                        } catch (e) {
                          final msg =
                              e.toString().replaceFirst('Exception: ', '');
                          _showFeedback(msg, isError: true);
                          setModalState(() => isSaving = false);
                        }
                      },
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

  // ==========================================================================
  // MODAL 2: ALTA DE CHOFER (CREA CUENTA PARA QUE EL CHOFER INICIE SESIÓN)
  // ==========================================================================
  void _showCreateDriverModal() {
    final nombreCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final licenciaCtrl = TextEditingController();
    final telefonoCtrl = TextEditingController();
    String selectedTruck = _trucks.isNotEmpty ? _trucks.first.placa : 'Sin asignar';
    final truckOptions = {
      'Sin asignar',
      ..._trucks.map((t) => t.placa),
    }.toList();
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
                    const _ModalHeader(
                      title: 'Alta de Chofer / Operador',
                      subtitle:
                          'Crea su perfil y credenciales de acceso a la app',
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: nombreCtrl,
                      label: 'Nombre Completo *',
                      hint: 'Ej. Luis Hernández',
                      showRequiredError:
                          showErrors && nombreCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (showErrors) setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: usernameCtrl,
                            label: 'Usuario de Login *',
                            hint: 'Ej. chofer2',
                            showRequiredError:
                                showErrors && usernameCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: passwordCtrl,
                            label: 'Contraseña *',
                            hint: 'Ej. chofer123',
                            showRequiredError:
                                showErrors && passwordCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: licenciaCtrl,
                            label: 'Tipo de Licencia',
                            hint: 'Ej. Licencia Federal B',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: telefonoCtrl,
                            label: 'Teléfono',
                            hint: 'Ej. 81 1234 5678',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Camión / Unidad Asignada',
                      value: truckOptions.contains(selectedTruck)
                          ? selectedTruck
                          : 'Sin asignar',
                      items: truckOptions,
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedTruck = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Chofer',
                      isLoading: isSaving,
                      onPressed: () async {
                        final nombre = nombreCtrl.text.trim();
                        final username =
                            usernameCtrl.text.trim().toLowerCase();
                        final password = passwordCtrl.text.trim();

                        if (nombre.isEmpty ||
                            username.isEmpty ||
                            password.isEmpty) {
                          setModalState(() => showErrors = true);
                          _showFeedback(
                            'Completa todos los campos obligatorios marcados en rojo (*)',
                            isError: true,
                          );
                          return;
                        }
                        if (password.length < 4) {
                          _showFeedback(
                            'La contraseña del chofer debe tener al menos 4 caracteres.',
                            isError: true,
                          );
                          return;
                        }

                        setModalState(() => isSaving = true);
                        try {
                          final created = await _catalogRepository.createDriver(
                            nombre: nombre,
                            username: username,
                            password: password,
                            licencia: licenciaCtrl.text.trim().isEmpty
                                ? 'Licencia Federal B'
                                : licenciaCtrl.text.trim(),
                            unidadAsignada: selectedTruck,
                            telefono: telefonoCtrl.text.trim(),
                          );
                          if (!mounted) return;
                          setState(() {
                            _drivers = [created, ..._drivers];
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback(
                            'Chofer $nombre registrado (Usuario: @$username)',
                          );
                        } catch (e) {
                          final msg =
                              e.toString().replaceFirst('Exception: ', '');
                          _showFeedback(msg, isError: true);
                          setModalState(() => isSaving = false);
                        }
                      },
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

  // ==========================================================================
  // MODAL 3: ALTA DE CLIENTE
  // ==========================================================================
  void _showCreateClientModal() {
    final empresaCtrl = TextEditingController();
    final rfcCtrl = TextEditingController();
    final contactoCtrl = TextEditingController();
    final rutaCtrl = TextEditingController();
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
                    const _ModalHeader(
                      title: 'Alta de Cliente',
                      subtitle: 'Registrar nueva empresa contratante de fletes',
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: empresaCtrl,
                      label: 'Razón Social / Nombre de Empresa *',
                      hint: 'Ej. Ternium México S.A.',
                      showRequiredError:
                          showErrors && empresaCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (showErrors) setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: rfcCtrl,
                            label: 'RFC',
                            hint: 'Ej. TME950101AAA',
                            textCapitalization: TextCapitalization.characters,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: contactoCtrl,
                            label: 'Contacto Principal',
                            hint: 'Ej. Ing. Carlos Ruiz',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ModalTextField(
                      controller: rutaCtrl,
                      label: 'Ruta Frecuente *',
                      hint: 'Ej. Monterrey a Querétaro',
                      showRequiredError:
                          showErrors && rutaCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (showErrors) setModalState(() {});
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Cliente',
                      isLoading: isSaving,
                      onPressed: () async {
                        final nombreEmpresa = empresaCtrl.text.trim();
                        final ruta = rutaCtrl.text.trim();

                        if (nombreEmpresa.isEmpty || ruta.isEmpty) {
                          setModalState(() => showErrors = true);
                          _showFeedback(
                            'Completa todos los campos obligatorios marcados en rojo (*)',
                            isError: true,
                          );
                          return;
                        }

                        setModalState(() => isSaving = true);
                        try {
                          final created = await _catalogRepository.createClient(
                            nombreEmpresa: nombreEmpresa,
                            rfc: rfcCtrl.text.trim(),
                            contacto: contactoCtrl.text.trim(),
                            rutaFrecuente: ruta,
                          );
                          if (!mounted) return;
                          setState(() {
                            _clients = [created, ..._clients];
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback(
                            'Cliente $nombreEmpresa dado de alta con éxito',
                          );
                        } catch (e) {
                          final msg =
                              e.toString().replaceFirst('Exception: ', '');
                          _showFeedback(msg, isError: true);
                          setModalState(() => isSaving = false);
                        }
                      },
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

  // ==========================================================================
  // MODAL 4: ALTA DE TARIFA (CON SELECTOR DE ORIGEN Y DESTINO EN MAPA)
  // ==========================================================================
  void _showCreateRateModal() {
    final origenCtrl = TextEditingController();
    final destinoCtrl = TextEditingController();
    final tarifaCtrl = TextEditingController();
    final anticipoCtrl = TextEditingController();
    double? pickedOrigenLat;
    double? pickedOrigenLng;
    double? pickedDestinoLat;
    double? pickedDestinoLng;
    double pickedDistanceKm = 0;

    final clientOptions = {
      'General',
      ..._clients.map((c) => c.nombreEmpresa),
    }.toList();
    String selectedClient = clientOptions.first;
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
                    const _ModalHeader(
                      title: 'Alta de Tarifa de Ruta',
                      subtitle: 'Definir costo pactado de flete y anticipo',
                    ),
                    const SizedBox(height: 16),

                    // Botón prominente para abrir el Mapa Interactivo y elegir Origen y Destino
                    Material(
                      color: const Color(0xFF0E1D3A),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          final picked = await showRouteMapPickerModal(
                            ctx,
                            initialOrigen: origenCtrl.text,
                            initialDestino: destinoCtrl.text,
                          );
                          if (picked != null) {
                            setModalState(() {
                              origenCtrl.text = picked.origenName;
                              destinoCtrl.text = picked.destinoName;
                              pickedOrigenLat = picked.origenCoords.latitude;
                              pickedOrigenLng = picked.origenCoords.longitude;
                              pickedDestinoLat = picked.destinoCoords.latitude;
                              pickedDestinoLng = picked.destinoCoords.longitude;
                              pickedDistanceKm = picked.distanceKm;
                            });
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF5997FF)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2196F3),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.map_outlined,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Seleccionar Origen y Destino en el Mapa',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      pickedDistanceKm > 0
                                          ? 'Ruta exacta trazada: ${pickedDistanceKm.toStringAsFixed(0)} km de carretera'
                                          : 'Toca aquí para abrir el mapa y fijar los puntos exactos',
                                      style: TextStyle(
                                        color: pickedDistanceKm > 0
                                            ? const Color(0xFF23D18B)
                                            : Colors.white
                                                .withValues(alpha: 0.6),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: origenCtrl,
                            label: 'Ciudad Origen *',
                            hint: 'Ej. Monterrey',
                            showRequiredError:
                                showErrors && origenCtrl.text.trim().isEmpty,
                            onChanged: (_) {
                              if (showErrors) setModalState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: destinoCtrl,
                            label: 'Ciudad Destino *',
                            hint: 'Ej. Veracruz',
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
                    _ModalDropdown(
                      label: 'Cliente Asociado',
                      value: selectedClient,
                      items: clientOptions,
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedClient = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: tarifaCtrl,
                            label: 'Tarifa Pactada (MXN) *',
                            hint: 'Ej. 22500',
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
                          child: _ModalTextField(
                            controller: anticipoCtrl,
                            label: 'Anticipo Sugerido (MXN)',
                            hint: 'Ej. 11250',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Tarifa',
                      isLoading: isSaving,
                      onPressed: () async {
                        final origen = origenCtrl.text.trim();
                        final destino = destinoCtrl.text.trim();
                        final tarifa =
                            double.tryParse(tarifaCtrl.text.trim()) ?? 0;
                        final anticipoText = anticipoCtrl.text.trim();
                        final anticipo = anticipoText.isEmpty
                            ? null
                            : double.tryParse(anticipoText);

                        if (origen.isEmpty ||
                            destino.isEmpty ||
                            tarifaCtrl.text.trim().isEmpty) {
                          setModalState(() => showErrors = true);
                          _showFeedback(
                            'Completa todos los campos obligatorios marcados en rojo (*)',
                            isError: true,
                          );
                          return;
                        }
                        if (origen.toLowerCase() == destino.toLowerCase()) {
                          _showFeedback(
                            'El punto de origen y el destino no pueden ser el mismo lugar.',
                            isError: true,
                          );
                          return;
                        }
                        if (tarifa < 500 || tarifa > 500000) {
                          _showFeedback(
                            'Tarifa incoherente: el flete pactado debe estar entre \$500 y \$500,000 MXN.',
                            isError: true,
                          );
                          return;
                        }
                        if (anticipoText.isNotEmpty &&
                            (anticipo == null ||
                                anticipo < 0 ||
                                anticipo > tarifa)) {
                          _showFeedback(
                            'Anticipo incoherente: no puede ser negativo ni mayor que la tarifa pactada.',
                            isError: true,
                          );
                          return;
                        }

                        setModalState(() => isSaving = true);
                        try {
                          final created = await _catalogRepository.createRate(
                            origen: origen,
                            destino: destino,
                            tarifaPactada: tarifa,
                            cliente: selectedClient,
                            anticipoSugerido: anticipo,
                            origenLat: pickedOrigenLat,
                            origenLng: pickedOrigenLng,
                            destinoLat: pickedDestinoLat,
                            destinoLng: pickedDestinoLng,
                            distanciaKm: pickedDistanceKm > 0
                                ? pickedDistanceKm
                                : null,
                          );
                          if (!mounted) return;
                          setState(() {
                            _rates = [created, ..._rates];
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback(
                            'Tarifa $origen → $destino registrada con éxito',
                          );
                        } catch (e) {
                          final msg =
                              e.toString().replaceFirst('Exception: ', '');
                          _showFeedback(msg, isError: true);
                          setModalState(() => isSaving = false);
                        }
                      },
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
    final tabNames = ['Camiones', 'Choferes', 'Clientes', 'Tarifas'];
    final currentTabLower = tabNames[_selectedCatalogTab].toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado con título y botón "+ Alta"
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                'Catálogos Operativos (RF-05)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _openCreateModal,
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
                        'Alta',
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
        const SizedBox(height: 16),

        // Selector de sub-pestañas: Camiones | Choferes | Clientes | Tarifas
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
            children: List.generate(tabNames.length, (index) {
              final isSelected = _selectedCatalogTab == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCatalogTab = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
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
                        tabNames[index],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.55),
                          fontSize: 12.5,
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
        const SizedBox(height: 12),

        // Buscador
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF121316),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
            cursorColor: Colors.white70,
            decoration: InputDecoration(
              hintText: 'Buscar en $currentTabLower...',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 13.5,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: Colors.white.withValues(alpha: 0.4),
                size: 19,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Divider(
          color: Colors.white.withValues(alpha: 0.07),
          height: 1,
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

        // Lista de elementos del catálogo seleccionado
        ..._buildCatalogItemsList(),
      ],
    );
  }

  List<Widget> _buildCatalogItemsList() {
    final query = _searchController.text.trim().toLowerCase();

    final currentList = switch (_selectedCatalogTab) {
      0 => _trucks
          .map((t) => (
                title: t.placa,
                subtitle: t.subtitle,
                status: t.estado,
                onTap: () => _showEditTruckModal(t),
                onDelete: () => _confirmAndDeleteCatalogItem(
                  entityLabel: 'camión',
                  itemTitle: t.placa,
                  onConfirmDelete: () async {
                    final msg = await _catalogRepository.deleteTruck(t.id);
                    if (!mounted) return;
                    setState(() {
                      _trucks = _trucks.where((item) => item.id != t.id).toList();
                    });
                    _showFeedback(msg);
                  },
                ),
              ))
          .toList(),
      1 => _drivers
          .map((d) => (
                title: d.nombre,
                subtitle: d.subtitle,
                status: d.estadoOperativo,
                onTap: () => _showEditDriverModal(d),
                onDelete: () => _confirmAndDeleteCatalogItem(
                  entityLabel: 'chofer',
                  itemTitle: d.nombre,
                  onConfirmDelete: () async {
                    final msg = await _catalogRepository.deleteDriver(d.id);
                    if (!mounted) return;
                    setState(() {
                      _drivers =
                          _drivers.where((item) => item.id != d.id).toList();
                    });
                    _showFeedback(msg);
                  },
                ),
              ))
          .toList(),
      2 => _clients
          .map((c) => (
                title: c.nombreEmpresa,
                subtitle: c.subtitle,
                status: c.estado,
                onTap: () => _showEditClientModal(c),
                onDelete: () => _confirmAndDeleteCatalogItem(
                  entityLabel: 'cliente',
                  itemTitle: c.nombreEmpresa,
                  onConfirmDelete: () async {
                    final msg = await _catalogRepository.deleteClient(c.id);
                    if (!mounted) return;
                    setState(() {
                      _clients =
                          _clients.where((item) => item.id != c.id).toList();
                    });
                    _showFeedback(msg);
                  },
                ),
              ))
          .toList(),
      _ => _rates
          .map((r) => (
                title: r.title,
                subtitle: r.subtitle,
                status: r.estado,
                onTap: () => _showEditRateModal(r),
                onDelete: () => _confirmAndDeleteCatalogItem(
                  entityLabel: 'tarifa',
                  itemTitle: r.title,
                  onConfirmDelete: () async {
                    final msg = await _catalogRepository.deleteRate(r.id);
                    if (!mounted) return;
                    setState(() {
                      _rates = _rates.where((item) => item.id != r.id).toList();
                    });
                    _showFeedback(msg);
                  },
                ),
              ))
          .toList(),
    };

    final filtered = currentList.where((item) {
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query) ||
          item.status.toLowerCase().contains(query);
    }).toList();

    return filtered
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: _CatalogItemCard(
              title: item.title,
              subtitle: item.subtitle,
              statusLabel: item.status,
              onTap: item.onTap,
              onDelete: item.onDelete,
            ),
          ),
        )
        .toList();
  }

  Future<void> _confirmAndDeleteCatalogItem({
    required String entityLabel,
    required String itemTitle,
    required Future<void> Function() onConfirmDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14161B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        title: Text(
          'Eliminar $entityLabel',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '¿Deseas eliminar "$itemTitle" de forma permanente de la base de datos?',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 13.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Eliminar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await onConfirmDelete();
    } catch (e) {
      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  // ==========================================================================
  // EDICIÓN DE CATÁLOGOS AL TOCAR UN REGISTRO (Sprint 6)
  // ==========================================================================
  void _showEditTruckModal(TruckCatalogItem truck) {
    final placaCtrl = TextEditingController(text: truck.placa);
    final modeloCtrl = TextEditingController(text: truck.modelo);
    final anioCtrl = TextEditingController(text: truck.anio.toString());
    final odometroCtrl = TextEditingController(text: truck.odometro.toString());
    String selectedStatus = truck.estado;
    bool isSaving = false;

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
                    _ModalHeader(
                      title: 'Editar Camión (${truck.placa})',
                      subtitle: 'Actualizar estado u odómetro de la unidad',
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: placaCtrl,
                      label: 'Placa',
                      hint: truck.placa,
                    ),
                    const SizedBox(height: 14),
                    _ModalTextField(
                      controller: modeloCtrl,
                      label: 'Marca y Modelo',
                      hint: truck.modelo,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: anioCtrl,
                            label: 'Año',
                            hint: '2024',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: odometroCtrl,
                            label: 'Odómetro (KM)',
                            hint: '0',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Estado Operativo',
                      value: ['Disponible', 'En Ruta', 'En Taller']
                              .contains(selectedStatus)
                          ? selectedStatus
                          : 'Disponible',
                      items: const ['Disponible', 'En Ruta', 'En Taller'],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Cambios',
                      isLoading: isSaving,
                      onPressed: () async {
                        setModalState(() => isSaving = true);
                        try {
                          final updated = await _catalogRepository.updateTruck(
                            id: truck.id,
                            placa: placaCtrl.text.trim().toUpperCase(),
                            modelo: modeloCtrl.text.trim(),
                            anio:
                                int.tryParse(anioCtrl.text.trim()) ?? truck.anio,
                            odometro: int.tryParse(odometroCtrl.text.trim()) ??
                                truck.odometro,
                            estado: selectedStatus,
                          );
                          if (!mounted) return;
                          setState(() {
                            _trucks = _trucks
                                .map((t) => t.id == updated.id ? updated : t)
                                .toList();
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback('Camión ${updated.placa} actualizado');
                        } catch (e) {
                          _showFeedback(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                          setModalState(() => isSaving = false);
                        }
                      },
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

  void _showEditDriverModal(DriverCatalogItem driver) {
    final nombreCtrl = TextEditingController(text: driver.nombre);
    final licenciaCtrl = TextEditingController(text: driver.licencia);
    String selectedStatus = driver.estadoOperativo;
    final truckOptions = {
      'Sin asignar',
      ..._trucks.map((t) => t.placa),
    }.toList();
    String selectedTruck = truckOptions.contains(driver.unidadAsignada)
        ? driver.unidadAsignada
        : 'Sin asignar';
    bool isSaving = false;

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
                    _ModalHeader(
                      title: 'Editar Chofer (@${driver.username})',
                      subtitle: 'Actualizar unidad o estado del operador',
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: nombreCtrl,
                      label: 'Nombre Completo',
                      hint: driver.nombre,
                    ),
                    const SizedBox(height: 14),
                    _ModalTextField(
                      controller: licenciaCtrl,
                      label: 'Tipo de Licencia',
                      hint: driver.licencia,
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Unidad Asignada',
                      value: selectedTruck,
                      items: truckOptions,
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedTruck = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Estado Operativo',
                      value: ['Disponible', 'En Ruta', 'Descanso']
                              .contains(selectedStatus)
                          ? selectedStatus
                          : 'Disponible',
                      items: const ['Disponible', 'En Ruta', 'Descanso'],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Cambios',
                      isLoading: isSaving,
                      onPressed: () async {
                        setModalState(() => isSaving = true);
                        try {
                          final updated = await _catalogRepository.updateDriver(
                            id: driver.id,
                            nombre: nombreCtrl.text.trim(),
                            licencia: licenciaCtrl.text.trim(),
                            unidadAsignada: selectedTruck,
                            estadoOperativo: selectedStatus,
                          );
                          if (!mounted) return;
                          setState(() {
                            _drivers = _drivers
                                .map((d) => d.id == updated.id ? updated : d)
                                .toList();
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback('Chofer ${updated.nombre} actualizado');
                        } catch (e) {
                          _showFeedback(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                          setModalState(() => isSaving = false);
                        }
                      },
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

  void _showEditClientModal(ClientCatalogItem client) {
    final empresaCtrl = TextEditingController(text: client.nombreEmpresa);
    final rfcCtrl = TextEditingController(text: client.rfc);
    final contactoCtrl = TextEditingController(text: client.contacto);
    final rutaCtrl = TextEditingController(text: client.rutaFrecuente);
    String selectedStatus = client.estado;
    bool isSaving = false;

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
                    _ModalHeader(
                      title: 'Editar Cliente',
                      subtitle: client.nombreEmpresa,
                    ),
                    const SizedBox(height: 18),
                    _ModalTextField(
                      controller: empresaCtrl,
                      label: 'Nombre de Empresa',
                      hint: client.nombreEmpresa,
                    ),
                    const SizedBox(height: 14),
                    _ModalTextField(
                      controller: rutaCtrl,
                      label: 'Ruta Frecuente',
                      hint: client.rutaFrecuente,
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Estado',
                      value: ['Activo', 'Inactivo'].contains(selectedStatus)
                          ? selectedStatus
                          : 'Activo',
                      items: const ['Activo', 'Inactivo'],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Cambios',
                      isLoading: isSaving,
                      onPressed: () async {
                        setModalState(() => isSaving = true);
                        try {
                          final updated = await _catalogRepository.updateClient(
                            id: client.id,
                            nombreEmpresa: empresaCtrl.text.trim(),
                            rfc: rfcCtrl.text.trim(),
                            contacto: contactoCtrl.text.trim(),
                            rutaFrecuente: rutaCtrl.text.trim(),
                            estado: selectedStatus,
                          );
                          if (!mounted) return;
                          setState(() {
                            _clients = _clients
                                .map((c) => c.id == updated.id ? updated : c)
                                .toList();
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback(
                            'Cliente ${updated.nombreEmpresa} actualizado',
                          );
                        } catch (e) {
                          _showFeedback(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                          setModalState(() => isSaving = false);
                        }
                      },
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

  void _showEditRateModal(RateCatalogItem rate) {
    final origenCtrl = TextEditingController(text: rate.origen);
    final destinoCtrl = TextEditingController(text: rate.destino);
    final tarifaCtrl =
        TextEditingController(text: rate.tarifaPactada.toStringAsFixed(0));
    final anticipoCtrl =
        TextEditingController(text: rate.anticipoSugerido.toStringAsFixed(0));
    String selectedStatus = rate.estado;
    bool isSaving = false;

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
                    _ModalHeader(
                      title: 'Editar Tarifa Pactada',
                      subtitle: rate.title,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: origenCtrl,
                            label: 'Origen',
                            hint: rate.origen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: destinoCtrl,
                            label: 'Destino',
                            hint: rate.destino,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModalTextField(
                            controller: tarifaCtrl,
                            label: 'Tarifa Pactada (MXN)',
                            hint: '18500',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModalTextField(
                            controller: anticipoCtrl,
                            label: 'Anticipo Sugerido (MXN)',
                            hint: '9250',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ModalDropdown(
                      label: 'Estado',
                      value: ['Vigente', 'Inactiva'].contains(selectedStatus)
                          ? selectedStatus
                          : 'Vigente',
                      items: const ['Vigente', 'Inactiva'],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    _ModalSubmitButton(
                      label: 'Guardar Cambios',
                      isLoading: isSaving,
                      onPressed: () async {
                        setModalState(() => isSaving = true);
                        try {
                          final updated = await _catalogRepository.updateRate(
                            id: rate.id,
                            origen: origenCtrl.text.trim(),
                            destino: destinoCtrl.text.trim(),
                            cliente: rate.cliente,
                            tarifaPactada:
                                double.tryParse(tarifaCtrl.text.trim()) ??
                                    rate.tarifaPactada,
                            anticipoSugerido:
                                double.tryParse(anticipoCtrl.text.trim()) ??
                                    rate.anticipoSugerido,
                            estado: selectedStatus,
                          );
                          if (!mounted) return;
                          setState(() {
                            _rates = _rates
                                .map((r) => r.id == updated.id ? updated : r)
                                .toList();
                          });
                          Navigator.of(ctx).pop();
                          _showFeedback('Tarifa ${updated.title} actualizada');
                        } catch (e) {
                          _showFeedback(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                          setModalState(() => isSaving = false);
                        }
                      },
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
}

// ============================================================================
// WIDGETS DE TARJETA Y FORMULARIO MODAL DE ALTA
// ============================================================================
class _CatalogItemCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String statusLabel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const _CatalogItemCard({
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    this.onTap,
    this.onDelete,
  });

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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF23252A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Eliminar registro',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: Colors.redAccent.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ModalHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ModalHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
          icon: const Icon(Icons.close_rounded, color: Colors.white54),
        ),
      ],
    );
  }
}

class _ModalTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool showRequiredError;
  final ValueChanged<String>? onChanged;

  const _ModalTextField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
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
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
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

class _ModalDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _ModalDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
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
              value: value,
              isExpanded: true,
              dropdownColor: const Color(0xFF181A1F),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              items: items
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _ModalSubmitButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _ModalSubmitButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.black,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}
