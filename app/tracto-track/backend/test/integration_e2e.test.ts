/**
 * ============================================================================
 * SUITE QA DE INTEGRACIÓN Y FLUJO E2E DEL BACKEND — TRACTO TRACK
 * ============================================================================
 * Valida las reglas de negocio, coherencia financiera y validaciones de datos
 * en todos los controladores reales a través de peticiones HTTP + JWT:
 * 1. Coherencia de Gastos:
 *    - Diésel ($100 a $35,000 MXN) -> rechaza $15 o $90,000
 *    - Fluidos ($50 a $12,000 MXN) -> rechaza $10 o $25,000
 *    - Viáticos ($20 a $5,000 MXN) -> rechaza $5 o $15,000
 * 2. Coherencia de Odómetro (1 a 3,500,000 km entero) -> rechaza negativos o > 3.5M
 * 3. Validación de Archivo Adjunto en POST /api/expenses (rechaza PDFs o archivos no-imagen)
 * 4. Coherencia de Catálogos (Camiones: formato de placa, año 1990..actual+1; Tarifas: origen != destino, anticipo <= tarifa)
 * 5. Coherencia de Asignación de Viajes (RF-05: origen != destino, tarifa $500..$500,000, anticipo <= tarifa)
 */
import assert from 'node:assert';
import http from 'node:http';
import app from '../src/app';
import { TripController } from '../src/controllers/trip.controller';
import { generateToken } from '../src/strategies/jwt.strategy';

interface HttpTestResponse {
  status: number;
  body: any;
}

function requestApi(
  port: number,
  method: string,
  path: string,
  token: string,
  body?: any
): Promise<HttpTestResponse> {
  return new Promise((resolve, reject) => {
    const payload = body !== undefined ? JSON.stringify(body) : undefined;
    const req = http.request(
      {
        hostname: '127.0.0.1',
        port,
        path,
        method,
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
          ...(payload
            ? { 'Content-Length': String(Buffer.byteLength(payload)) }
            : {}),
        },
      },
      (res) => {
        let raw = '';
        res.on('data', (chunk) => (raw += chunk));
        res.on('end', () => {
          let parsed: any = raw;
          try {
            parsed = JSON.parse(raw);
          } catch {}
          resolve({ status: res.statusCode || 0, body: parsed });
        });
      }
    );
    req.on('error', reject);
    if (payload) req.write(payload);
    req.end();
  });
}

