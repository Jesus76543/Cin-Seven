import { Router } from 'express';
import nodemailer from 'nodemailer';
import { z } from 'zod';
import { requireAuth } from '../middleware/requireAuth.js';
import { query } from '../db/pool.js';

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

const escapeHtml = value => String(value ?? '').replace(/[&<>"']/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);
const asyncRoute = handler => (req, res, next) => Promise.resolve(handler(req, res)).catch(next);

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
