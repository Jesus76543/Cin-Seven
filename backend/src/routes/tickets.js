import { Router } from 'express';
import nodemailer from 'nodemailer';
import { z } from 'zod';
import { requireAuth } from '../middleware/requireAuth.js';
import { query, withTransaction } from '../db/pool.js';

const router = Router();
const ticketSchema = z.object({
  title: z.string().trim().min(1).max(200),
  poster: z.string().max(300).nullable().optional(),
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  time: z.string().regex(/^\d{2}:\d{2}$/),
  venue: z.string().trim().min(1).max(120),
  venueAddress: z.string().trim().max(200).optional(),
  hall: z.string().trim().min(1).max(100),
  format: z.string().trim().max(120).optional(),
  seats: z.array(z.string().regex(/^[A-Z]\d{1,2}$/)).min(1).max(6),
  total: z.number().int().nonnegative().max(100000),
  code: z.string().regex(/^CS[A-Z0-9]+$/),
  payment: z.object({ reference: z.string().regex(/^C7PAY[A-Z0-9]+$/) }),
});

const createTicketSchema = z.object({
  code: z.string().regex(/^CS[A-Z0-9]+$/),
  eventKey: z.string().trim().min(1).max(200),
  movieId: z.number().int().nonnegative(),
  title: z.string().trim().min(1).max(200),
  poster: z.string().max(300).nullable().optional(),
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  time: z.string().regex(/^\d{2}:\d{2}$/),
  venue: z.string().trim().min(1).max(120),
  venueShort: z.string().trim().max(60).optional(),
  venueAddress: z.string().trim().max(200).optional(),
  hall: z.string().trim().min(1).max(100),
  format: z.string().trim().max(120).optional(),
  seats: z
    .array(z.string().regex(/^[A-Z]\d{1,2}$/))
    .min(1)
    .max(6)
    .refine(arr => new Set(arr).size === arr.length, {
      message: 'No puedes repetir asientos en la misma compra.',
    }),
  price: z.number().int().nonnegative().max(100000),
  total: z.number().int().nonnegative().max(100000),
  payment: z.object({
    method: z.string().trim().min(1).max(60).optional(),
    status: z.string().trim().min(1).max(40).optional(),
    reference: z.string().regex(/^C7PAY[A-Z0-9]+$/),
  }),
});

const occupiedQuerySchema = z.object({
  eventKey: z.string().trim().min(1).max(200),
});

function mapTicketRow(row) {
  return {
    code: row.code,
    eventKey: row.event_key,
    movieId: row.movie_id,
    title: row.title,
    poster: row.poster,
    date: row.screening_date,
    time: row.screening_time,
    venue: row.venue,
    venueShort: row.venue_short,
    venueAddress: row.venue_address,
    hall: row.hall,
    format: row.format,
    seats: row.seats || [],
    price: row.price,
    total: row.total,
    demo: true,
    customerEmail: row.customer_email,
    payment: {
      method: row.payment_method,
      status: row.payment_status,
      reference: row.payment_reference,
    },
    createdAt: row.created_at instanceof Date ? row.created_at.toISOString() : String(row.created_at),
    emailStatus: 'sent',
  };
}

