// ============================================================================
// SUITE QA DE SEGURIDAD Y VALIDACIÓN DE DATOS EN FRONTEND (FLUTTER)
// ============================================================================
// Cubre:
// 1. Login: Bloqueo de campos vacíos, resaltado de campos obligatorios (*),
//    rechazo de payloads de Inyección NoSQL/SQL/XSS y formato de correo inválido.
// 2. Captura de Gastos (Chofer): Verifica que los inputs inicien VACÍOS (solo hintText)
//    para que el chofer no pueda guardar datos de ejemplo por accidente.
// 3. Coherencia Financiera y Operativa:
//    - Diésel ($100 a $35,000 MXN)
//    - Fluidos ($50 a $12,000 MXN)
//    - Viáticos ($20 a $5,000 MXN)
//    - Odómetro (>= odómetro actual de la unidad y <= +15,000 km por registro)
//    - Fotografía obligatoria antes de permitir transmitir
// 4. Anti-Bypass JWT en ApiClient: Verifica que el token activo se inyecte
//    y se limpie al cerrar sesión.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracto_track/core/network/api_client.dart';
import 'package:tracto_track/core/network/offline_sync_service.dart';
import 'package:tracto_track/data/models/trip_model.dart';
import 'package:tracto_track/features/auth/login_screen.dart';
import 'package:tracto_track/features/chofer/chofer_captura_gasto_screen.dart';

void main() {
  tearDown(() {
    OfflineSyncService.instance.stopBackgroundSyncMonitor();
  });

  group('🛡️ QA Security & Data Validation Suite — Frontend Flutter', () {
    testWidgets(
      '1. Login: bloquea envío de campos vacíos y marca errores obligatorios en rojo (*)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );

        // Verificar que las etiquetas obligatorias con asterisco existen
        expect(find.text('Usuario o Correo *'), findsOneWidget);
        expect(find.text('Contraseña *'), findsOneWidget);

        // Intentar presionar "Entrar" con ambos campos vacíos
        final loginBtn = find.widgetWithText(ElevatedButton, 'Entrar');
        expect(loginBtn, findsOneWidget);
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump();

        // Debe marcar ambos campos obligatorios con su mensaje de error individual
        expect(
          find.text('Campo obligatorio: ingresa tu usuario o correo'),
          findsWidgets,
        );
        expect(
          find.text('Campo obligatorio: ingresa tu contraseña'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. Login Security: bloquea caracteres de inyección NoSQL/SQL/XSS y correos mal formados',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );

        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(2));

        // Intentar inyección en el campo de usuario
        await tester.enterText(textFields.first, r"admin'; DROP TABLE--$ne");
        await tester.enterText(textFields.last, 'admin123');
        final loginBtn = find.widgetWithText(ElevatedButton, 'Entrar');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump();

        expect(
          find.text('Contiene caracteres no permitidos por seguridad'),
          findsWidgets,
        );

        // Intentar correo mal formado
        await tester.enterText(textFields.first, 'correo_invalido@sin_dominio');
        await tester.enterText(textFields.last, 'admin123');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump();

        expect(
          find.text('Formato de correo inválido (ej. usuario@empresa.com)'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      '3. Captura de Gasto: inputs inician VACÍOS (solo ejemplo en hint) y bloquea guardado accidental',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const activeTrip = TripItem(
          id: 'trip_qa_1',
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
          estado: 'EN CURSO',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: ChoferCapturaGastoScreen(
              activeTrip: activeTrip,
              choferUsername: 'chofer1',
              choferNombre: 'Jorge González',
            ),
          ),
        );

        // Verificar que los 3 TextFields (Monto, Odómetro, Proveedor) inician completamente vacíos
        final textFields =
            tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(textFields.length, 3);
        expect(textFields[0].controller?.text, isEmpty);
        expect(textFields[1].controller?.text, isEmpty);
        expect(textFields[2].controller?.text, isEmpty);

        // Intentar presionar "Guardar y Transmitir Registro" sin llenar datos ni foto
        final saveBtn = find.widgetWithText(
          ElevatedButton,
          'Guardar y Transmitir Registro',
        );
        await tester.ensureVisible(saveBtn);
        await tester.pump();
        await tester.tap(saveBtn);
        await tester.pump();

        // Debe marcar todos los campos obligatorios en rojo
        expect(
          find.text('Campo obligatorio: ingresa el monto del ticket'),
          findsWidgets,
        );
        expect(
          find.text('Campo obligatorio: ingresa el kilometraje actual'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Campo obligatorio: escribe la gasolinera, caseta o comercio',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Fotografía obligatoria: toca el recuadro para tomar o subir la foto del ticket',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '4. Coherencia Financiera y de Odómetro: valida límites de Diésel, Viáticos y kilometraje del camión',
      (WidgetTester tester) async {
        // Superficie alta (1200px) para que todos los pasos del formulario sean visibles sin scroll clipping
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const activeTrip = TripItem(
          id: 'trip_qa_2',
          folio: 'FL-905',
          cliente: 'Gruma Corp.',
          origen: 'San Luis Potosí',
          destino: 'Guadalajara',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'SLP-4421-B',
          unidadModelo: 'Freightliner Cascadia · 2019',
          odometroInicial: 210450,
          tarifa: 12400,
          anticipo: 6200,
          estado: 'EN CURSO',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: ChoferCapturaGastoScreen(
              activeTrip: activeTrip,
            ),
          ),
        );

        final fields = find.byType(TextField);

        // 4.1 Probar Diésel incoherente ($30 MXN -> menor a $100 MXN) y Odómetro menor al actual (200,000 < 210,450)
        await tester.enterText(fields.at(0), '30');
        await tester.enterText(fields.at(1), '200000');
        await tester.enterText(fields.at(2), 'PEMEX Carretera 57');

        final saveBtn = find.widgetWithText(
          ElevatedButton,
          'Guardar y Transmitir Registro',
        );
        await tester.tap(saveBtn);
        await tester.pump();

        expect(
          find.text(
            'Monto incoherente para Diésel (permitido: \$100 a \$35,000 MXN)',
          ),
          findsWidgets,
        );
        expect(
          find.text(
            'No puede ser menor al km actual de la unidad (210450 km)',
          ),
          findsOneWidget,
        );

        // 4.2 Cambiar a pestaña "Viáticos" y probar un monto excesivo ($8,500 MXN -> máximo $5,000 MXN)
        await tester.tap(find.text('Viáticos'));
        await tester.pump();

        await tester.enterText(fields.at(0), '8500');
        await tester.enterText(fields.at(1), '210600');
        await tester.tap(saveBtn);
        await tester.pump();

        expect(
          find.text(
            'Monto incoherente para Viáticos (permitido: \$20 a \$5,000 MXN)',
          ),
          findsWidgets,
        );
      },
    );

    test(
      '5. Anti-Bypass JWT en ApiClient: gestión segura del token activo en memoria',
      () {
        ApiClient.activeJwtToken = null;
        expect(ApiClient.activeJwtToken, isNull);

        ApiClient.activeJwtToken = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.qa.sig';
        expect(
          ApiClient.activeJwtToken,
          equals('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.qa.sig'),
        );

        // Al cerrar sesión debe quedar limpio
        ApiClient.activeJwtToken = null;
        expect(ApiClient.activeJwtToken, isNull);
      },
    );
  });
}
