import { Request, Response, NextFunction } from 'express';

// ============================================================================
// 1. CABECERAS DE SEGURIDAD HTTP (PROTECCIÓN ESTILO HELMET SIN DEPENDENCIAS)
// ============================================================================
export const securityHeadersMiddleware = (
  _req: Request,
  res: Response,
  next: NextFunction
): void => {
  res.removeHeader('X-Powered-By');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('X-XSS-Protection', '1; mode=block');
  res.setHeader('Referrer-Policy', 'no-referrer');
  res.setHeader(
    'Content-Security-Policy',
    "default-src 'none'; frame-ancestors 'none'"
  );
  next();
};

// ============================================================================
// 2. SANITIZACIÓN PROFUNDA ANTI-INYECCIÓN NoSQL ($gt, $ne, $where) Y ANTI-XSS
// ============================================================================
const sanitizeValue = (val: any): any => {
  if (typeof val === 'string') {
    // Elimina caracteres de control nulos y etiquetas <script> / HTML maliciosas
    return val
      .replace(/\0/g, '')
      .replace(/<\s*script[^>]*>[\s\S]*?<\s*\/\s*script\s*>/gi, '')
      .replace(/<\/?[a-z][\s\S]*?>/gi, '');
  }
  if (Array.isArray(val)) {
    return val.map(sanitizeValue);
  }
  if (val !== null && typeof val === 'object') {
    const cleaned: Record<string, any> = {};
    for (const key of Object.keys(val)) {
      // Bloquea cualquier operador de MongoDB que empiece con '$' o contenga '.' (NoSQL Injection Bypass)
      if (key.startsWith('$') || key.includes('.')) {
        continue;
      }
      cleaned[key] = sanitizeValue(val[key]);
    }
    return cleaned;
  }
  return val;
};

export const sanitizeRequestMiddleware = (
  req: Request,
  _res: Response,
  next: NextFunction
): void => {
  if (req.body && typeof req.body === 'object') {
    req.body = sanitizeValue(req.body);
  }
  if (req.query && typeof req.query === 'object') {
    req.query = sanitizeValue(req.query);
  }
  if (req.params && typeof req.params === 'object') {
    req.params = sanitizeValue(req.params);
  }
  next();
};

// ============================================================================
// 3. RATE LIMITER GENERAL DE API (PREVENCIÓN DE DDoS / FLOODING)
// ============================================================================
interface RateBucket {
  count: number;
  resetAt: number;
}

const apiRateBuckets = new Map<string, RateBucket>();

export const createRateLimiter = (options: {
  windowMs: number;
  maxRequests: number;
  errorMessage: string;
}) => {
  return (req: Request, res: Response, next: NextFunction): void => {
    const clientIp =
      (req.headers['x-forwarded-for'] as string)?.split(',')[0]?.trim() ||
      req.socket.remoteAddress ||
      'unknown';
    const key = `${clientIp}:${req.baseUrl}`;
    const now = Date.now();

    const bucket = apiRateBuckets.get(key);
    if (!bucket || now > bucket.resetAt) {
      apiRateBuckets.set(key, {
        count: 1,
        resetAt: now + options.windowMs,
      });
      next();
      return;
    }

    bucket.count += 1;
    if (bucket.count > options.maxRequests) {
      const retryAfterSec = Math.max(
        1,
        Math.ceil((bucket.resetAt - now) / 1000)
      );
      res.setHeader('Retry-After', String(retryAfterSec));
      res.status(429).json({
        ok: false,
        message: `${options.errorMessage} (Intenta nuevamente en ${retryAfterSec} segundos).`,
        retryAfterSeconds: retryAfterSec,
      });
      return;
    }

    next();
  };
};

// ============================================================================
// 4. PROTECCIÓN ANTI-FUERZA BRUTA EN LOGIN (BLOQUEO POR IP + CUENTA)
// ============================================================================
interface BruteForceRecord {
  failures: number;
  firstFailureAt: number;
  lockedUntil: number;
}

const loginBruteForceMap = new Map<string, BruteForceRecord>();
const MAX_LOGIN_ATTEMPTS = 5;
const LOGIN_WINDOW_MS = 5 * 60 * 1000; // Ventana de 5 minutos
const LOCKOUT_DURATION_MS = 2 * 60 * 1000; // Bloqueo de 2 minutos tras 5 intentos fallidos

export const getBruteForceKey = (req: Request, identifier: string): string => {
  const clientIp =
    (req.headers['x-forwarded-for'] as string)?.split(',')[0]?.trim() ||
    req.socket.remoteAddress ||
    'local';
  return `${clientIp}::${identifier.trim().toLowerCase()}`;
};

export const checkLoginBruteForce = (
  req: Request,
  res: Response,
  next: NextFunction
): void => {
  const rawId =
    req.body?.identifier || req.body?.username || req.body?.email || '';
  if (typeof rawId !== 'string') {
    res.status(400).json({
      ok: false,
      message: 'Formato de usuario inválido (posible intento de bypass bloqueado).',
    });
    return;
  }

  const key = getBruteForceKey(req, rawId);
  const now = Date.now();
  const record = loginBruteForceMap.get(key);

  if (record && record.lockedUntil > now) {
    const remainingSec = Math.ceil((record.lockedUntil - now) / 1000);
    res.setHeader('Retry-After', String(remainingSec));
    res.status(429).json({
      ok: false,
      message: `Demasiados intentos fallidos de inicio de sesión. Por seguridad, tu acceso está bloqueado temporalmente durante ${remainingSec} segundos.`,
      retryAfterSeconds: remainingSec,
    });
    return;
  }

  next();
};

