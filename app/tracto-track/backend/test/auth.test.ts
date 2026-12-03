/**
 * ============================================================================
 * SUITE COMPLETA DE QA BACKEND — UNITARIAS + SEGURIDAD + INTEGRACIÓN E2E
 * ============================================================================
 */
import assert from 'node:assert';
import bcrypt from 'bcrypt';
import { generateToken, verifyToken } from '../src/strategies/jwt.strategy';
import { runSecurityTestSuite } from './security.test';
import { runIntegrationE2ETestSuite } from './integration_e2e.test';

async function runAllBackendQaSuites() {
  console.log('====================================================================');
  console.log('🚀 EJECUTANDO SUITE QA SENIOR BACKEND — TRACTO TRACK');
  console.log('====================================================================');

  // 1. Pruebas Unitarias de Criptografía (bcrypt) y JWT + Rendimiento RNF-02 (< 2s)
  console.log('\n🔐 [QA UNIT] Ejecutando pruebas unitarias de Autenticación JWT y Rendimiento...');
  const startBcrypt = Date.now();
  const hash = await bcrypt.hash('admin123', 10);
  const isValid = await bcrypt.compare('admin123', hash);
  const isInvalid = await bcrypt.compare('wrongpass', hash);
  assert.strictEqual(isValid, true, 'La contraseña admin123 debe ser válida');
  assert.strictEqual(isInvalid, false, 'Una contraseña incorrecta debe fallar');

  const mockAdminUser: any = {
    _id: '674000000000000000000001',
    username: 'admin',
    role: 'admin',
    empresa: 'Transportes Flores S.A.',
  };

  const token = generateToken(mockAdminUser);
  assert.ok(token && token.split('.').length === 3, 'El JWT debe tener 3 segmentos');

  const decoded = verifyToken(token);
  assert.strictEqual(decoded.username, 'admin');
  assert.strictEqual(decoded.role, 'admin');
  assert.strictEqual(decoded.empresa, 'Transportes Flores S.A.');

  const elapsedMs = Date.now() - startBcrypt;
  assert.ok(
    elapsedMs < 2000,
    `RNF-02 cumplido: autenticación ejecutada en ${elapsedMs}ms (< 2000ms)`
  );
  console.log(`  ✅ Pruebas unitarias de bcrypt + JWT superadas en ${elapsedMs}ms (< 2s RNF-02).`);

  // 2. Suite de Seguridad (Anti-NoSQL Injection, Anti-XSS, Brute Force, Rate Limit, Magic Bytes, RBAC)
  await runSecurityTestSuite();

  // 3. Suite de Integración y Reglas de Negocio E2E
  await runIntegrationE2ETestSuite();

  console.log('====================================================================');
  console.log('✅ TODAS LAS SUITES DE QA DEL BACKEND PASARON EXITOSAMENTE');
  console.log('====================================================================');
}

runAllBackendQaSuites().catch((err) => {
  console.error('❌ Falló una prueba en la suite QA del Backend:', err);
  process.exit(1);
});
