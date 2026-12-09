import jwt from 'jsonwebtoken';

export function requireAuth(req, res, next) {
  const secret = process.env.JWT_SECRET;
  if (!secret) return res.status(503).json({ message: 'Configura JWT_SECRET en backend/.env para habilitar usuarios.' });
  const [scheme, token] = (req.get('authorization') || '').split(' ');
  if (scheme !== 'Bearer' || !token) return res.status(401).json({ message: 'Inicia sesión para continuar.' });
  try {
    const payload = jwt.verify(token, secret, { algorithms: ['HS256'] });
    req.user = { id: String(payload.sub) };
    next();
  } catch {
    res.status(401).json({ message: 'Tu sesión no es válida. Inicia sesión de nuevo.' });
  }
}
