import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import authRouter from './routes/auth.js';
import moviesRouter from './routes/movies.js';
import playbackRouter from './routes/playback.js';
import ticketsRouter from './routes/tickets.js';
import { clientGuard } from './middleware/clientGuard.js';
import { query } from './db/pool.js';

const app = express();
app.disable('x-powered-by');
app.set('trust proxy', 1);
app.use(helmet());

const configuredOrigins = (process.env.CLIENT_ORIGIN || 'http://localhost:5173')
  .split(',')
  .map(origin => origin.trim())
  .filter(Boolean);

const LAN_ORIGIN_REGEX = /^https?:\/\/(localhost|127\.0\.0\.1|10\.\d{1,3}\.\d{1,3}\.\d{1,3}|192\.168\.\d{1,3}\.\d{1,3}|172\.(1[6-9]|2\d|3[0-1])\.\d{1,3}\.\d{1,3})(:\d+)?$/;

app.use(
  cors({
    origin(origin, callback) {
      // Apps móviles nativas no envían header Origin; siguen protegidas por clientGuard (HMAC).
      if (!origin) return callback(null, true);
      if (configuredOrigins.includes('*') || configuredOrigins.includes(origin)) {
        return callback(null, true);
      }
      if (process.env.ALLOW_LAN_ORIGINS !== 'false' && LAN_ORIGIN_REGEX.test(origin)) {
        return callback(null, true);
      }
      return callback(null, false);
    },
    allowedHeaders: [
      'Content-Type',
      'Authorization',
      'X-CinSeven-Client',
      'X-CinSeven-Timestamp',
      'X-CinSeven-Signature',
    ],
  }),
);
app.use(express.json({ limit: '20kb' }));
app.use('/api', rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: 'draft-7', legacyHeaders: false }));
app.use('/api', clientGuard);
app.use('/api/auth', rateLimit({ windowMs: 15 * 60_000, limit: 20, standardHeaders: 'draft-7', legacyHeaders: false }));
app.get('/api/health', async (_req, res) => {
  try {
    await query('SELECT 1');
    res.json({ status: 'ok', database: 'connected' });
  } catch {
    res.status(503).json({ status: 'degraded', database: 'disconnected', message: 'PostgreSQL no está disponible. Inicia la base local e inténtalo de nuevo.' });
  }
});
app.use('/api/auth', authRouter);
app.use('/api/playback', playbackRouter);
app.use('/api/tickets', ticketsRouter);
app.use('/api', moviesRouter);
app.use((_req, res) => {
  res.status(403).json({ message: 'Acceso denegado.' });
});
app.use((err, _req, res, _next) => {
  if (err.code === 'ECONNREFUSED' || err.code === 'ETIMEDOUT') return res.status(503).json({ message: 'No se pudo conectar con PostgreSQL. Inicia la base local e inténtalo de nuevo.' });
  if (err.code === '23505') return res.status(409).json({ message: 'Ese correo ya tiene una cuenta.' });
  if (err.name === 'ZodError') return res.status(400).json({ message: 'Los parámetros de la solicitud no son válidos.' });
  if ((err.status || 500) >= 500) console.error(err.message);
  res.status(err.status || 500).json({ message: err.status ? err.message : 'Ocurrió un error en el servidor.' });
});

export default app;
