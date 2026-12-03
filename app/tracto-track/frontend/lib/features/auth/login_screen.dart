import 'package:flutter/material.dart';
import '../../core/constants/api_constants.dart';
import '../../data/repositories/auth_repository.dart';
import '../admin/admin_home_screen.dart';
import '../chofer/chofer_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthRepository _authRepository = AuthRepository();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            isError ? const Color(0xFF2B1216) : const Color(0xFF141926),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isError
                ? Colors.redAccent.withValues(alpha: 0.6)
                : const Color(0xFF2196F3).withValues(alpha: 0.4),
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: isError ? Colors.redAccent : const Color(0xFF1DE9B6),
              size: 20,
            ),
            const SizedBox(width: 12),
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

  // Control local de enfriamiento anti-fuerza bruta en el cliente
  int _clientFailedAttempts = 0;
  DateTime? _clientLockedUntil;
  String? _identifierErrorText;
  String? _passwordErrorText;

  Future<void> _handleLogin() async {
    // 1. Verificar si la interfaz está en enfriamiento por intentos fallidos repetidos
    if (_clientLockedUntil != null) {
      final remaining = _clientLockedUntil!.difference(DateTime.now()).inSeconds;
      if (remaining > 0) {
        _showMessage(
          'Por seguridad anti-fuerza bruta, espera $remaining segundos antes de intentar de nuevo.',
          isError: true,
        );
        return;
      } else {
        _clientLockedUntil = null;
        _clientFailedAttempts = 0;
      }
    }

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    String? nextIdErr;
    String? nextPassErr;

    // 2. Validación estricta contra campos vacíos y marcado de campos obligatorios
    if (identifier.isEmpty) {
      nextIdErr = 'Campo obligatorio: ingresa tu usuario o correo';
    } else if (identifier.length < 3 || identifier.length > 80) {
      nextIdErr = 'Debe tener entre 3 y 80 caracteres';
    } else if (RegExp(r'[\$\{\}<>;\"' "'" r'\\]').hasMatch(identifier)) {
      nextIdErr = 'Contiene caracteres no permitidos por seguridad';
    } else if (identifier.contains('@') &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(identifier)) {
      nextIdErr = 'Formato de correo inválido (ej. usuario@empresa.com)';
    }

    if (password.isEmpty) {
      nextPassErr = 'Campo obligatorio: ingresa tu contraseña';
    } else if (password.length < 4 || password.length > 100) {
      nextPassErr = 'La contraseña debe tener al menos 4 caracteres';
    }

    setState(() {
      _identifierErrorText = nextIdErr;
      _passwordErrorText = nextPassErr;
    });

    if (nextIdErr != null || nextPassErr != null) {
      _showMessage(
        nextIdErr ?? nextPassErr!,
        isError: true,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authResponse = await _authRepository.login(
        identifier: identifier,
        password: password,
        rememberMe: _rememberMe,
      );

      if (!mounted) return;

      _clientFailedAttempts = 0;
      _clientLockedUntil = null;
      final user = authResponse.user;

      // Redirigir según el rol verificado en el servidor:
      // 1) Dueño de la flotilla ('admin') -> AdminHomeScreen
      // 2) Chofer de la empresa ('chofer') -> ChoferHomeScreen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => user.isAdmin
              ? AdminHomeScreen(user: user)
              : ChoferHomeScreen(user: user),
        ),
      );
    } catch (e) {
      _clientFailedAttempts += 1;
      if (_clientFailedAttempts >= 5) {
        _clientLockedUntil = DateTime.now().add(const Duration(seconds: 60));
      }
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      _showMessage(cleanError, isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showServerConnectionSheet() {
    final ipCtrl = TextEditingController(text: ApiConstants.lanIpNotifier.value);
    ApiConnectionMode selectedMode = ApiConstants.connectionModeNotifier.value;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.settings_ethernet_rounded,
                        color: Color(0xFF2196F3),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Conexión al Servidor Backend',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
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
                  const SizedBox(height: 6),
                  Text(
                    'Elige cómo conectarte dependiendo de si pruebas en Emulador o en un Dispositivo Físico en la misma red Wi-Fi.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Opción 1: Emulador / Localhost
                  GestureDetector(
                    onTap: () {
                      setModalState(() {
                        selectedMode = ApiConnectionMode.emulatorOrLocal;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: selectedMode == ApiConnectionMode.emulatorOrLocal
                            ? const Color(0xFF152238)
                            : const Color(0xFF16181E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              selectedMode == ApiConnectionMode.emulatorOrLocal
                                  ? const Color(0xFF2196F3)
                                  : Colors.white.withValues(alpha: 0.08),
                          width: 1.3,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selectedMode == ApiConnectionMode.emulatorOrLocal
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selectedMode ==
                                    ApiConnectionMode.emulatorOrLocal
                                ? const Color(0xFF2196F3)
                                : Colors.white38,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Emulador Android / PC Local',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ApiConstants.emulatorOrLocalBaseUrl,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Opción 2: Dispositivo Físico en la misma red Wi-Fi
                  GestureDetector(
                    onTap: () {
                      setModalState(() {
                        selectedMode = ApiConnectionMode.physicalDeviceLan;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:
                            selectedMode == ApiConnectionMode.physicalDeviceLan
                                ? const Color(0xFF152238)
                                : const Color(0xFF16181E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selectedMode ==
                                  ApiConnectionMode.physicalDeviceLan
                              ? const Color(0xFF2196F3)
                              : Colors.white.withValues(alpha: 0.08),
                          width: 1.3,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selectedMode == ApiConnectionMode.physicalDeviceLan
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selectedMode ==
                                    ApiConnectionMode.physicalDeviceLan
                                ? const Color(0xFF2196F3)
                                : Colors.white38,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Dispositivo Físico (Misma red Wi-Fi)',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'http://${ipCtrl.text.trim()}:${ApiConstants.backendPort}/api',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (selectedMode == ApiConnectionMode.physicalDeviceLan) ...[
                    const SizedBox(height: 14),
                    Text(
                      'IPv4 Local de tu PC (Wi-Fi / LAN):',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ipCtrl,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setModalState(() {}),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: '192.168.0.102',
                        filled: true,
                        fillColor: const Color(0xFF181A1F),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2196F3),
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () async {
                        await ApiConstants.setConnectionConfig(
                          mode: selectedMode,
                          customLanIp: ipCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        setState(() {});
                        Navigator.of(ctx).pop();
                        _showMessage(
                          'Servidor activo: ${ApiConstants.baseUrl}',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Aplicar Modo de Conexión',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo de Tracto Track
                  Hero(
                    tag: 'tracto_logo',
                    child: Image.asset(
                      'logos/logo-completo-sin-fondo.png',
                      height: 85,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Título centrado
                  const Text(
                    'Iniciar Sesión',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Campo Usuario o Correo *
                  _RoundedPillTextField(
                    controller: _identifierController,
                    label: 'Usuario o Correo *',
                    hint: 'Ej. admin o chofer1',
                    errorText: _identifierErrorText,
                    onChanged: (_) {
                      if (_identifierErrorText != null) {
                        setState(() => _identifierErrorText = null);
                      }
                    },
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 22),

                  // Campo Contraseña *
                  _RoundedPillTextField(
                    controller: _passwordController,
                    label: 'Contraseña *',
                    hint: 'Ingresa tu contraseña',
                    errorText: _passwordErrorText,
                    onChanged: (_) {
                      if (_passwordErrorText != null) {
                        setState(() => _passwordErrorText = null);
                      }
                    },
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleLogin(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.black45,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Fila: Recuérdame + ¿Olvidaste tu contraseña? (Wrap responsivo anti-overflow)
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _rememberMe = !_rememberMe;
                            });
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: _rememberMe,
                                  onChanged: (val) {
                                    setState(() {
                                      _rememberMe = val ?? false;
                                    });
                                  },
                                  activeColor: Colors.transparent,
                                  checkColor: Colors.white,
                                  side: const BorderSide(
                                    color: Colors.white70,
                                    width: 1.4,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Recuérdame',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showMessage(
                            'Contacta al administrador de la flotilla para restablecer tu acceso.',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF2196F3),
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            '¿Olvidaste tu contraseña?',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Botón compacto blanco centrado
                  SizedBox(
                    width: 160,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white70,
                        foregroundColor: const Color(0xFF0A1128),
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF0A1128),
                              ),
                            )
                            : const Text(
                                'Entrar',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Selector discreto para cambiar entre Emulador y Dispositivo Físico (LAN)
                    ValueListenableBuilder<ApiConnectionMode>(
                      valueListenable: ApiConstants.connectionModeNotifier,
                      builder: (context, mode, _) {
                        return InkWell(
                          onTap: _showServerConnectionSheet,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF111318),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.1),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  mode == ApiConnectionMode.physicalDeviceLan
                                      ? Icons.phone_android_rounded
                                      : Icons.computer_rounded,
                                  color: const Color(0xFF64B5F6),
                                  size: 15,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Red: ${ApiConstants.currentModeShortLabel}',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.tune_rounded,
                                  color: Colors.white.withValues(alpha: 0.45),
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }
}

class _RoundedPillTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? errorText;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _RoundedPillTextField({
    required this.controller,
    required this.label,
    required this.hint,
    this.errorText,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6.0, bottom: 8.0),
          child: Text(
            label,
            style: TextStyle(
              color: hasError ? Colors.redAccent : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: const TextStyle(
            color: Color(0xFF1A1F2C),
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: const Color(0xFF1565C0),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Color(0xFF7D8597),
              fontSize: 14,
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: const Color(0xFFEDEFF2),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: hasError
                  ? const BorderSide(color: Colors.redAccent, width: 2)
                  : BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: hasError
                  ? const BorderSide(color: Colors.redAccent, width: 2)
                  : BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: BorderSide(
                color: hasError ? Colors.redAccent : const Color(0xFF2196F3),
                width: 2,
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 10),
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
                    errorText!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
