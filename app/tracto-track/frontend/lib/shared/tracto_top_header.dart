import 'package:flutter/material.dart';
import '../core/network/offline_sync_service.dart';

/// Cabecera común fija en la parte superior de todas las pantallas:
/// - Muestra el logo de Tracto Track a la izquierda.
/// - Muestra el chip "• ONLINE" en verde o "• OFFLINE" en rojo cuando no hay conexión.
class TractoTopHeader extends StatefulWidget {
  const TractoTopHeader({super.key});

  @override
  State<TractoTopHeader> createState() => _TractoTopHeaderState();
}

class _TractoTopHeaderState extends State<TractoTopHeader> {
  final OfflineSyncService _syncService = OfflineSyncService.instance;

  @override
  void initState() {
    super.initState();
    _syncService.startBackgroundSyncMonitor();
  }

  @override
  void dispose() {
    _syncService.stopBackgroundSyncMonitor();
    super.dispose();
  }

  Future<void> _toggleConnectionMode() async {
    final nextOffline = !_syncService.isSimulatedOffline;
    await _syncService.toggleSimulatedOfflineMode(nextOffline);
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            nextOffline ? const Color(0xFF2B1216) : const Color(0xFF082218),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: nextOffline
                ? const Color(0xFFF25F5C).withValues(alpha: 0.45)
                : const Color(0xFF23D18B).withValues(alpha: 0.4),
          ),
        ),
        content: Row(
          children: [
            Icon(
              nextOffline
                  ? Icons.wifi_off_rounded
                  : Icons.cloud_done_outlined,
              color: nextOffline
                  ? const Color(0xFFF25F5C)
                  : const Color(0xFF23D18B),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                nextOffline
                    ? 'Sin conexión (OFFLINE): Los registros se guardarán localmente.'
                    : 'En línea (ONLINE): Sincronizando pendientes automáticamente...',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _syncService.isOnlineNotifier,
      builder: (context, isOnline, _) {
        // Verde cuando está ONLINE, Rojo cuando está OFFLINE
        final badgeBg = isOnline
            ? const Color(0xFF082218)
            : const Color(0xFF2B1216);
        final badgeBorder = isOnline
            ? const Color(0xFF199A68).withValues(alpha: 0.35)
            : const Color(0xFFF25F5C).withValues(alpha: 0.45);
        final badgeTextCol = isOnline
            ? const Color(0xFF23D18B)
            : const Color(0xFFFF5252);
        final statusLabel = isOnline ? 'ONLINE' : 'OFFLINE';

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Logo de Tracto Track en la esquina superior izquierda
            Image.asset(
              'logos/logo-completo-sin-fondo.png',
              height: 32,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'logos/logo-simple-sin-fondo.png',
                  height: 30,
                  fit: BoxFit.contain,
                );
              },
            ),

            // Indicador ONLINE (Verde) / OFFLINE (Rojo) en la esquina superior derecha
            GestureDetector(
              onTap: _toggleConnectionMode,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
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
                      size: 7,
                      color: badgeTextCol,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: badgeTextCol,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
