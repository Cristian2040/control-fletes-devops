// ============================================================================
// SUITE QA DE INTEGRACIÓN Y FLUJOS E2E — FRONTEND FLUTTER (TRACTO TRACK)
// ============================================================================
// Cubre:
// 1. Flujo E2E Dueño de Flotilla (Admin):
//    - Apertura del modal "Asignar Nuevo Viaje (RF-05)", verificación de que los campos
//      obligatorios inician vacíos con ejemplo y que al elegir una Tarifa de Catálogo
//      se autocompletan con exactitud Origen, Destino, Tarifa Pactada y Anticipo.
//    - Apertura de "Catálogos -> Camiones / Tarifas -> + Alta" con botón de selección en mapa
//      y validación de campos obligatorios marcados en rojo (*).
// 2. Integración Offline-First & GPS Filtering:
//    - Cola local de gastos en Modo Avión (`OfflineSyncService`) con bandera `sincronizado: false`.
//    - Filtro de coordenadas falsas del emulador de Android (Mountain View, California) en
//      `FreeMapWeatherService.isValidDriverGpsForRoute`.
// 3. Cabecera Reactiva ONLINE / OFFLINE y Modelos RBAC.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tracto_track/core/network/free_map_weather_service.dart';
import 'package:tracto_track/core/network/offline_sync_service.dart';
import 'package:tracto_track/data/models/user_model.dart';
import 'package:tracto_track/features/admin/admin_catalogos_view.dart';
import 'package:tracto_track/features/admin/admin_liquidacion_view.dart';
import 'package:tracto_track/features/admin/admin_tablero_view.dart';
import 'package:tracto_track/features/admin/admin_viajes_view.dart';
import 'package:tracto_track/shared/tracto_top_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    OfflineSyncService.instance.stopBackgroundSyncMonitor();
  });

  group('🔄 QA Integration & E2E Workflows — Frontend Flutter', () {
    testWidgets(
      '1. E2E Admin Viajes (RF-05): validación de campos obligatorios (*) y autocompletado exacto al seleccionar Tarifa',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminViajesView(),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 300));

        // Abrir el modal "+ Asignar"
        final assignBtn = find.text('Asignar');
        expect(assignBtn, findsOneWidget);
        await tester.tap(assignBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Asignar Nuevo Viaje (RF-05)'), findsOneWidget);

        // Intentar despachar sin haber elegido tarifa (los campos inician vacíos con ejemplo)
        final confirmBtn = find.widgetWithText(
          ElevatedButton,
          'Confirmar y Despachar Viaje',
        );
        await tester.tap(confirmBtn);
        await tester.pump();

        // Debe mostrar los indicadores "Campo obligatorio *" en rojo
        expect(find.text('Campo obligatorio *'), findsWidgets);

        // Ahora seleccionar una Tarifa del dropdown "Ruta / Tarifa de Catálogo (Autocompletar) *"
        final rateDropdown = find.text(
          'Selecciona una ruta o tarifa para autocompletar...',
        );
        expect(rateDropdown, findsOneWidget);
        await tester.tap(rateDropdown);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Elegir "Nuevo Laredo → CDMX Centro ($18500)"
        final rateOption =
            find.textContaining('Nuevo Laredo → CDMX Centro').last;
        await tester.tap(rateOption);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Verificar que Origen, Destino, Tarifa (18500) y Anticipo (9250) se rellenaron automáticamente
        expect(find.text('Nuevo Laredo'), findsWidgets);
        expect(find.text('CDMX Centro'), findsWidgets);
        expect(find.text('18500'), findsOneWidget);
        expect(find.text('9250'), findsOneWidget);
      },
    );

    testWidgets(
      '2. E2E Admin Catálogos: alta de Camión y alta de Tarifa con botón de Mapa y campos obligatorios (*)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminCatalogosView(),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 300));

        // 2.1 Abrir modal "+ Alta" en la pestaña Camiones
        await tester.tap(find.text('Alta'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Alta de Camión / Unidad'), findsOneWidget);

        // Intentar guardar camión con campos vacíos -> debe marcar "Campo obligatorio *"
        await tester.tap(find.widgetWithText(ElevatedButton, 'Guardar Camión'));
        await tester.pump();
        expect(find.text('Campo obligatorio *'), findsNWidgets(4));

        // Cerrar modal de camión
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // 2.2 Cambiar a la sub-pestaña "Tarifas" y abrir "+ Alta"
        await tester.tap(find.text('Tarifas'));
        await tester.pump();

        await tester.tap(find.text('Alta'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Alta de Tarifa de Ruta'), findsOneWidget);
        expect(
          find.text('Seleccionar Origen y Destino en el Mapa'),
          findsOneWidget,
        );

        // Intentar guardar tarifa vacía -> debe marcar los 3 campos obligatorios (Origen, Destino, Tarifa)
        final saveRateBtn =
            find.widgetWithText(ElevatedButton, 'Guardar Tarifa');
        await tester.tap(saveRateBtn);
        await tester.pump();
        expect(find.text('Campo obligatorio *'), findsNWidgets(3));
      },
    );

    test(
      '3. Integración Offline-First (Sprint 4 & 5): encolado local sin red con bandera PENDIENTE SYNC',
      () async {
        await OfflineSyncService.instance.toggleSimulatedOfflineMode(true);
        expect(OfflineSyncService.instance.isSimulatedOffline, isTrue);
        expect(OfflineSyncService.instance.isOnlineNotifier.value, isFalse);

        final offlineItem =
            await OfflineSyncService.instance.enqueueOfflineExpense(
          tripFolio: 'FL-901',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'NLZ-8823-A',
          tipo: 'Diésel',
          monto: 4850.00,
          odometro: 148900,
          proveedor: 'PEMEX Autopista Monterrey',
          evidenciaBase64: 'COMPRESSED_OFFLINE_US09',
          tamanoOriginalKb: 1620,
          tamanoComprimidoKb: 174,
        );

        expect(offlineItem.sincronizado, isFalse);
        expect(offlineItem.tripFolio, equals('FL-901'));
        expect(offlineItem.monto, equals(4850.00));

        final driverPending = await OfflineSyncService.instance
            .getPendingExpensesForDriver('chofer1');
        expect(driverPending.isNotEmpty, isTrue);
        expect(driverPending.first.sincronizado, isFalse);
      },
    );

    test(
      '4. Integración GPS & Ruteo: filtra ubicación falsa de California del Emulador Android y acepta GPS real en México',
      () {
        const slpOrigin = LatLng(22.1565, -100.9855); // San Luis Potosí
        const californiaEmulatorGps =
            LatLng(37.4219983, -122.084); // Googleplex Mountain View, CA
        const matehualaRealGps =
            LatLng(23.6517, -100.6444); // Carretera 57 en México

        // El GPS falso del emulador en California debe ser descartado para no trazar 3,085 km desde EE.UU.
        expect(
          FreeMapWeatherService.isValidDriverGpsForRoute(
            californiaEmulatorGps,
            slpOrigin,
          ),
          isFalse,
        );

        // Una coordenada real en carretera mexicana debe ser aceptada
        expect(
          FreeMapWeatherService.isValidDriverGpsForRoute(
            matehualaRealGps,
            slpOrigin,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      '5. Cabecera Global TractoTopHeader: muestra logo e indicador ONLINE / OFFLINE reactivo',
      (WidgetTester tester) async {
        OfflineSyncService.instance.isOnlineNotifier.value = true;

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: TractoTopHeader(),
            ),
          ),
        );

        expect(find.text('ONLINE'), findsOneWidget);

        // Simular caída de red -> debe cambiar a OFFLINE en rojo automáticamente
        OfflineSyncService.instance.isOnlineNotifier.value = false;
        await tester.pump();

        expect(find.text('OFFLINE'), findsOneWidget);

        // Restaurar estado online
        OfflineSyncService.instance.isOnlineNotifier.value = true;
      },
    );

    test(
      '6. Modelos de Usuario y Roles (RBAC Frontend): serialización y verificación de permisos Admin vs Chofer',
      () {
        final adminJson = {
          'id': '674000000000000000000001',
          'username': 'admin',
          'email': 'admin@tractotrack.com',
          'nombre': 'Dueño de Flotilla',
          'role': 'admin',
          'roleLabel': 'Dueño de Flotilla',
          'empresa': 'Transportes Flores S.A.',
        };

        final user = UserModel.fromJson(adminJson);
        expect(user.isAdmin, isTrue);
        expect(user.isChofer, isFalse);
        expect(user.toJson()['role'], equals('admin'));
      },
    );

    testWidgets(
      '7. E2E Sprint 10 (S10-01 y S10-02): Motor de Liquidaciones (US-13) y Reporte Consolidado por Chofer y Camión',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminLiquidacionView(),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 300));

        // Verificar cabecera US-13 y cálculo automático ($9,250 anticipo - $380 gastos aprobados = $8,870.00 MXN)
        expect(find.text('Liquidación Automatizada (US-13)'), findsOneWidget);
        expect(find.text('-\$380.00 MXN'), findsOneWidget);
        expect(find.text('\$8870.00 MXN'), findsOneWidget);

        // Abrir Reporte Consolidado de Flotilla (S10-02)
        await tester.tap(find.text('Reporte'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Reporte Consolidado de Flotilla'), findsOneWidget);
        expect(find.text('Por Chofer'), findsOneWidget);
        expect(find.text('Por Camión'), findsOneWidget);
        expect(find.text('Por Flete'), findsOneWidget);

        // Cambiar a la pestaña "Por Camión" y verificar el consolidado por unidad
        await tester.tap(find.text('Por Camión'));
        await tester.pump();
        expect(find.textContaining('CONSOLIDADO POR CAMIÓN'), findsOneWidget);
        expect(find.textContaining('NLZ-8823-A'), findsWidgets);
      },
    );

    testWidgets(
      '8. Tablero Admin (A-02): muestra datos reales y sección VIAJES ACTIVOS sin Base Monterrey ni Módulos del Sistema',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminTableroView(
                  companyName: 'Transportes Flores S.A.',
                  onNavigateToTab: (_) {},
                ),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('PANEL DE CONTROL (RNF-01)'), findsOneWidget);
        expect(find.text('VIAJES ACTIVOS'), findsOneWidget);
        expect(find.text('Base Monterrey'), findsNothing);
        expect(find.text('MÓDULOS DEL SISTEMA'), findsNothing);
      },
    );
  });
}
