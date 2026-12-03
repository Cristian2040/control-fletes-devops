import 'package:flutter/material.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/tracto_top_header.dart';
import '../auth/login_screen.dart';
import 'admin_auditoria_view.dart';
import 'admin_catalogos_view.dart';
import 'admin_liquidacion_view.dart';
import 'admin_tablero_view.dart';
import 'admin_viajes_view.dart';

class AdminHomeScreen extends StatefulWidget {
  final UserModel user;

  const AdminHomeScreen({super.key, required this.user});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  Future<void> _handleLogout() async {
    await AuthRepository().logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _onNavTap(int index) {
    if (index == 5) {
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
    final companyName = (widget.user.empresa.isEmpty ||
            widget.user.empresa == 'Tracto Track Logistics' ||
            widget.user.empresa == 'Tracto Track Flotilla Principal')
        ? 'Transportes Flores S.A.'
        : widget.user.empresa;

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

                // Contenido alineado arriba (sin comprimirse al centro)
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: _buildCurrentTabView(companyName),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Barra de navegación inferior (6 pestañas)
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
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _BottomNavItem(
                  icon: Icons.home_outlined,
                  label: 'Tablero',
                  isSelected: _selectedIndex == 0,
                  onTap: () => _onNavTap(0),
                ),
                _BottomNavItem(
                  icon: Icons.map_outlined,
                  label: 'Viajes',
                  isSelected: _selectedIndex == 1,
                  onTap: () => _onNavTap(1),
                ),
                _BottomNavItem(
                  icon: Icons.grid_view_rounded,
                  label: 'Catálogos',
                  isSelected: _selectedIndex == 2,
                  onTap: () => _onNavTap(2),
                ),
                _BottomNavItem(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Auditoría',
                  isSelected: _selectedIndex == 3,
                  onTap: () => _onNavTap(3),
                ),
                _BottomNavItem(
                  icon: Icons.calculate_outlined,
                  label: 'Liquidación',
                  isSelected: _selectedIndex == 4,
                  onTap: () => _onNavTap(4),
                ),
                _BottomNavItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Perfil',
                  isSelected: _selectedIndex == 5,
                  onTap: () => _onNavTap(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTabView(String companyName) {
    switch (_selectedIndex) {
      case 0:
        return AdminTableroView(
          key: const ValueKey('tab_0'),
          companyName: companyName,
          onNavigateToTab: _onNavTap,
        );
      case 1:
        return const AdminViajesView(key: ValueKey('tab_1'));
      case 2:
        return const AdminCatalogosView(key: ValueKey('tab_2'));
      case 3:
        return AdminAuditoriaView(
          key: const ValueKey('tab_3'),
          onBackToTablero: () => _onNavTap(0),
        );
      case 4:
        return const AdminLiquidacionView(key: ValueKey('tab_4'));
      default:
        return AdminTableroView(
          key: const ValueKey('tab_default'),
          companyName: companyName,
          onNavigateToTab: _onNavTap,
        );
    }
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomNavItem({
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
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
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
                    fontSize: 10,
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
