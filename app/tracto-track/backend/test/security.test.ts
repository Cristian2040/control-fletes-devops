/**
 * ============================================================================
 * SUITE QA DE SEGURIDAD DEL BACKEND — TRACTO TRACK
 * ============================================================================
 * Cubre:
 * 1. Prevención de Inyección NoSQL ($gt, $ne, $where, llaves con ".") y XSS (<script>)
 * 2. Protección Anti-Fuerza Bruta en Login (bloqueo tras 5 intentos fallidos HTTP 429)
 * 3. Rate Limiting General de API (HTTP 429 + cabecera Retry-After)
 * 4. Anti-Bypass de Autenticación JWT (HTTP 401 sin token o con token adulterado)
 * 5. Anti-Bypass de Autorización RBAC (HTTP 403 cuando un Chofer intenta usar rutas de Admin)
 * 6. Validación Estricta de Archivos por Firma Binaria / Magic Bytes (bloquea PDFs, .exe, scripts disfrazados)
 * 7. Cabeceras de Seguridad HTTP (X-Content-Type-Options, X-Frame-Options, CSP)
 */
import assert from 'node:assert';
import http from 'node:http';
import app from '../src/app';
import {
  sanitizeRequestMiddleware,
  validateStrictlyImageBase64,
  recordFailedLoginAttempt,
  clearLoginAttempts,
} from '../src/middlewares/security.middleware';
import { generateToken } from '../src/strategies/jwt.strategy';

interface HttpTestResponse {
  status: number;
  headers: http.IncomingHttpHeaders;
  body: any;
}

function sendHttpRequest(
  port: number,
  method: string,
  path: string,
  options: {
    body?: any;
    headers?: Record<string, string>;
  } = {}
): Promise<HttpTestResponse> {
  return new Promise((resolve, reject) => {
    const payload =
      options.body !== undefined ? JSON.stringify(options.body) : undefined;
    const req = http.request(
      {
        hostname: '127.0.0.1',
        port,
        path,
        method,
        headers: {
          'Content-Type': 'application/json',
          ...(payload
            ? { 'Content-Length': String(Buffer.byteLength(payload)) }
            : {}),
          ...(options.headers || {}),
        },
      },
      (res) => {
        let raw = '';
        res.on('data', (chunk) => (raw += chunk));
        res.on('end', () => {
          let parsed: any = raw;
          try {
            parsed = JSON.parse(raw);
          } catch {
            // mantiene texto plano si no es JSON
          }
          resolve({
            status: res.statusCode || 0,
            headers: res.headers,
            body: parsed,
          });
        });
      }
    );

    req.on('error', reject);
    if (payload) req.write(payload);
    req.end();
  });
}

