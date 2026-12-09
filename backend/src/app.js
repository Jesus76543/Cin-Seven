import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import authRouter from './routes/auth.js';
import moviesRouter from './routes/movies.js';
import playbackRouter from './routes/playback.js';
import ticketsRouter from './routes/tickets.js';
import { query } from './db/pool.js';

const app = express();
app.use(helmet());
app.use(cors({ origin: process.env.CLIENT_ORIGIN?.split(',') || 'http://localhost:5173' }));
app.use(express.json({ limit: '20kb' }));
app.use('/api', rateLimit({ windowMs: 60_000, limit: 100, standardHeaders: 'draft-7', legacyHeaders: false }));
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
app.use((err, _req, res, _next) => {
  if (err.code === 'ECONNREFUSED' || err.code === 'ETIMEDOUT') return res.status(503).json({ message: 'No se pudo conectar con PostgreSQL. Inicia la base local e inténtalo de nuevo.' });
  if (err.code === '23505') return res.status(409).json({ message: 'Ese correo ya tiene una cuenta.' });
  if (err.name === 'ZodError') return res.status(400).json({ message: 'Los parámetros de la solicitud no son válidos.' });
  if ((err.status || 500) >= 500) console.error(err.message);
  res.status(err.status || 500).json({ message: err.status ? err.message : 'Ocurrió un error en el servidor.' });
});

export default app;
