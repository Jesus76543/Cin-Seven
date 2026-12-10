import nodemailer from 'nodemailer'
import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import Ticket from '#models/ticket'
import User from '#models/user'
import Notification from '#models/notification'
import { createTicketValidator, ticketEmailValidator } from '#validators/cinseven_validators'

function mapTicket(row: Ticket) {
  return {
    code: row.code,
    eventKey: row.eventKey,
    movieId: row.movieId,
    title: row.title,
    poster: row.poster,
    date: row.screeningDate,
    time: row.screeningTime,
    venue: row.venue,
    venueShort: row.venueShort,
    venueAddress: row.venueAddress,
    hall: row.hall,
    format: row.format,
    seats: row.seats || [],
    price: row.price,
    total: row.total,
    demo: true,
    customerEmail: row.customerEmail,
    payment: {
      method: row.paymentMethod,
      status: row.paymentStatus,
      reference: row.paymentReference,
    },
    createdAt: row.createdAt?.toISO() ?? new Date().toISOString(),
    emailStatus: 'sent',
  }
}

export default class TicketsController {
  async occupied({ request, response }: HttpContext) {
    const eventKey = String(request.qs().eventKey || '').trim()
    if (!eventKey) {
      return response.badRequest({ message: 'Falta eventKey.' })
    }
    const rows = await db
      .from('ticket_seats')
      .where('event_key', eventKey)
      .orderBy('seat_id', 'asc')
      .select('seat_id')

    return response.ok({
      eventKey,
      occupiedSeats: rows.map((r) => r.seat_id),
    })
  }

  async mine({ authUser, response }: HttpContext) {
    const tickets = await Ticket.query()
      .where('user_id', authUser!.id)
      .orderBy('created_at', 'desc')
      .limit(100)

    return response.ok({ tickets: tickets.map(mapTicket) })
  }

  async store({ authUser, request, response }: HttpContext) {
    const payload = await request.validateUsing(createTicketValidator)
    const uniqueSeats = [...new Set(payload.seats)]
    if (uniqueSeats.length !== payload.seats.length) {
      return response.badRequest({ message: 'No puedes repetir asientos en la misma compra.' })
    }

    const account = await User.find(authUser!.id)
    if (!account) {
      return response.notFound({ message: 'No se encontró tu cuenta de usuario.' })
    }

    const venueShort =
      (payload.venueShort || payload.venue.replace('CIN SEVEN · ', '')).trim() || 'CIN SEVEN'

    try {
      const created = await db.transaction(async (trx) => {
        const conflict = await trx
          .from('ticket_seats')
          .where('event_key', payload.eventKey)
          .whereIn('seat_id', uniqueSeats)
          .forUpdate()
          .select('seat_id')

        if (conflict.length > 0) {
          const err = new Error('SEATS_TAKEN') as Error & { isSeatConflict?: boolean }
          err.isSeatConflict = true
          throw err
        }

        const ticket = new Ticket()
        ticket.useTransaction(trx)
        ticket.fill({
          userId: account.id,
          code: payload.code,
          eventKey: payload.eventKey,
          movieId: payload.movieId,
          title: payload.title,
          poster: payload.poster ?? null,
          screeningDate: payload.date,
          screeningTime: payload.time,
          venue: payload.venue,
          venueShort,
          venueAddress: payload.venueAddress ?? '',
          hall: payload.hall,
          format: payload.format ?? '',
          seats: uniqueSeats,
          price: payload.price,
          total: payload.total,
          customerEmail: account.email,
          paymentMethod: payload.payment.method ?? 'Tarjeta de prueba',
          paymentStatus: payload.payment.status ?? 'APROBADO',
          paymentReference: payload.payment.reference,
        })
        await ticket.save()

        await trx.table('ticket_seats').insert(
          uniqueSeats.map((seatId) => ({
            event_key: payload.eventKey,
            seat_id: seatId,
            ticket_id: ticket.id,
          }))
        )

        return ticket
      })

      await Notification.create({
        userId: account.id,
        title: `Boleto confirmado · ${payload.title}`,
        message: `${venueShort} · ${payload.hall} · ${payload.date} ${payload.time} · Asientos: ${uniqueSeats.join(', ')}`,
        kind: 'ticket',
        isRead: false,
      })

      return response.created({ ticket: mapTicket(created) })
    } catch (err: unknown) {
      const e = err as { isSeatConflict?: boolean; code?: string; message?: string }
      if (e.isSeatConflict || e.code === 'ER_DUP_ENTRY') {
        const rows = await db
          .from('ticket_seats')
          .where('event_key', payload.eventKey)
          .orderBy('seat_id', 'asc')
          .select('seat_id')
        return response.conflict({
          message:
            'Uno o más asientos ya fueron ocupados. Actualizamos la sala para que elijas otros.',
          code: 'SEATS_TAKEN',
          occupiedSeats: rows.map((r) => r.seat_id),
        })
      }
      throw err
    }
  }

  async email({ authUser, request, response }: HttpContext) {
    const { code } = await request.validateUsing(ticketEmailValidator)
    const { MAIL_HOST, MAIL_PORT, MAIL_USER, MAIL_PASS } = process.env
    if (!MAIL_HOST || !MAIL_PORT || !MAIL_USER || !MAIL_PASS || MAIL_PASS.includes('PEGA_AQUI')) {
      return response.serviceUnavailable({
        message: 'El envío por correo necesita configuración SMTP en backend/.env.',
      })
    }

    const account = await User.find(authUser!.id)
    if (!account) {
      return response.notFound({ message: 'No se encontró el correo de tu cuenta.' })
    }

    const ticket = await Ticket.query()
      .where('code', code)
      .where('user_id', account.id)
      .first()
    if (!ticket) return response.notFound({ message: 'No se encontró el boleto de tu cuenta.' })

    const transporter = nodemailer.createTransport({
      host: MAIL_HOST,
      port: Number(MAIL_PORT),
      secure: String(process.env.MAIL_SECURE).toLowerCase() === 'true',
      auth: { user: MAIL_USER, pass: MAIL_PASS },
    })

    await transporter.sendMail({
      from: `CIN SEVEN <${MAIL_USER}>`,
      to: account.email,
      subject: `Tus boletos CIN SEVEN · ${ticket.title}`,
      text: `¡Tu noche de cine está lista!\n\n${ticket.title}\n${ticket.screeningDate} · ${ticket.screeningTime}\n${ticket.venue} · ${ticket.hall}\nAsientos: ${ticket.seats.join(', ')}\nTotal de prueba: $${ticket.total} MXN\nBoleto: ${ticket.code}\nReferencia: ${ticket.paymentReference}`,
    })

    return response.ok({ sent: true, sentTo: account.email })
  }
}
