# Estrategia y Ejecución de Pruebas QA — Tracto Track (SPF)

## 1. Pruebas del Backend (TypeScript + Node Assert)

```powershell
cd backend
npm run build             # Verifica compilación TypeScript (0 errores)
npm test                  # Suite de Autenticación (auth.test.ts)
npm run test:security     # Suite QA de Seguridad: NoSQL, XSS, Magic Bytes, RBAC, Brute Force (security.test.ts)
npm run test:integration  # Suite QA Integración E2E: Gastos, Catálogos, Viajes, Liquidaciones S10-01 y Reportes S10-02 (integration_e2e.test.ts)
npm run test:all          # Ejecuta las 3 suites consecutivamente
```

## 2. Pruebas del Frontend (Flutter Test)

```powershell
cd frontend
flutter analyze                              # Análisis estático de código Dart
flutter test                                 # Ejecuta todas las suites:
                                             # - test/widget_test.dart
                                             # - test/security_validation_test.dart (5 pruebas QA seguridad)
                                             # - test/integration_e2e_test.dart (7 pruebas E2E incl. S10-01 y S10-02)
```

## 3. Pruebas de Aceptación de Usuario (UAT — S10-04)

Consulta la matriz completa de escenarios UAT aprobados con el Product Owner en [uat-sprint10.md](uat-sprint10.md).
