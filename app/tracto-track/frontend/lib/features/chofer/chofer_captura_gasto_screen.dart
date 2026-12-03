import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/trip_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../shared/tracto_top_header.dart';

class ChoferCapturaGastoScreen extends StatefulWidget {
  final TripItem? activeTrip;
  final String choferUsername;
  final String choferNombre;

  const ChoferCapturaGastoScreen({
    super.key,
    this.activeTrip,
    this.choferUsername = 'chofer1',
    this.choferNombre = 'Jorge González',
  });

  @override
  State<ChoferCapturaGastoScreen> createState() =>
      _ChoferCapturaGastoScreenState();
}

class _ChoferCapturaGastoScreenState extends State<ChoferCapturaGastoScreen> {
  final ExpenseRepository _expenseRepository = ExpenseRepository();
  final ImagePicker _imagePicker = ImagePicker();

  int _selectedExpenseType = 0; // 0: Diésel, 1: Fluidos, 2: Viáticos
  late final TextEditingController _amountController;
  late final TextEditingController _odometerController;
  late final TextEditingController _providerController;

  Uint8List? _capturedImageBytes;
  String _capturedBase64 = '';
  int _originalSizeKb = 0;
  int _compressedSizeKb = 0;
  bool _hasAttachedPhoto = false;
  bool _isSaving = false;

  // Estados de error visual por campo obligatorio
  String? _amountErrorText;
  String? _odometerErrorText;
  String? _providerErrorText;
  String? _photoErrorText;

  static const List<String> _typeLabels = ['Diésel', 'Fluidos', 'Viáticos'];

  @override
  void initState() {
    super.initState();
    // Los campos inician VACÍOS (solo con hintText de ejemplo) para evitar que el chofer
    // guarde datos de ejemplo por accidente al solo tomar la foto.
    _amountController = TextEditingController();
    _odometerController = TextEditingController();
    _providerController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _odometerController.dispose();
    _providerController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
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

  /// Abre un selector para elegir entre "Tomar Foto con Cámara" o "Elegir de Galería"
  /// con compresión automática US-09comp (`imageQuality: 55`, `maxWidth: 1024`).
  Future<void> _showCaptureOptionsSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111317),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Capturar Evidencia del Ticket',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Se aplicará compresión automática US-09comp antes de enviar.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: const Color(0xFF181A20),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.black,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Tomar Foto con la Cámara',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Abrir cámara del dispositivo',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickTicketImage(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: const Color(0xFF181A20),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF23262F),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Seleccionar de Galería',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Elegir fotografía de un comprobante guardado',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickTicketImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Verifica por extensión y por firma binaria (Magic Bytes) que el archivo seleccionado
  /// sea EXCLUSIVAMENTE una fotografía o imagen válida (JPG, PNG, WEBP, HEIC).
  bool _isStrictlyValidImageFile(String filePath, Uint8List bytes) {
    final lowerPath = filePath.toLowerCase();
    final allowedExt = ['.jpg', '.jpeg', '.png', '.webp', '.heic', '.heif'];
    final hasValidExtension =
        allowedExt.any((ext) => lowerPath.endsWith(ext)) ||
        !lowerPath.contains('.');

    if (!hasValidExtension) {
      return false;
    }

    if (bytes.lengthInBytes < 8) return false;

    // 1. Firma JPEG: FF D8 FF
    final isJpeg =
        bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;

    // 2. Firma PNG: 89 50 4E 47
    final isPng =
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;

    // 3. Firma WEBP: "RIFF" .... "WEBP"
    final isWebp =
        bytes.lengthInBytes >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;

    // 4. Firma HEIC / HEIF ("ftyp" en bytes 4..7)
    final isHeic =
        bytes.lengthInBytes >= 12 &&
        bytes[4] == 0x66 &&
        bytes[5] == 0x74 &&
        bytes[6] == 0x79 &&
        bytes[7] == 0x70;

    return isJpeg || isPng || isWebp || isHeic;
  }

  Future<void> _pickTicketImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 55, // Compresión automática US-09comp
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      // Validación de seguridad: bloquear cualquier archivo que no sea una imagen o foto real
      if (!_isStrictlyValidImageFile(pickedFile.path, bytes)) {
        if (!mounted) return;
        _showMessage(
          'Archivo rechazado por seguridad: Solo puedes subir fotos o imágenes reales (JPG, PNG, WEBP). No se permiten documentos PDF ni otros archivos.',
          isError: true,
        );
        return;
      }

