import { Request, Response } from 'express';
import { AuthService } from '../services/auth.service';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import {
  recordFailedLoginAttempt,
  clearLoginAttempts,
} from '../middlewares/security.middleware';

export class AuthController {
  static async login(req: Request, res: Response): Promise<void> {
    const rawIdentifier =
      req.body?.identifier ?? req.body?.username ?? req.body?.email;
    const rawPassword = req.body?.password;

    // 1. Prevención estricta de NoSQL Injection / Bypass mediante objetos o arrays
    if (
      typeof rawIdentifier !== 'string' ||
      typeof rawPassword !== 'string'
    ) {
      res.status(400).json({
        ok: false,
        message:
          'Por favor ingresa tu usuario/correo y contraseña en formato válido.',
      });
      return;
    }

    const identifier = rawIdentifier.trim();
    const password = rawPassword.trim();

    // 2. Validación de campos vacíos y longitudes coherentes
    if (!identifier || !password) {
      res.status(400).json({
        ok: false,
        message: 'No se permiten campos vacíos. Ingresa tu usuario y contraseña.',
      });
      return;
    }

    if (identifier.length < 3 || identifier.length > 80) {
      res.status(400).json({
        ok: false,
        message: 'El usuario o correo debe tener entre 3 y 80 caracteres.',
      });
      return;
    }

    if (password.length < 4 || password.length > 100) {
      res.status(400).json({
        ok: false,
        message: 'La contraseña debe tener al menos 4 caracteres.',
      });
      return;
    }

    // 3. Bloqueo de caracteres de inyección o operadores en el identificador
    if (/[${}<>;'"\\]/.test(identifier)) {
      res.status(400).json({
        ok: false,
        message:
          'El usuario contiene caracteres no permitidos por seguridad.',
      });
      return;
    }

    try {
      const result = await AuthService.login(identifier, password);

      // Si el login fue exitoso, limpia el contador de intentos fallidos de esta IP/usuario
      clearLoginAttempts(req, identifier);

      res.status(200).json({
        ok: true,
        message: 'Inicio de sesión exitoso',
        ...result,
      });
    } catch (error: any) {
      const attemptStatus = recordFailedLoginAttempt(req, identifier);

      if (attemptStatus.lockedSeconds > 0) {
        res.status(429).json({
          ok: false,
          message: `Cuenta bloqueada temporalmente por demasiados intentos fallidos. Espera ${attemptStatus.lockedSeconds} segundos antes de volver a intentar.`,
          retryAfterSeconds: attemptStatus.lockedSeconds,
        });
        return;
      }

      const baseMsg = error.message || 'Usuario o contraseña incorrectos';
      const remainingNote =
        attemptStatus.remainingAttempts <= 3
          ? ` (Intentos restantes antes de bloqueo temporal: ${attemptStatus.remainingAttempts})`
          : '';

      res.status(401).json({
        ok: false,
        message: `${baseMsg}${remainingNote}`,
      });
    }
  }

  static async me(req: AuthenticatedRequest, res: Response): Promise<void> {
    try {
      if (!req.user) {
        res.status(401).json({ ok: false, message: 'No autenticado' });
        return;
      }

      const user = await AuthService.getUserById(req.user.id);
      res.status(200).json({
        ok: true,
        user,
      });
    } catch (error: any) {
      res.status(404).json({
        ok: false,
        message: error.message || 'No se pudo obtener el perfil',
      });
    }
  }
}
