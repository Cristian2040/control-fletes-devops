import { Request, Response, NextFunction } from 'express';
import { verifyToken, JwtPayloadData } from '../strategies/jwt.strategy';
import { UserRole } from '../models/user.model';

export interface AuthenticatedRequest extends Request {
  user?: JwtPayloadData;
}

export const authenticateJWT = (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): void => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    res.status(401).json({
      ok: false,
      message: 'Token no proporcionado o formato inválido',
    });
    return;
  }

  const token = authHeader.split(' ')[1];

  try {
    const decoded = verifyToken(token);
    req.user = decoded;
    next();
  } catch (error) {
    res.status(401).json({
      ok: false,
      message: 'Token inválido o expirado',
    });
  }
};

export const authorizeRoles = (...allowedRoles: UserRole[]) => {
  return (
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction
  ): void => {
    if (!req.user || !allowedRoles.includes(req.user.role)) {
      res.status(403).json({
        ok: false,
        message: 'No tienes permisos para acceder a este recurso',
      });
      return;
    }
    next();
  };
};
