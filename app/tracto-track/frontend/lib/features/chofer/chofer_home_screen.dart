import 'package:flutter/material.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/tracto_top_header.dart';
import '../auth/login_screen.dart';
import 'chofer_mis_gastos_view.dart';
import 'chofer_ruta_view.dart';
import 'chofer_viajes_view.dart';

class ChoferHomeScreen extends StatefulWidget {
  final UserModel user;

  const ChoferHomeScreen({super.key, required this.user});

  @override
  State<ChoferHomeScreen> createState() => _ChoferHomeScreenState();
}

class _ChoferHomeScreenState extends State<ChoferHomeScreen> {
  int _selectedIndex = 0; // 0: Ruta, 1: Viajes, 2: Mis Gastos, 3: Mi Perfil

  Future<void> _handleLogout() async {
    await AuthRepository().logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _onNavTap(int index) {
    if (index == 3) {
      _showProfileSheet();
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111317),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.user.nombre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.user.roleLabel} • @${widget.user.username}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _handleLogout();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFF6B6B),
                      side: BorderSide(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'Cerrar Sesión',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Muestra exactamente el nombre del chofer que inició sesión.
    // Solo si fuera el texto viejo de prueba de chofer1 ("Carlos Ramírez (Operador Unidad #01)"),
    // muestra "Jorge González". Para cualquier otro chofer muestra su nombre real.
    final driverDisplayName = (widget.user.username == 'chofer1' &&
            widget.user.nombre.contains('Operador Unidad #01'))
        ? 'Jorge González'
        : (widget.user.nombre.isNotEmpty
            ? widget.user.nombre
            : widget.user.username);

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

                // Contenido alineado desde arriba según pestaña
                Expanded(
                  child: _buildCurrentTab(driverDisplayName),
                ),
              ],
            ),
          ),
        ),
      ),

      // Barra de navegación inferior (4 pestañas: Ruta | Viajes | Mis Gastos | Mi Perfil)
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A0B0E),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ChoferBottomNavItem(
                  icon: Icons.home_outlined,
                  label: 'Ruta',
                  isSelected: _selectedIndex == 0,
                  onTap: () => _onNavTap(0),
                ),
                _ChoferBottomNavItem(
                  icon: Icons.map_outlined,
                  label: 'Viajes',
                  isSelected: _selectedIndex == 1,
                  onTap: () => _onNavTap(1),
                ),
                _ChoferBottomNavItem(
                  icon: Icons.description_outlined,
                  label: 'Mis Gastos',
                  isSelected: _selectedIndex == 2,
                  onTap: () => _onNavTap(2),
                ),
                _ChoferBottomNavItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Mi Perfil',
                  isSelected: _selectedIndex == 3,
                  onTap: () => _onNavTap(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab(String driverDisplayName) {
    switch (_selectedIndex) {
      case 0:
        return ChoferRutaView(
          key: const ValueKey('chofer_ruta'),
          driverName: driverDisplayName,
          driverUsername: widget.user.username,
        );
      case 1:
        return ChoferViajesView(
          key: const ValueKey('chofer_viajes'),
          driverName: driverDisplayName,
          driverUsername: widget.user.username,
        );
      default:
        return ChoferMisGastosView(
          key: const ValueKey('chofer_mis_gastos'),
          driverName: driverDisplayName,
          driverUsername: widget.user.username,
        );
    }
  }
}

class _ChoferBottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoferBottomNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? Colors.white
        : Colors.white.withValues(alpha: 0.38);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: color,
                size: 21,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
