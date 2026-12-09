import { Router } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { OAuth2Client } from 'google-auth-library';
import { randomBytes } from 'node:crypto';
import { z } from 'zod';
import { query, withTransaction } from '../db/pool.js';
import { requireAuth } from '../middleware/requireAuth.js';

const router = Router();
const registerSchema = z.object({
  email: z.string().trim().email().max(254).transform(value => value.toLowerCase()),
  password: z.string().min(8).max(72),
  displayName: z.string().trim().min(2).max(40),
});
const loginSchema = z.object({ email: z.string().trim().email().max(254).transform(value => value.toLowerCase()), password: z.string().min(1).max(72) });
const favoriteSchema = z.object({ movieId: z.coerce.number().int().positive(), movieTitle: z.string().trim().min(1).max(200), posterPath: z.string().max(300).nullable().optional() });
const googleSchema = z.object({ credential: z.string().min(1).max(5000) });

function asyncRoute(handler) {
  return (req, res, next) => Promise.resolve(handler(req, res)).catch(next);
}

function issueToken(userId) {
  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
    const error = new Error('JWT_SECRET debe configurarse con al menos 32 caracteres.');
    error.status = 503;
    throw error;
  }
  return jwt.sign({}, process.env.JWT_SECRET, { subject: String(userId), algorithm: 'HS256', expiresIn: '7d' });
}

router.post('/register', asyncRoute(async (req, res) => {
  const input = registerSchema.parse(req.body);
  const passwordHash = await bcrypt.hash(input.password, 12);
  const created = await withTransaction(async client => {
    const { rows: [user] } = await client.query('INSERT INTO users (email, password_hash) VALUES ($1, $2) RETURNING id, email, created_at', [input.email, passwordHash]);
    const { rows: [profile] } = await client.query('INSERT INTO profiles (user_id, display_name) VALUES ($1, $2) RETURNING id, display_name', [user.id, input.displayName]);
    return { user, profile };
  });
  res.status(201).json({ token: issueToken(created.user.id), user: { id: String(created.user.id), email: created.user.email, profile: { id: String(created.profile.id), displayName: created.profile.display_name } } });
}));

router.post('/login', asyncRoute(async (req, res) => {
  const input = loginSchema.parse(req.body);
  const { rows: [user] } = await query('SELECT id, email, password_hash FROM users WHERE email = $1', [input.email]);
  if (!user || !(await bcrypt.compare(input.password, user.password_hash))) return res.status(401).json({ message: 'Correo o contraseña incorrectos.' });
  const { rows: [profile] } = await query('SELECT id, display_name FROM profiles WHERE user_id = $1 ORDER BY id LIMIT 1', [user.id]);
  res.json({ token: issueToken(user.id), user: { id: String(user.id), email: user.email, profile: profile ? { id: String(profile.id), displayName: profile.display_name } : null } });
}));

router.post('/google', asyncRoute(async (req, res) => {
  const { credential } = googleSchema.parse(req.body);
  if (!process.env.GOOGLE_CLIENT_ID) return res.status(503).json({ message: 'Configura GOOGLE_CLIENT_ID para habilitar el acceso con Google.' });
  const googleClient = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);
  let payload;
  try {
    const ticket = await googleClient.verifyIdToken({ idToken: credential, audience: process.env.GOOGLE_CLIENT_ID });
    payload = ticket.getPayload();
  } catch {
    return res.status(401).json({ message: 'No se pudo verificar tu cuenta de Google. Inténtalo de nuevo.' });
  }
  if (!payload?.email || payload.email_verified !== true) return res.status(401).json({ message: 'Google no confirmó el correo de esta cuenta.' });
  const email = payload.email.toLowerCase();
  const displayName = (payload.name || email.split('@')[0]).trim().slice(0, 40) || 'Cineasta';
  const passwordHash = await bcrypt.hash(randomBytes(32).toString('hex'), 12);
  const { user, profile } = await withTransaction(async client => {
    await client.query('INSERT INTO users (email, password_hash) VALUES ($1, $2) ON CONFLICT (email) DO NOTHING', [email, passwordHash]);
    const { rows: [account] } = await client.query('SELECT id, email FROM users WHERE email = $1', [email]);
    const { rows: existingProfiles } = await client.query('SELECT id, display_name FROM profiles WHERE user_id = $1 ORDER BY id LIMIT 1', [account.id]);
    const existingProfile = existingProfiles[0];
    const profile = existingProfile || (await client.query('INSERT INTO profiles (user_id, display_name) VALUES ($1, $2) RETURNING id, display_name', [account.id, displayName])).rows[0];
    return { user: account, profile };
  });
  res.json({ token: issueToken(user.id), user: { id: String(user.id), email: user.email, profile: { id: String(profile.id), displayName: profile.display_name } } });
}));

router.get('/me', requireAuth, asyncRoute(async (req, res) => {
  const { rows: [user] } = await query('SELECT id, email, created_at FROM users WHERE id = $1', [req.user.id]);
  if (!user) return res.status(404).json({ message: 'No se encontró la cuenta.' });
  const { rows: profiles } = await query('SELECT id, display_name, created_at FROM profiles WHERE user_id = $1 ORDER BY id', [user.id]);
  res.json({ user: { id: String(user.id), email: user.email, createdAt: user.created_at, profiles: profiles.map(profile => ({ id: String(profile.id), displayName: profile.display_name, createdAt: profile.created_at })) } });
}));

router.get('/favorites', requireAuth, asyncRoute(async (req, res) => {
  const { rows } = await query('SELECT movie_id, movie_title, poster_path, created_at FROM favorites WHERE user_id = $1 ORDER BY created_at DESC', [req.user.id]);
  res.json({ results: rows.map(row => ({ id: row.movie_id, title: row.movie_title, poster_path: row.poster_path, created_at: row.created_at })) });
}));

router.post('/favorites', requireAuth, asyncRoute(async (req, res) => {
  const favorite = favoriteSchema.parse(req.body);
  await query('INSERT INTO favorites (user_id, movie_id, movie_title, poster_path) VALUES ($1, $2, $3, $4) ON CONFLICT (user_id, movie_id) DO NOTHING', [req.user.id, favorite.movieId, favorite.movieTitle, favorite.posterPath || null]);
  res.status(201).json({ message: 'Película agregada a favoritos.' });
}));

router.delete('/favorites/:movieId', requireAuth, asyncRoute(async (req, res) => {
  const movieId = z.coerce.number().int().positive().parse(req.params.movieId);
  await query('DELETE FROM favorites WHERE user_id = $1 AND movie_id = $2', [req.user.id, movieId]);
  res.status(204).end();
}));

export default router;
