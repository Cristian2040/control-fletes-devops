import { Router } from 'express';
import { AuthController } from '../controllers/auth.controller';
import { authenticateJWT } from '../middlewares/auth.middleware';
import {
  checkLoginBruteForce,
  createRateLimiter,
} from '../middlewares/security.middleware';

const router = Router();

// Rate limiter específico para endpoint de autenticación + bloqueo por fuerza bruta
const authEndpointLimiter = createRateLimiter({
  windowMs: 60 * 1000,
  maxRequests: 12,
  errorMessage:
    'Demasiadas solicitudes de autenticación desde tu dirección IP (Rate Limit anti-fuerza bruta)',
});

// POST /api/auth/login
router.post(
  '/login',
  authEndpointLimiter,
  checkLoginBruteForce,
  AuthController.login
);

// GET /api/auth/me
router.get('/me', authenticateJWT, AuthController.me);

export default router;