export const recordFailedLoginAttempt = (
  req: Request,
  identifier: string
): { remainingAttempts: number; lockedSeconds: number } => {
  const key = getBruteForceKey(req, identifier);
  const now = Date.now();
  const existing = loginBruteForceMap.get(key);

  if (!existing || now - existing.firstFailureAt > LOGIN_WINDOW_MS) {
    loginBruteForceMap.set(key, {
      failures: 1,
      firstFailureAt: now,
      lockedUntil: 0,
    });
    return {
      remainingAttempts: MAX_LOGIN_ATTEMPTS - 1,
      lockedSeconds: 0,
    };
  }

  existing.failures += 1;
  if (existing.failures >= MAX_LOGIN_ATTEMPTS) {
    existing.lockedUntil = now + LOCKOUT_DURATION_MS;
    loginBruteForceMap.set(key, existing);
    return {
      remainingAttempts: 0,
      lockedSeconds: Math.ceil(LOCKOUT_DURATION_MS / 1000),
    };
  }

  loginBruteForceMap.set(key, existing);
  return {
    remainingAttempts: Math.max(0, MAX_LOGIN_ATTEMPTS - existing.failures),
    lockedSeconds: 0,
  };
};

export const clearLoginAttempts = (req: Request, identifier: string): void => {
  const key = getBruteForceKey(req, identifier);
  loginBruteForceMap.delete(key);
};

// ============================================================================
// 5. VALIDACIÓN ESTRICTA DE IMÁGENES / FOTOS POR MAGIC BYTES (ANTI-MALWARE)
// ============================================================================
export const validateStrictlyImageBase64 = (
  base64Input: unknown
): { valid: boolean; reason?: string } => {
  if (base64Input === undefined || base64Input === null || base64Input === '') {
    return {
      valid: false,
      reason: 'La fotografía de evidencia del comprobante es obligatoria.',
    };
  }

  if (typeof base64Input !== 'string') {
    return {
      valid: false,
      reason: 'El archivo adjunto tiene un formato inválido.',
    };
  }

  const trimmed = base64Input.trim();

  // Permitir marcadores internos de semilla/compresión controlada del sistema
  if (
    trimmed === 'COMPRESSED_TICKET_US09COMP' ||
    trimmed === 'COMPRESSED_OFFLINE_US09'
  ) {
    return { valid: true };
  }

  // Si incluye prefijo Data URI, verificar que sea exclusivamente image/jpeg, image/png o image/webp
  let pureBase64 = trimmed;
  if (trimmed.startsWith('data:')) {
    const match = trimmed.match(
      /^data:image\/(jpeg|jpg|png|webp|heic);base64,([A-Za-z0-9+/=\r\n]+)$/i
    );
    if (!match) {
      return {
        valid: false,
        reason:
          'Archivo rechazado por seguridad: Solo se permiten fotografías reales (JPG, PNG o WEBP). No se permiten PDFs, ejecutables ni otros archivos.',
      };
    }
    pureBase64 = match[2];
  }

  // Validar tamaño máximo (máximo ~4 MB en binario)
  if (pureBase64.length > 5_500_000) {
    return {
      valid: false,
      reason: 'La imagen excede el tamaño máximo permitido de seguridad (4 MB).',
    };
  }

  // Decodificar primeros bytes y verificar firma binaria (Magic Numbers) de imagen real
  try {
    const sampleBuffer = Buffer.from(pureBase64.slice(0, 64), 'base64');
    if (sampleBuffer.length < 4) {
      return {
        valid: false,
        reason: 'El archivo de imagen está vacío o corrupto.',
      };
    }

    // 1. JPEG: FF D8 FF
    const isJpeg =
      sampleBuffer[0] === 0xff &&
      sampleBuffer[1] === 0xd8 &&
      sampleBuffer[2] === 0xff;

    // 2. PNG: 89 50 4E 47 0D 0A 1A 0A
    const isPng =
      sampleBuffer[0] === 0x89 &&
      sampleBuffer[1] === 0x50 &&
      sampleBuffer[2] === 0x4e &&
      sampleBuffer[3] === 0x47;

    // 3. WEBP: "RIFF" .... "WEBP"
    const isWebp =
      sampleBuffer.length >= 12 &&
      sampleBuffer.toString('ascii', 0, 4) === 'RIFF' &&
      sampleBuffer.toString('ascii', 8, 12) === 'WEBP';

    // 4. HEIC / HEIF (ftyp)
    const isHeic =
      sampleBuffer.length >= 12 &&
      sampleBuffer.toString('ascii', 4, 8) === 'ftyp';

    if (!isJpeg && !isPng && !isWebp && !isHeic) {
      return {
        valid: false,
        reason:
          'Archivo bloqueado: El contenido binario no corresponde a una fotografía válida (JPG, PNG, WEBP). No se permite subir documentos ni archivos disfrazados.',
      };
    }

    return { valid: true };
  } catch {
    return {
      valid: false,
      reason: 'No se pudo procesar la fotografía adjunta (codificación inválida).',
    };
  }
};
