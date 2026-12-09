import crypto from 'node:crypto';

const ALLOWED_CLIENTS = new Set(['mobile', 'web']);
const MAX_SKEW_MS = 5 * 60 * 1000;

export function signCinSevenRequest({ key, client, timestamp, method, pathname }) {
  const payload = `${client}:${timestamp}:${method.toUpperCase()}:${pathname}`;
  return crypto.createHmac('sha256', key).update(payload).digest('hex');
}

/**
 * Protege todas las rutas /api contra accesos directos externos (navegadores,
 * scripts o peticiones sin firma válida de la app oficial CIN SEVEN).
 * Permite conexiones desde cualquier IP siempre que presenten una firma
 * HMAC-SHA256 válida y dentro de la ventana de tiempo.
 */
export function clientGuard(req, res, next) {
  if (req.method === 'OPTIONS') return next();

  const secret = process.env.API_CLIENT_KEY?.trim();
  if (!secret) {
    return res.status(503).json({
      message: 'Falta configurar API_CLIENT_KEY en el servidor.',
    });
  }

  const client = String(req.header('x-cinseven-client') || '').trim().toLowerCase();
  const timestampRaw = String(req.header('x-cinseven-timestamp') || '').trim();
  const signature = String(req.header('x-cinseven-signature') || '').trim().toLowerCase();

  if (!ALLOWED_CLIENTS.has(client) || !timestampRaw || !/^[a-f0-9]{64}$/.test(signature)) {
    return res.status(403).json({
      message: 'Acceso denegado. Usa la aplicación oficial de CIN SEVEN.',
    });
  }

  const timestamp = Number(timestampRaw);
  if (!Number.isFinite(timestamp) || Math.abs(Date.now() - timestamp) > MAX_SKEW_MS) {
    return res.status(403).json({
      message: 'Solicitud expirada o no autorizada.',
    });
  }

  const pathname = (req.originalUrl || req.url || '').split('?')[0];
  const expected = signCinSevenRequest({
    key: secret,
    client,
    timestamp: timestampRaw,
    method: req.method,
    pathname,
  });

  const providedBuf = Buffer.from(signature, 'hex');
  const expectedBuf = Buffer.from(expected, 'hex');
  if (providedBuf.length !== expectedBuf.length || !crypto.timingSafeEqual(providedBuf, expectedBuf)) {
    return res.status(403).json({
      message: 'Acceso denegado. Firma de cliente inválida.',
    });
  }

  return next();
}