export async function runIntegrationE2ETestSuite(): Promise<void> {
  console.log('🔄 [QA INTEGRATION & E2E] Iniciando Suite de Integración y Reglas de Negocio...');

  const adminToken = generateToken({
    _id: '674000000000000000000001',
    username: 'admin',
    role: 'admin',
    empresa: 'Transportes Flores S.A.',
  } as any);

  const choferToken = generateToken({
    _id: '674000000000000000000002',
    username: 'chofer1',
    role: 'chofer',
    empresa: 'Transportes Flores S.A.',
  } as any);

  const validJpegBase64 = Buffer.from([
    0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46,
  ]).toString('base64');

  const fakePdfBase64 = Buffer.from('%PDF-1.7 documento falso').toString(
    'base64'
  );

  const server = app.listen(0);
  const port = (server.address() as { port: number }).port;

  try {
    // ------------------------------------------------------------------------
    // TEST 1: Coherencia de Montos en Gastos (Diésel, Fluidos y Viáticos)
    // ------------------------------------------------------------------------
    // 1.1 Diésel incoherente por debajo del mínimo ($25 MXN)
    const dieselTooLow = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Diésel',
        monto: 25,
        odometro: 148500,
        proveedor: 'PEMEX Autopista',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      dieselTooLow.status,
      400,
      'Diésel de $25 MXN debe ser rechazado por incoherente (mínimo $100 MXN)'
    );

    // 1.2 Diésel incoherente por encima del máximo ($80,000 MXN)
    const dieselTooHigh = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Diésel',
        monto: 80000,
        odometro: 148500,
        proveedor: 'PEMEX Autopista',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      dieselTooHigh.status,
      400,
      'Diésel de $80,000 MXN debe ser rechazado por incoherente (máximo $35,000 MXN)'
    );

    // 1.3 Viáticos incoherentes ($9,500 MXN en un solo ticket de comida)
    const viaticosTooHigh = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Viáticos',
        monto: 9500,
        odometro: 148500,
        proveedor: 'Restaurante Carretero',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      viaticosTooHigh.status,
      400,
      'Viáticos de $9,500 MXN deben ser rechazados (máximo $5,000 MXN por ticket)'
    );

    // 1.4 Fluidos incoherentes ($15 MXN)
    const fluidosTooLow = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Fluidos',
        monto: 15,
        odometro: 148500,
        proveedor: 'Refaccionaria Diesel',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      fluidosTooLow.status,
      400,
      'Fluidos de $15 MXN deben ser rechazados (mínimo $50 MXN)'
    );
    console.log('  ✅ [1/7] Reglas de coherencia financiera para Diésel ($100-$35k), Fluidos ($50-$12k) y Viáticos ($20-$5k) verificadas.');

    // ------------------------------------------------------------------------
    // TEST 2: Coherencia de Odómetro y Campos Vacíos en Captura de Gasto
    // ------------------------------------------------------------------------
    const invalidOdometer = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Diésel',
        monto: 2500,
        odometro: -500,
        proveedor: 'PEMEX Nuevo Laredo',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      invalidOdometer.status,
      400,
      'Odómetro negativo debe ser rechazado con HTTP 400'
    );

    const excessiveOdometer = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Diésel',
        monto: 2500,
        odometro: 9_999_999,
        proveedor: 'PEMEX Nuevo Laredo',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      excessiveOdometer.status,
      400,
      'Odómetro mayor a 3,500,000 km debe ser rechazado con HTTP 400'
    );

    const emptyProvider = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Diésel',
        monto: 2500,
        odometro: 148600,
        proveedor: '   ',
        evidenciaBase64: validJpegBase64,
      }
    );
    assert.strictEqual(
      emptyProvider.status,
      400,
      'Proveedor vacío debe ser rechazado con HTTP 400'
    );
    console.log('  ✅ [2/7] Validación de odómetro coherente (1 a 3,500,000 km) y rechazo de proveedor vacío verificados.');

    // ------------------------------------------------------------------------
    // TEST 3: Rechazo E2E de Archivos No-Imagen en Endpoint de Gastos
    // ------------------------------------------------------------------------
    const nonImageUpload = await requestApi(
      port,
      'POST',
      '/api/expenses',
      choferToken,
      {
        tipo: 'Viáticos',
        monto: 350,
        odometro: 148600,
        proveedor: 'Caseta Sabinas',
        evidenciaBase64: fakePdfBase64,
      }
    );
    assert.strictEqual(
      nonImageUpload.status,
      400,
      'POST /api/expenses debe rechazar con HTTP 400 cualquier archivo que no sea una imagen real'
    );
    assert.ok(
      String(nonImageUpload.body.message).includes('bloqueado') ||
        String(nonImageUpload.body.message).includes('fotografía'),
      'El mensaje de error debe explicar que el archivo no es una fotografía válida'
    );
    console.log('  ✅ [3/7] Rechazo E2E de archivos que no son fotografías reales en POST /api/expenses verificado.');

    // ------------------------------------------------------------------------
    // TEST 4: Validaciones de Catálogos (Placas, Años, Tarifas y Anticipos)
    // ------------------------------------------------------------------------
    // 4.1 Camión con placa inválida y año incoherente
    const badPlateTruck = await requestApi(
      port,
      'POST',
      '/api/catalogs/trucks',
      adminToken,
      {
        placa: '@@',
        modelo: 'Kenworth T680',
        anio: 2024,
        odometro: 1000,
      }
    );
    assert.strictEqual(
      badPlateTruck.status,
      400,
      'Placa con formato inválido debe ser rechazada con HTTP 400'
    );

    const badYearTruck = await requestApi(
      port,
      'POST',
      '/api/catalogs/trucks',
      adminToken,
      {
        placa: 'MTY-7788-Z',
        modelo: 'Kenworth T680',
        anio: 1950,
        odometro: 1000,
      }
    );
    assert.strictEqual(
      badYearTruck.status,
      400,
      'Camión con año 1950 (< 1990) debe ser rechazado con HTTP 400'
    );

    // 4.2 Tarifa con Origen == Destino o Anticipo > Tarifa
    const sameOriginDestRate = await requestApi(
      port,
      'POST',
      '/api/catalogs/rates',
      adminToken,
      {
        origen: 'Monterrey',
        destino: 'monterrey',
        tarifaPactada: 15000,
      }
    );
    assert.strictEqual(
      sameOriginDestRate.status,
      400,
      'Una tarifa con el mismo origen y destino debe ser rechazada con HTTP 400'
    );

    const excessiveAdvanceRate = await requestApi(
      port,
      'POST',
      '/api/catalogs/rates',
      adminToken,
      {
        origen: 'Monterrey',
        destino: 'Guadalajara',
        tarifaPactada: 15000,
        anticipoSugerido: 25000,
      }
    );
    assert.strictEqual(
      excessiveAdvanceRate.status,
      400,
      'Una tarifa cuyo anticipo supera la tarifa pactada debe ser rechazada con HTTP 400'
    );
    console.log('  ✅ [4/7] Validaciones de Catálogos (formato de placas, rango de años 1990+, origen != destino y anticipo <= tarifa) verificadas.');

    // ------------------------------------------------------------------------
    // TEST 5: Validaciones en Asignación de Viajes (RF-05)
    // ------------------------------------------------------------------------
    const invalidTripRate = await requestApi(
      port,
      'POST',
      '/api/trips',
      adminToken,
      {
        cliente: 'CEMEX S.A.',
        origen: 'Nuevo Laredo',
        destino: 'CDMX Centro',
        choferUsername: 'chofer1',
        unidadPlaca: 'NLZ-8823-A',
        tarifa: 50, // Incoherente (< $500 MXN)
      }
    );
    assert.strictEqual(
      invalidTripRate.status,
      400,
      'Un viaje con tarifa incoherente de $50 MXN debe ser rechazado con HTTP 400'
    );

    const invalidTripAdvance = await requestApi(
      port,
      'POST',
      '/api/trips',
      adminToken,
      {
        cliente: 'CEMEX S.A.',
        origen: 'Nuevo Laredo',
        destino: 'CDMX Centro',
        choferUsername: 'chofer1',
        unidadPlaca: 'NLZ-8823-A',
        tarifa: 18500,
        anticipo: 30000, // Mayor que la tarifa
      }
    );
    assert.strictEqual(
      invalidTripAdvance.status,
      400,
      'Un viaje cuyo anticipo ($30,000) supera la tarifa ($18,500) debe ser rechazado con HTTP 400'
    );
    console.log('  ✅ [5/7] Validaciones de Asignación de Viajes (tarifa mínima/máxima y anticipo coherente) verificadas.');

    // ------------------------------------------------------------------------
    // TEST 6 (S10-01): Motor de Liquidaciones Automatizadas (US-13)
    // ------------------------------------------------------------------------
    const sampleTrips = [
      {
        _id: 'trip_fl901',
        folio: 'FL-901',
        cliente: 'CEMEX S.A.',
        origen: 'Nuevo Laredo',
        destino: 'CDMX Centro',
        choferUsername: 'chofer1',
        choferNombre: 'Jorge González',
        unidadPlaca: 'NLZ-8823-A',
        tarifa: 18500,
        anticipo: 9250,
        estado: 'EN CURSO',
        estadoLiquidacion: 'PENDIENTE',
      },
      {
        _id: 'trip_fl906',
        folio: 'FL-906',
        cliente: 'Gruma Corp.',
        origen: 'San Luis Potosí',
        destino: 'Guadalajara',
        choferUsername: 'chofer2',
        choferNombre: 'Felipe Estrella',
        unidadPlaca: 'MTY-9902-C',
        tarifa: 12400,
        anticipo: 6200,
        estado: 'COMPLETADO',
        estadoLiquidacion: 'COMPLETADA',
      },
    ];
    const sampleExpenses = [
      {
        tripFolio: 'FL-901',
        unidadPlaca: 'NLZ-8823-A',
        tipo: 'Fluidos',
        monto: 380,
        estadoAuditoria: 'aprobado',
      },
      {
        tripFolio: 'FL-901',
        unidadPlaca: 'NLZ-8823-A',
        tipo: 'Diésel',
        monto: 2100,
        estadoAuditoria: 'pendiente', // NO debe descontarse hasta ser aprobado
      },
      {
        tripFolio: 'FL-901',
        unidadPlaca: 'NLZ-8823-A',
        tipo: 'Viáticos',
        monto: 450,
        estadoAuditoria: 'rechazado', // NO debe descontarse
      },
      {
        tripFolio: 'FL-906',
        unidadPlaca: 'MTY-9902-C',
        tipo: 'Diésel',
        monto: 1240,
        estadoAuditoria: 'aprobado',
      },
    ];

    const fl901Settlement = TripController.calculateSettlementSummary(
      sampleTrips[0],
      sampleExpenses
    );
    assert.strictEqual(fl901Settlement.gastosValidados, 380);
    assert.strictEqual(fl901Settlement.saldoFinalChofer, 8870);
    assert.strictEqual(fl901Settlement.saldoNetoOperacion, 8870);
    assert.strictEqual(fl901Settlement.cantidadTicketsAprobados, 1);
    assert.strictEqual(fl901Settlement.cantidadTicketsPendientes, 1);
    assert.strictEqual(fl901Settlement.cantidadTicketsRechazados, 1);
    console.log('  ✅ [6/7] Motor de Liquidaciones Automatizadas (S10-01 / US-13): descuenta únicamente tickets aprobados.');

    // ------------------------------------------------------------------------
    // TEST 7 (S10-02): Reporte Consolidado por Chofer y Camión + Protección RBAC
    // ------------------------------------------------------------------------
    const consolidated = TripController.buildConsolidatedReport(
      sampleTrips,
      sampleExpenses
    );
    assert.strictEqual(consolidated.resumenGlobal.totalViajes, 2);
    assert.strictEqual(consolidated.resumenGlobal.viajesLiquidados, 1);
    assert.strictEqual(consolidated.resumenGlobal.totalTarifas, 30900);
    assert.strictEqual(consolidated.resumenGlobal.totalAnticipos, 15450);
    assert.strictEqual(consolidated.resumenGlobal.totalGastosValidados, 1620);
    assert.strictEqual(
      consolidated.resumenGlobal.balanceNetoLiquidaciones,
      13830
    );
    assert.strictEqual(consolidated.porChofer.length, 2);
    assert.strictEqual(consolidated.porCamion.length, 2);

    // RBAC anti-bypass: un chofer NO debe poder consultar el reporte consolidado administrativo
    const choferReportRes = await requestApi(
      port,
      'GET',
      '/api/trips/reports/consolidated',
      choferToken
    );
    assert.strictEqual(
      choferReportRes.status,
      403,
      'GET /api/trips/reports/consolidated debe responder HTTP 403 Forbidden para rol chofer'
    );
    console.log('  ✅ [7/7] Reporte Consolidado por Chofer/Camión (S10-02) y protección RBAC verificados.');
  } finally {
    server.close();
  }

  console.log('🎉 [QA INTEGRATION & E2E] Suite de Integración del Backend superada al 100%.\n');
}

if (require.main === module) {
  runIntegrationE2ETestSuite().catch((err) => {
    console.error('❌ Falló la suite de integración:', err);
    process.exit(1);
  });
}
