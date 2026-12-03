import 'package:flutter/material.dart';

class AdminTableroView extends StatelessWidget {
  final String companyName;
  final ValueChanged<int> onNavigateToTab;

  const AdminTableroView({
    super.key,
    required this.companyName,
    required this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado: PANEL DE CONTROL + Nombre de empresa + Chip Base Monterrey
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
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
                    companyName,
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
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF141518),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              child: Text(
                'Base Monterrey',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 3 Tarjetas de KPIs: Viajes Activos | Tickets Auditoría | Unidades Flota
        const Row(
          children: [
            Expanded(
              child: _KpiStatCard(
                label: 'Viajes Activos',
                value: '2',
                isHighlightedAmber: false,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _KpiStatCard(
                label: 'Tickets Auditoría',
                value: '2',
                isHighlightedAmber: true,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _KpiStatCard(
                label: 'Unidades Flota',
                value: '4',
                isHighlightedAmber: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Divider(
          color: Colors.white.withValues(alpha: 0.07),
          height: 1,
        ),
        const SizedBox(height: 22),

        Text(
          'MÓDULOS DEL SISTEMA',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 14),

        // Tarjeta 1: Asignar Nuevo Viaje (RF-05) -> Pestaña Viajes (1)
        _SystemModuleCard(
          title: 'Asignar Nuevo Viaje (RF-05)',
          subtitle: 'Cliente, tarifa pactada y anticipo',
          subtitleColor: Colors.white.withValues(alpha: 0.45),
          iconContainerColor: Colors.white,
          iconWidget: const Icon(
            Icons.add_rounded,
            color: Colors.black,
            size: 26,
          ),
          onTap: () => onNavigateToTab(1),
        ),
        const SizedBox(height: 12),

        // Tarjeta 2: Auditoría en Ruta (RF-06) -> Pestaña Auditoría (3)
        _SystemModuleCard(
          title: 'Auditoría en Ruta (RF-06)',
          subtitle: '2 comprobantes por validar',
          subtitleColor: const Color(0xFFD99B26),
          iconContainerColor: const Color(0xFF1D1B1A),
          iconWidget: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFE5A93B),
                width: 1.7,
              ),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Color(0xFFE5A93B),
              size: 14,
            ),
          ),
          onTap: () => onNavigateToTab(3),
        ),
        const SizedBox(height: 12),

        // Tarjeta 3: Motor de Liquidaciones (US-13) -> Pestaña Liquidación (4)
        _SystemModuleCard(
          title: 'Motor de Liquidaciones (US-13)',
          subtitle: 'Balance flete menos anticipos y gastos',
          subtitleColor: Colors.white.withValues(alpha: 0.45),
          iconContainerColor: const Color(0xFF181D1C),
          iconWidget: const Icon(
            Icons.calculate_outlined,
            color: Color(0xFF23D18B),
            size: 22,
          ),
          onTap: () => onNavigateToTab(4),
        ),
      ],
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlightedAmber;

  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.isHighlightedAmber,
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: backgroundColor,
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
    );
  }
}

class _SystemModuleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final Color iconContainerColor;
  final Widget iconWidget;
  final VoidCallback onTap;

  const _SystemModuleCard({
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
    required this.iconContainerColor,
    required this.iconWidget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF121316),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconContainerColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: iconWidget,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