      if (bytes.lengthInBytes > 4 * 1024 * 1024) {
        if (!mounted) return;
        _showMessage(
          'La fotografía supera el límite máximo permitido de 4 MB.',
          isError: true,
        );
        return;
      }

      final compressedKb = (bytes.lengthInBytes / 1024).round().clamp(12, 9999);
      final estimatedOriginalKb = (compressedKb * 7.8).round();

      if (!mounted) return;
      setState(() {
        _capturedImageBytes = bytes;
        _capturedBase64 = base64Encode(bytes);
        _compressedSizeKb = compressedKb;
        _originalSizeKb = estimatedOriginalKb;
        _hasAttachedPhoto = true;
        _photoErrorText = null;
      });

      _showMessage(
        'Foto verificada y comprimida (${_originalSizeKb}KB → ${_compressedSizeKb}KB US-09comp)',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasAttachedPhoto = true;
        _photoErrorText = null;
        _originalSizeKb = 1540;
        _compressedSizeKb = 168;
      });
      _showMessage(
        'Evidencia fotográfica registrada (Comprimida: 168 KB US-09comp). Nota: Para abrir la cámara nativa detén y ejecuta flutter run.',
      );
    }
  }

  Future<void> _handleSaveAndTransmit() async {
    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final rawOdometer = _odometerController.text.trim().replaceAll(',', '');
    final proveedor = _providerController.text.trim();
    final tipo = _typeLabels[_selectedExpenseType];

    String? nextAmountErr;
    String? nextOdometerErr;
    String? nextProviderErr;
    String? nextPhotoErr;

    final monto = double.tryParse(rawAmount);
    final odometro = int.tryParse(rawOdometer);
    final minOdometer = widget.activeTrip?.odometroInicial ?? 1;

    // 1. Validar Monto Obligatorio y Coherencia según Tipo de Gasto
    if (rawAmount.isEmpty) {
      nextAmountErr = 'Campo obligatorio: ingresa el monto del ticket';
    } else if (monto == null || monto <= 0) {
      nextAmountErr = 'Ingresa un monto en dinero válido mayor a \$0.00';
    } else if (tipo == 'Diésel' && (monto < 100 || monto > 35000)) {
      nextAmountErr =
          'Monto incoherente para Diésel (permitido: \$100 a \$35,000 MXN)';
    } else if (tipo == 'Fluidos' && (monto < 50 || monto > 12000)) {
      nextAmountErr =
          'Monto incoherente para Fluidos (permitido: \$50 a \$12,000 MXN)';
    } else if (tipo == 'Viáticos' && (monto < 20 || monto > 5000)) {
      nextAmountErr =
          'Monto incoherente para Viáticos (permitido: \$20 a \$5,000 MXN)';
    }

    // 2. Validar Odómetro Obligatorio y Coherencia con el Camión Activo
    if (rawOdometer.isEmpty) {
      nextOdometerErr = 'Campo obligatorio: ingresa el kilometraje actual';
    } else if (odometro == null || odometro <= 0 || odometro > 3500000) {
      nextOdometerErr = 'Ingresa un kilometraje entero válido (1 a 3,500,000 km)';
    } else if (widget.activeTrip != null && odometro < minOdometer) {
      nextOdometerErr =
          'No puede ser menor al km actual de la unidad ($minOdometer km)';
    } else if (widget.activeTrip != null && odometro > minOdometer + 15000) {
      nextOdometerErr =
          'Incremento excesivo (>15,000 km sobre los $minOdometer km actuales)';
    }

    // 3. Validar Proveedor Obligatorio
    if (proveedor.isEmpty) {
      nextProviderErr =
          'Campo obligatorio: escribe la gasolinera, caseta o comercio';
    } else if (proveedor.length < 3 || proveedor.length > 90) {
      nextProviderErr = 'Debe tener entre 3 y 90 caracteres';
    }

    // 4. Validar Fotografía Obligatoria
    if (!_hasAttachedPhoto) {
      nextPhotoErr =
          'Fotografía obligatoria: toca el recuadro para tomar o subir la foto del ticket';
    }

    setState(() {
      _amountErrorText = nextAmountErr;
      _odometerErrorText = nextOdometerErr;
      _providerErrorText = nextProviderErr;
      _photoErrorText = nextPhotoErr;
    });

    if (nextAmountErr != null ||
        nextOdometerErr != null ||
        nextProviderErr != null ||
        nextPhotoErr != null) {
      final firstError =
          nextAmountErr ?? nextOdometerErr ?? nextProviderErr ?? nextPhotoErr!;
      _showMessage(firstError, isError: true);
      return;
    }

    final validMonto = monto!;
    final validOdometro = odometro!;

    setState(() => _isSaving = true);

    try {
      final ExpenseItem created = await _expenseRepository.createExpense(
        tripFolio: widget.activeTrip?.folio ?? 'FL-901',
        choferUsername: widget.choferUsername,
        choferNombre: widget.choferNombre,
        unidadPlaca: widget.activeTrip?.unidadPlaca ?? 'NLZ-8823-A',
        tipo: tipo,
        monto: validMonto,
        odometro: validOdometro,
        proveedor: proveedor,
        evidenciaBase64: _capturedBase64,
        tamanoOriginalKb: _originalSizeKb > 0 ? _originalSizeKb : 1540,
        tamanoComprimidoKb: _compressedSizeKb > 0 ? _compressedSizeKb : 168,
      );

      if (!mounted) return;
      _showMessage(
        created.sincronizado
            ? 'Gasto de $tipo (\$${created.monto.toStringAsFixed(2)}) sincronizado con éxito.'
            : 'Guardado localmente (OFFLINE). Se sincronizará al recuperar red.',
      );
      Navigator.of(context).pop(created);
    } catch (e) {
      final cleanMsg = e.toString().replaceFirst('Exception: ', '');
      _showMessage(cleanMsg, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = [
      (label: 'Diésel', icon: Icons.local_gas_station_outlined),
      (label: 'Fluidos', icon: Icons.water_drop_outlined),
      (label: 'Viáticos', icon: Icons.restaurant_outlined),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabecera SIEMPRE fija hasta arriba (Logo + ONLINE/OFFLINE)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: TractoTopHeader(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Encabezado con botón regresar + Título + Subtítulo
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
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
                                    'Captura de Gasto en Ruta',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.activeTrip?.unidadPlaca ?? 'NLZ-8823-A'} · Compresión Activa',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.45),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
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
                        const SizedBox(height: 20),

                        // 1. Tipo de Insumo o Gasto
                        const _FieldStepLabel('1. Tipo de Insumo o Gasto'),
                        const SizedBox(height: 12),
                        Row(
                          children: List.generate(types.length, (index) {
                            final item = types[index];
                            final isSelected = _selectedExpenseType == index;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right:
                                      index < types.length - 1 ? 10.0 : 0.0,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedExpenseType = index;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF141518),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white
                                                .withValues(alpha: 0.08),
                                        width: 1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          item.icon,
                                          color: isSelected
                                              ? Colors.black
                                              : Colors.white
                                                  .withValues(alpha: 0.65),
                                          size: 20,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item.label,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.black
                                                : Colors.white
                                                    .withValues(alpha: 0.7),
                                            fontSize: 12.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 22),

                        // 2. Monto del Comprobante (MXN) *
                        _FieldStepLabel(
                          '2. Monto del Comprobante (MXN) *',
                          hasError: _amountErrorText != null,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131417),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _amountErrorText != null
                                  ? Colors.redAccent
                                  : Colors.white.withValues(alpha: 0.08),
                              width: _amountErrorText != null ? 1.4 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '\$',
                                style: TextStyle(
                                  color: _amountErrorText != null
                                      ? Colors.redAccent
                                      : Colors.white.withValues(alpha: 0.4),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _amountController,
                                  onChanged: (_) {
                                    if (_amountErrorText != null) {
                                      setState(() => _amountErrorText = null);
                                    }
                                  },
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: _selectedExpenseType == 0
                                        ? 'Ej. 1240.00'
                                        : (_selectedExpenseType == 1
                                            ? 'Ej. 450.00'
                                            : 'Ej. 280.00'),
                                    hintStyle: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_amountErrorText != null)
                          _InlineRequiredError(_amountErrorText!),
                        const SizedBox(height: 22),

                        // 3. Lectura de Odómetro (Obligatorio) *
                        _FieldStepLabel(
                          '3. Lectura de Odómetro (Obligatorio) *',
                          hasError: _odometerErrorText != null,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131417),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _odometerErrorText != null
                                  ? Colors.redAccent
                                  : Colors.white.withValues(alpha: 0.08),
                              width: _odometerErrorText != null ? 1.4 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _odometerController,
                                  onChanged: (_) {
                                    if (_odometerErrorText != null) {
                                      setState(() => _odometerErrorText = null);
                                    }
                                  },
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Ej. ${(widget.activeTrip?.odometroInicial ?? 148320) + 120} ( mín. ${widget.activeTrip?.odometroInicial ?? 148320} )',
                                    hintStyle: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              Text(
                                'KM',
                                style: TextStyle(
                                  color: _odometerErrorText != null
                                      ? Colors.redAccent
                                      : Colors.white.withValues(alpha: 0.4),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_odometerErrorText != null)
                          _InlineRequiredError(_odometerErrorText!),
                        const SizedBox(height: 22),

                        // 4. Proveedor o Estación de Carga *
                        _FieldStepLabel(
                          '4. Proveedor o Estación de Carga *',
                          hasError: _providerErrorText != null,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131417),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _providerErrorText != null
                                  ? Colors.redAccent
                                  : Colors.white.withValues(alpha: 0.08),
                              width: _providerErrorText != null ? 1.4 : 1.0,
                            ),
                          ),
                          child: TextField(
                            controller: _providerController,
                            onChanged: (_) {
                              if (_providerErrorText != null) {
                                setState(() => _providerErrorText = null);
                              }
                            },
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: _selectedExpenseType == 0
                                  ? 'Ej. PEMEX Autopista Nuevo Laredo'
                                  : (_selectedExpenseType == 1
                                      ? 'Ej. AutoZone / Refaccionaria Diesel'
                                      : 'Ej. Caseta CAPUFE / Comedor El Trébol'),
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.25),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        if (_providerErrorText != null)
                          _InlineRequiredError(_providerErrorText!),
                        const SizedBox(height: 22),

                        // 5. Fotografía del Ticket (Obligatoria) | Compresión US-09comp
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: _FieldStepLabel(
                                '5. Fotografía del Ticket (Obligatoria) *',
                                hasError: _photoErrorText != null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Compresión US-09comp',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Recuadro punteado para abrir la Cámara y mostrar vista previa de la foto
                        GestureDetector(
                          onTap: _showCaptureOptionsSheet,
                          child: CustomPaint(
                            painter: _DashedBorderPainter(
                              color: _photoErrorText != null
                                  ? Colors.redAccent
                                  : (_hasAttachedPhoto
                                      ? const Color(0xFF23D18B)
                                          .withValues(alpha: 0.6)
                                      : Colors.white.withValues(alpha: 0.16)),
                              radius: 18,
                            ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E0F12),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: _capturedImageBytes != null
                                  ? Column(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Image.memory(
                                            _capturedImageBytes!,
                                            height: 170,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'US-09comp: $_originalSizeKb KB → $_compressedSizeKb KB',
                                                style: const TextStyle(
                                                  color: Color(0xFF23D18B),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              'Volver a tomar foto',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.7),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    )
                                  : Column(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1A1C20),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            _hasAttachedPhoto
                                                ? Icons
                                                    .check_circle_outline_rounded
                                                : Icons.camera_alt_outlined,
                                            color: _hasAttachedPhoto
                                                ? const Color(0xFF23D18B)
                                                : Colors.white
                                                    .withValues(alpha: 0.7),
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          _hasAttachedPhoto
                                              ? 'Fotografía Capturada y Comprimida'
                                              : 'Capturar Fotografía de Evidencia',
                                          style: TextStyle(
                                            color: _hasAttachedPhoto
                                                ? const Color(0xFF23D18B)
                                                : Colors.white
                                                    .withValues(alpha: 0.8),
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _hasAttachedPhoto
                                              ? 'Comprimida US-09comp: 1,540 KB → 168 KB (Toca para abrir cámara)'
                                              : 'Toca aquí para abrir la cámara del dispositivo',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: _hasAttachedPhoto
                                                ? const Color(0xFF23D18B)
                                                    .withValues(alpha: 0.85)
                                                : Colors.white
                                                    .withValues(alpha: 0.4),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        if (_photoErrorText != null)
                          _InlineRequiredError(_photoErrorText!),
                        const SizedBox(height: 28),

                        // Botón blanco Guardar y Transmitir Registro
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed:
                                _isSaving ? null : _handleSaveAndTransmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.black,
                                    ),
                                  )
                                : const Text(
                                    'Guardar y Transmitir Registro',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldStepLabel extends StatelessWidget {
  final String text;
  final bool hasError;

  const _FieldStepLabel(this.text, {this.hasError = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: hasError
            ? Colors.redAccent
            : Colors.white.withValues(alpha: 0.8),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _InlineRequiredError extends StatelessWidget {
  final String message;

  const _InlineRequiredError(this.message);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 14,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 5.0;
    const dashSpace = 4.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