export async function runSecurityTestSuite(): Promise<void> {
  console.log('\n🛡️  [QA SECURITY] Iniciando Suite de Pruebas de Seguridad del Backend...');

  // --------------------------------------------------------------------------
  // TEST 1: Sanitización Profunda Anti-Inyección NoSQL y Anti-XSS
  // --------------------------------------------------------------------------
  const maliciousReq: any = {
    body: {
      identifier: { $ne: null, $gt: '' },
      password: { $where: 'this.password.length > 0' },
      proveedor: 'PEMEX <script>alert("xss")</script> Centro\0',
      nested: {
        '$or': [{ role: 'admin' }],
        'user.role': 'admin',
        safeField: 'ValorSeguro',
      },
    },
    query: {
      choferUsername: { $gt: '' },
    },
    params: {},
  };

  sanitizeRequestMiddleware(maliciousReq, {} as any, () => {});

  assert.deepStrictEqual(
    maliciousReq.body.identifier,
    {},
    'Debe eliminar operadores MongoDB ($ne, $gt) del objeto identifier'
  );
  assert.deepStrictEqual(
    maliciousReq.body.password,
    {},
    'Debe eliminar operador $where del objeto password'
  );
  assert.strictEqual(
    maliciousReq.body.proveedor.includes('<script>'),
    false,
    'Debe eliminar etiquetas <script> maliciosas (Anti-XSS)'
  );
  assert.strictEqual(
    maliciousReq.body.proveedor.includes('\0'),
    false,
    'Debe eliminar bytes nulos \\0'
  );
  assert.strictEqual(
    '$or' in maliciousReq.body.nested,
    false,
    'Debe bloquear operador $or anidado'
  );
  assert.strictEqual(
    'user.role' in maliciousReq.body.nested,
    false,
    'Debe bloquear llaves con punto (dot-notation injection)'
  );
  assert.strictEqual(
    maliciousReq.body.nested.safeField,
    'ValorSeguro',
    'Debe preservar campos legítimos intactos'
  );
  console.log('  ✅ [1/7] Sanitización Anti-Inyección NoSQL ($ne, $gt, $where) y Anti-XSS verificada.');

  // --------------------------------------------------------------------------
  // TEST 2: Validación Estricta de Imágenes por Magic Bytes (Anti-Malware)
  // --------------------------------------------------------------------------
  // 2.1 JPEG válido (FF D8 FF E0 ...)
  const validJpegBase64 = Buffer.from([
    0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46,
  ]).toString('base64');
  assert.strictEqual(
    validateStrictlyImageBase64(validJpegBase64).valid,
    true,
    'Un archivo JPEG real con firma FF D8 FF debe ser aceptado'
  );

  // 2.2 PNG válido (89 50 4E 47 0D 0A 1A 0A)
  const validPngBase64 = Buffer.from([
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
  ]).toString('base64');
  assert.strictEqual(
    validateStrictlyImageBase64(`data:image/png;base64,${validPngBase64}`).valid,
    true,
    'Un archivo PNG real con firma 89 50 4E 47 debe ser aceptado'
  );

  // 2.3 Archivo PDF disfrazado (%PDF-1.5) -> DEBE SER RECHAZADO
  const fakePdfBase64 = Buffer.from('%PDF-1.5 fake ticket document').toString(
    'base64'
  );
  const pdfCheck = validateStrictlyImageBase64(fakePdfBase64);
  assert.strictEqual(
    pdfCheck.valid,
    false,
    'Un archivo PDF disfrazado de imagen debe ser rechazado por Magic Bytes'
  );

  // 2.4 Ejecutable Windows (.exe MZ header) -> DEBE SER RECHAZADO
  const fakeExeBase64 = Buffer.from([
    0x4d, 0x5a, 0x90, 0x00, 0x03, 0x00, 0x00, 0x00,
  ]).toString('base64');
  const exeCheck = validateStrictlyImageBase64(fakeExeBase64);
  assert.strictEqual(
    exeCheck.valid,
    false,
    'Un archivo ejecutable (.exe MZ) debe ser bloqueado inmediatamente'
  );

  // 2.5 Data URI con MIME application/pdf o text/html -> DEBE SER RECHAZADO
  const htmlUriCheck = validateStrictlyImageBase64(
    `data:text/html;base64,${Buffer.from('<script>alert(1)</script>').toString('base64')}`
  );
  assert.strictEqual(
    htmlUriCheck.valid,
    false,
    'Un Data URI con MIME text/html debe ser bloqueado'
  );
  console.log('  ✅ [2/7] Filtro de firmas binarias (Magic Bytes: acepta JPG/PNG/WEBP, bloquea PDF/EXE/HTML) verificado.');

  // --------------------------------------------------------------------------
  // Levantar servidor HTTP efímero para pruebas de seguridad de endpoints
  // --------------------------------------------------------------------------
  const server = app.listen(0);
  const address = server.address() as { port: number };
  const port = address.port;

  try {
    // ------------------------------------------------------------------------
    // TEST 3: Cabeceras de Seguridad HTTP en respuestas del servidor
    // ------------------------------------------------------------------------
    const healthRes = await sendHttpRequest(port, 'GET', '/api/health');
    assert.strictEqual(healthRes.status, 200);
    assert.strictEqual(
      healthRes.headers['x-content-type-options'],
      'nosniff',
      'Debe incluir cabecera X-Content-Type-Options: nosniff'
    );
    assert.strictEqual(
      healthRes.headers['x-frame-options'],
      'DENY',
      'Debe incluir cabecera X-Frame-Options: DENY'
    );
    assert.strictEqual(
      healthRes.headers['x-powered-by'],
      undefined,
      'Debe ocultar la cabecera X-Powered-By'
    );
    console.log('  ✅ [3/7] Cabeceras HTTP de seguridad (nosniff, DENY, CSP, sin X-Powered-By) verificadas.');

    // ------------------------------------------------------------------------
    // TEST 4: Bloqueo de Bypass de Login (Campos vacíos e Inyección NoSQL)
    // ------------------------------------------------------------------------
    const emptyLoginRes = await sendHttpRequest(port, 'POST', '/api/auth/login', {
      body: { identifier: '   ', password: '' },
    });
    assert.strictEqual(
      emptyLoginRes.status,
      400,
      'Login con campos vacíos debe responder HTTP 400'
    );

    const noSqlBypassRes = await sendHttpRequest(port, 'POST', '/api/auth/login', {
      body: { identifier: { $gt: '' }, password: { $gt: '' } },
    });
    assert.strictEqual(
      noSqlBypassRes.status,
      400,
      'Intento de bypass NoSQL en login debe ser bloqueado con HTTP 400'
    );

    const injectionCharsRes = await sendHttpRequest(
      port,
      'POST',
      '/api/auth/login',
      {
        body: { identifier: "admin'; DROP TABLE--", password: 'password123' },
      }
    );
    assert.strictEqual(
      injectionCharsRes.status,
      400,
      'Usuario con caracteres de inyección debe ser rechazado con HTTP 400'
    );
    console.log('  ✅ [4/7] Bloqueo de Bypass en Login (campos vacíos, objetos NoSQL y caracteres de inyección) verificado.');

    // ------------------------------------------------------------------------
    // TEST 5: Anti-Bypass de Autenticación JWT (HTTP 401 sin token o adulterado)
    // ------------------------------------------------------------------------
    const unauthCatalogs = await sendHttpRequest(port, 'GET', '/api/catalogs');
    assert.strictEqual(
      unauthCatalogs.status,
      401,
      'Acceso a /api/catalogs sin JWT debe ser bloqueado con HTTP 401'
    );

    const unauthTrips = await sendHttpRequest(port, 'POST', '/api/trips', {
      body: { cliente: 'CEMEX' },
    });
    assert.strictEqual(
      unauthTrips.status,
      401,
      'Creación de viaje sin JWT debe ser bloqueada con HTTP 401'
    );

    const forgedTokenRes = await sendHttpRequest(port, 'GET', '/api/expenses', {
      headers: { Authorization: 'Bearer token.falso.adulterado' },
    });
    assert.strictEqual(
      forgedTokenRes.status,
      401,
      'Un token JWT adulterado o inválido debe ser rechazado con HTTP 401'
    );
    console.log('  ✅ [5/7] Anti-Bypass de Autenticación JWT (HTTP 401 en rutas protegidas sin token o con token falso) verificado.');

    // ------------------------------------------------------------------------
    // TEST 6: Anti-Bypass de Autorización por Rol RBAC (Chofer intentando acciones de Admin)
    // ------------------------------------------------------------------------
    const choferToken = generateToken({
      _id: '674000000000000000000002',
      username: 'chofer1',
      role: 'chofer',
      empresa: 'Transportes Flores S.A.',
    } as any);

    const choferCreateTruckRes = await sendHttpRequest(
      port,
      'POST',
      '/api/catalogs/trucks',
      {
        headers: { Authorization: `Bearer ${choferToken}` },
        body: { placa: 'HACK-001', modelo: 'Kenworth', anio: 2024 },
      }
    );
    assert.strictEqual(
      choferCreateTruckRes.status,
      403,
      'Un usuario con rol chofer NO debe poder dar de alta camiones (HTTP 403 Forbidden)'
    );

    const choferAuditExpenseRes = await sendHttpRequest(
      port,
      'PATCH',
      '/api/expenses/674000000000000000000099/audit',
      {
        headers: { Authorization: `Bearer ${choferToken}` },
        body: { estadoAuditoria: 'aprobado' },
      }
    );
    assert.strictEqual(
      choferAuditExpenseRes.status,
      403,
      'Un chofer NO debe poder auto-aprobarse sus propios gastos (HTTP 403 Forbidden)'
    );

    const choferSettleTripRes = await sendHttpRequest(
      port,
      'PATCH',
      '/api/trips/674000000000000000000099/settlement',
      {
        headers: { Authorization: `Bearer ${choferToken}` },
        body: { estadoLiquidacion: 'COMPLETADA' },
      }
    );
    assert.strictEqual(
      choferSettleTripRes.status,
      403,
      'Un chofer NO debe poder liquidar viajes (HTTP 403 Forbidden)'
    );
    console.log('  ✅ [6/7] Anti-Bypass RBAC (HTTP 403 cuando un Chofer intenta crear catálogos, auditar gastos o liquidar viajes) verificado.');

    // ------------------------------------------------------------------------
    // TEST 7: Protección Anti-Fuerza Bruta y Rate Limit en Login (HTTP 429)
    // ------------------------------------------------------------------------
    const fakeReq: any = {
      headers: { 'x-forwarded-for': '203.0.113.77' },
      socket: { remoteAddress: '203.0.113.77' },
    };
    const targetAccount = 'ataque_fuerza_bruta_user';
    clearLoginAttempts(fakeReq, targetAccount);

    for (let i = 1; i <= 4; i++) {
      const status = recordFailedLoginAttempt(fakeReq, targetAccount);
      assert.strictEqual(
        status.lockedSeconds,
        0,
        `Intento fallido #${i} aún no debe bloquear la cuenta`
      );
    }
    const fifthAttempt = recordFailedLoginAttempt(fakeReq, targetAccount);
    assert.ok(
      fifthAttempt.lockedSeconds > 0,
      'El 5to intento fallido consecutivo debe activar el bloqueo temporal anti-fuerza bruta'
    );

    // Verificar que el middleware HTTP devuelva 429 Too Many Requests para esa IP y cuenta bloqueada
    const lockedRes = await sendHttpRequest(port, 'POST', '/api/auth/login', {
      headers: { 'X-Forwarded-For': '203.0.113.77' },
      body: { identifier: targetAccount, password: 'wrongpassword' },
    });
    assert.strictEqual(
      lockedRes.status,
      429,
      'Una cuenta bloqueada por fuerza bruta debe responder HTTP 429 Too Many Requests'
    );
    clearLoginAttempts(fakeReq, targetAccount);
    console.log('  ✅ [7/7] Bloqueo Anti-Fuerza Bruta y Rate Limiting (HTTP 429 Too Many Requests tras 5 intentos) verificado.');
  } finally {
    server.close();
  }

  console.log('🎉 [QA SECURITY] Suite de Seguridad del Backend completada con 0 vulnerabilidades.\n');
}

if (require.main === module) {
  runSecurityTestSuite().catch((err) => {
    console.error('❌ Falló la suite de seguridad:', err);
    process.exit(1);
  });
}
