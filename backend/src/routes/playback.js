import { Router } from 'express';
import { z } from 'zod';
import { query } from '../db/pool.js';
import { requireAuth } from '../middleware/requireAuth.js';

const router = Router();
const movieIdSchema = z.coerce.number().int().positive();
const progressSchema = z.object({
  positionSeconds: z.number().int().min(0).max(86_400),
  durationSeconds: z.number().int().min(0).max(86_400),
}).refine(value => value.durationSeconds === 0 || value.positionSeconds <= value.durationSeconds, 'El progreso no puede superar la duración del video.');

function asyncRoute(handler) {
  return (req, res, next) => Promise.resolve(handler(req, res)).catch(next);
}

router.get('/:movieId/available', asyncRoute(async (req, res) => {
  const movieId = movieIdSchema.parse(req.params.movieId);
  const { rows: [asset] } = await query('SELECT 1 FROM stream_assets WHERE movie_id = $1 AND enabled = true', [movieId]);
  res.set('Cache-Control', 'no-store').json({ available: Boolean(asset) });
}));

router.post('/:movieId/session', requireAuth, asyncRoute(async (req, res) => {
  const movieId = movieIdSchema.parse(req.params.movieId);
  const { rows: [asset] } = await query('SELECT stream_uid FROM stream_assets WHERE movie_id = $1 AND enabled = true', [movieId]);
  if (!asset) return res.status(404).json({ message: 'La película todavía no tiene un video autorizado.' });

  const { CLOUDFLARE_ACCOUNT_ID: accountId, CLOUDFLARE_STREAM_TOKEN: apiToken, CLOUDFLARE_CUSTOMER_CODE: customerCode } = process.env;
  if (!accountId || !apiToken || !customerCode) return res.status(503).json({ message: 'Falta configurar Cloudflare Stream en backend/.env.' });

  const response = await fetch(`https://api.cloudflare.com/client/v4/accounts/${encodeURIComponent(accountId)}/stream/${encodeURIComponent(asset.stream_uid)}/token`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${apiToken}`, 'Content-Type': 'application/json' },
    signal: AbortSignal.timeout(10_000),
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok || !payload.success || !payload.result?.token) {
    const error = new Error('Cloudflare Stream no pudo preparar la reproducción. Revisa las credenciales y el video.');
    error.status = 502;
    throw error;
  }
  res.set('Cache-Control', 'no-store').json({
    manifestUrl: `https://customer-${customerCode}.cloudflarestream.com/${payload.result.token}/manifest/video.m3u8`,
    expiresInSeconds: 3600,
  });
}));

router.get('/progress', requireAuth, asyncRoute(async (req, res) => {
  const { rows } = await query('SELECT movie_id, position_seconds, duration_seconds, updated_at FROM watch_progress WHERE user_id = $1 ORDER BY updated_at DESC', [req.user.id]);
  res.json({ results: rows.map(row => ({ movieId: row.movie_id, positionSeconds: row.position_seconds, durationSeconds: row.duration_seconds, updatedAt: row.updated_at })) });
}));

router.get('/progress/:movieId', requireAuth, asyncRoute(async (req, res) => {
  const movieId = movieIdSchema.parse(req.params.movieId);
  const { rows: [row] } = await query('SELECT position_seconds, duration_seconds FROM watch_progress WHERE user_id = $1 AND movie_id = $2', [req.user.id, movieId]);
  res.json({ positionSeconds: row?.position_seconds || 0, durationSeconds: row?.duration_seconds || 0 });
}));

router.put('/progress/:movieId', requireAuth, asyncRoute(async (req, res) => {
  const movieId = movieIdSchema.parse(req.params.movieId);
  const progress = progressSchema.parse(req.body);
  const { rows: [row] } = await query(
    `INSERT INTO watch_progress (user_id, movie_id, position_seconds, duration_seconds)
     VALUES ($1, $2, $3, $4)
     ON CONFLICT (user_id, movie_id) DO UPDATE SET position_seconds = EXCLUDED.position_seconds,
       duration_seconds = EXCLUDED.duration_seconds, updated_at = now()
     RETURNING movie_id, position_seconds, duration_seconds, updated_at`,
    [req.user.id, movieId, progress.positionSeconds, progress.durationSeconds],
  );
  res.json({ movieId: row.movie_id, positionSeconds: row.position_seconds, durationSeconds: row.duration_seconds, updatedAt: row.updated_at });
}));

export default router;