const escapeHtml = value => String(value ?? '').replace(/[&<>"']/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);
const asyncRoute = handler => (req, res, next) => Promise.resolve(handler(req, res)).catch(next);

router.get('/occupied', asyncRoute(async (req, res) => {
  const { eventKey } = occupiedQuerySchema.parse(req.query);
  const { rows } = await query(
    'SELECT seat_id FROM ticket_seats WHERE event_key = $1 ORDER BY seat_id',
    [eventKey],
  );
  res.json({
    eventKey,
    occupiedSeats: rows.map(row => row.seat_id),
  });
}));

router.get('/mine', requireAuth, asyncRoute(async (req, res) => {
  const { rows } = await query(
    'SELECT * FROM tickets WHERE user_id = $1 ORDER BY created_at DESC LIMIT 100',
    [req.user.id],
  );
  res.json({ tickets: rows.map(mapTicketRow) });
}));

router.post('/', requireAuth, asyncRoute(async (req, res) => {
  const ticket = createTicketSchema.parse(req.body);
  const { rows: [account] } = await query('SELECT email FROM users WHERE id = $1', [req.user.id]);
  if (!account?.email) {
    return res.status(404).json({ message: 'No se encontró tu cuenta de usuario.' });
  }

  const venueShort = (ticket.venueShort || ticket.venue.replace('CIN SEVEN · ', '')).trim() || 'CIN SEVEN';

  try {
    const inserted = await withTransaction(async client => {
      const conflict = await client.query(
        'SELECT seat_id FROM ticket_seats WHERE event_key = $1 AND seat_id = ANY($2::text[]) FOR UPDATE',
        [ticket.eventKey, ticket.seats],
      );
      if (conflict.rows.length > 0) {
        const err = new Error('Asientos ocupados');
        err.isSeatConflict = true;
        throw err;
      }

      const { rows: [row] } = await client.query(
        `INSERT INTO tickets (
          user_id, code, event_key, movie_id, title, poster,
          screening_date, screening_time, venue, venue_short, venue_address,
          hall, format, seats, price, total, customer_email,
          payment_method, payment_status, payment_reference
        ) VALUES (
          $1, $2, $3, $4, $5, $6,
          $7, $8, $9, $10, $11,
          $12, $13, $14, $15, $16, $17,
          $18, $19, $20
        ) RETURNING *`,
        [
          req.user.id,
          ticket.code,
          ticket.eventKey,
          ticket.movieId,
          ticket.title,
          ticket.poster ?? null,
          ticket.date,
          ticket.time,
          ticket.venue,
          venueShort,
          ticket.venueAddress ?? '',
          ticket.hall,
          ticket.format ?? '',
          ticket.seats,
          ticket.price,
          ticket.total,
          account.email,
          ticket.payment.method ?? 'Tarjeta de prueba',
          ticket.payment.status ?? 'APROBADO',
          ticket.payment.reference,
        ],
      );

      await client.query(
        'INSERT INTO ticket_seats (event_key, seat_id, ticket_id) SELECT $1, unnest($2::text[]), $3',
        [ticket.eventKey, ticket.seats, row.id],
      );

      return row;
    });

    return res.status(201).json({ ticket: mapTicketRow(inserted) });
  } catch (err) {
    if (err.isSeatConflict || (err.code === '23505' && err.constraint !== 'tickets_code_key')) {
      const { rows } = await query(
        'SELECT seat_id FROM ticket_seats WHERE event_key = $1 ORDER BY seat_id',
        [ticket.eventKey],
      );
      return res.status(409).json({
        message: 'Uno o más asientos ya fueron ocupados. Actualizamos la sala para que elijas otros.',
        code: 'SEATS_TAKEN',
        occupiedSeats: rows.map(row => row.seat_id),
      });
    }
    if (err.code === '23505' && err.constraint === 'tickets_code_key') {
      return res.status(409).json({ message: 'Este boleto ya fue registrado.' });
    }
    throw err;
  }
}));

router.post('/email', requireAuth, asyncRoute(async (req, res) => {
  const ticket = ticketSchema.parse(req.body);
  const { MAIL_HOST, MAIL_PORT, MAIL_USER, MAIL_PASS } = process.env;
  if (!MAIL_HOST || !MAIL_PORT || !MAIL_USER || !MAIL_PASS || MAIL_PASS.includes('PEGA_AQUI')) {
    return res.status(503).json({ message: 'El envío por correo necesita configuración SMTP en backend/.env.' });
  }
  const { rows: [account] } = await query('SELECT email FROM users WHERE id = $1', [req.user.id]);
  if (!account?.email) return res.status(404).json({ message: 'No se encontró el correo de tu cuenta.' });
  const transporter = nodemailer.createTransport({
    host: MAIL_HOST,
    port: Number(MAIL_PORT),
    secure: String(process.env.MAIL_SECURE).toLowerCase() === 'true',
    auth: { user: MAIL_USER, pass: MAIL_PASS },
  });
  const screeningDate = new Intl.DateTimeFormat('es-MX', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' }).format(new Date(`${ticket.date}T12:00:00Z`));
  const posterUrl = ticket.poster ? `https://image.tmdb.org/t/p/w500${encodeURIComponent(ticket.poster.replace(/^\//, ''))}` : '';
  const seatList = ticket.seats.map(escapeHtml).join(', ');
  await transporter.sendMail({
    from: `CIN SEVEN <${MAIL_USER}>`,
    to: account.email,
    subject: `Tus boletos CIN SEVEN · ${ticket.title}`,
    text: `¡Tu noche de cine está lista!\n\n${ticket.title}\n${screeningDate} · ${ticket.time}\n${ticket.venue} · ${ticket.hall}\nAsientos: ${ticket.seats.join(', ')}\n${ticket.format || ''}\nTotal de prueba: $${ticket.total} MXN\nBoleto: ${ticket.code}\nReferencia: ${ticket.payment.reference}\n\nPago de prueba: no se realizó ningún cargo. Código de referencia; no es una entrada validable en cine.`,
    html: `<div style="margin:0;background:#09090d;padding:32px 16px;color:#f7f4f4;font-family:Arial,sans-serif"><div style="max-width:560px;margin:auto;overflow:hidden;border:1px solid #3c2026;border-radius:16px;background:#121114"><div style="height:220px;background:#211319 ${posterUrl ? `url('${escapeHtml(posterUrl)}') center 34%/cover` : ''};display:flex;align-items:end"><div style="width:100%;padding:24px;background:linear-gradient(transparent,rgba(0,0,0,.9))"><div style="color:#ff4558;font-size:12px;font-weight:bold;letter-spacing:3px">CIN SEVEN · TAQUILLA</div><h1 style="margin:10px 0 0;font-size:28px">${escapeHtml(ticket.title)}</h1></div></div><div style="padding:24px"><div style="color:#bbb1b4;font-size:12px;letter-spacing:1px">BOLETO DIGITAL · REFERENCIA ${escapeHtml(ticket.code)}</div><div style="display:grid;grid-template-columns:1fr 1fr;gap:18px;margin:24px 0"><div><small style="color:#ff6574">FECHA Y HORA</small><div style="margin-top:6px">${escapeHtml(screeningDate)} · ${escapeHtml(ticket.time)}</div></div><div><small style="color:#ff6574">ASIENTOS</small><div style="margin-top:6px">${seatList}</div></div><div><small style="color:#ff6574">COMPLEJO Y SALA</small><div style="margin-top:6px">${escapeHtml(ticket.venue)} · ${escapeHtml(ticket.hall)}</div></div><div><small style="color:#ff6574">FORMATO</small><div style="margin-top:6px">${escapeHtml(ticket.format || 'Función CIN SEVEN')}</div></div></div><div style="border-top:1px solid #34292c;padding-top:16px">${escapeHtml(ticket.venueAddress || '')}<div style="margin-top:10px;color:#ff6574;font-weight:bold">Total de prueba: $${ticket.total} MXN</div><div style="margin-top:8px;color:#aaa;font-size:12px">Referencia de pago: ${escapeHtml(ticket.payment.reference)}</div></div><div style="margin-top:20px;padding:14px;border-radius:8px;background:#21191b;color:#d8c9cb;font-size:12px;line-height:1.6">Pago de prueba: no se realizó ningún cargo. Este correo contiene tu boleto visual y código de referencia; el código no valida entradas en un cine real.</div></div></div></div>`,
  });
  res.json({ sent: true, sentTo: account.email });
}));

export default router;
