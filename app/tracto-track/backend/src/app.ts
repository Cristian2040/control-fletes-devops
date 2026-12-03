import express, { Application, Request, Response } from 'express';
import cors from 'cors';
import authRoutes from './routes/auth.routes';
import catalogRoutes from './routes/catalog.routes';
import tripRoutes from './routes/trip.routes';
import expenseRoutes from './routes/expense.routes';
import {
  securityHeadersMiddleware,
  sanitizeRequestMiddleware,
  createRateLimiter,
} from './middlewares/security.middleware';

const app: Application = express();

// 1. Cabeceras de seguridad HTTP (Anti-Clickjacking, Anti-MIME-Sniffing, CSP)
app.use(securityHeadersMiddleware);

// 2. CORS y parseo JSON con límite estricto de tamaño
app.use(cors());
app.use(express.json({ limit: '5mb' }));
app.use(express.urlencoded({ extended: true, limit: '5mb' }));

// 3. Sanitización profunda contra Inyección NoSQL ($ne, $gt, $where) y XSS en body/query/params
app.use(sanitizeRequestMiddleware);

// 4. Rate Limiter global de API (máximo 180 peticiones por minuto por IP)
app.use(
  '/api',
  createRateLimiter({
    windowMs: 60 * 1000,
    maxRequests: 180,
    errorMessage:
      'Límite de peticiones excedido por seguridad (Rate Limit activo)',
  })
);

// Middleware RNF-02 (Sprint 9): Medición de tiempo de respuesta (< 2000ms)
app.use((req: Request, res: Response, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const durationMs = Date.now() - start;
    if (durationMs > 2000) {
      console.warn(
        `⚠️ [RNF-02] Respuesta lenta (${durationMs}ms) en ${req.method} ${req.originalUrl}`
      );
    }
  });
  next();
});

// Ruta de verificación de estado
app.get('/api/health', (_req: Request, res: Response) => {
  res.status(200).json({
    ok: true,
    service: 'Tracto Track Backend API',
    timestamp: new Date().toISOString(),
  });
});

// Rutas de autenticación, catálogos, viajes y gastos
app.use('/api/auth', authRoutes);
app.use('/api/catalogs', catalogRoutes);
app.use('/api/trips', tripRoutes);
app.use('/api/expenses', expenseRoutes);

export default app;
