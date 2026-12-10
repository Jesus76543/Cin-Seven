import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import Ticket from '#models/ticket'
import User from '#models/user'
import Profile from '#models/profile'
import Notification from '#models/notification'
import { isMailerConfigured, sendCinSevenEmail } from '#services/mailer'
import {
  ticketCheckedInEmail,
  ticketConfirmationEmail,
} from '#services/email_templates'
import {
  createTicketValidator,
  scanTicketValidator,
  ticketEmailValidator,
} from '#validators/cinseven_validators'

function normalizeScannedCode(raw: string): string {
  let code = raw.trim().toUpperCase()
  if (code.startsWith('CIN7:')) {
    code = code.slice(5).trim()
  }
  const dashIdx = code.indexOf('-')
  if (dashIdx > 0) {
    code = code.slice(0, dashIdx).trim()
  }
  return code
}

function mapTicket(row: Ticket, checkedInByName?: string | null) {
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
    status: row.status || 'active',
    checkedInAt: row.checkedInAt?.toISO() ?? null,
    checkedInByName: checkedInByName ?? null,
    payment: {
      method: row.paymentMethod,
      status: row.paymentStatus,
      reference: row.paymentReference,
    },
    createdAt: row.createdAt?.toISO() ?? new Date().toISOString(),
    emailStatus: 'sent',
  }
}

async function resolveProfileNames(userIds: Array<number | null | undefined>) {
  const uniqueIds = [...new Set(userIds.filter((id): id is number => typeof id === 'number' && id > 0))]
  const nameMap = new Map<number, string>()
  if (uniqueIds.length === 0) return nameMap
  const profiles = await Profile.query().whereIn('user_id', uniqueIds)
  for (const profile of profiles) {
    nameMap.set(profile.userId, profile.displayName)
  }
  return nameMap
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
      .where('status', 'active')
      .orderBy('created_at', 'desc')
      .limit(100)

    return response.ok({
      tickets: tickets.map((t) => mapTicket(t, null)),
    })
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
          status: 'active',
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

      if (isMailerConfigured()) {
        const rendered = ticketConfirmationEmail({
          title: created.title,
          poster: created.poster,
          date: created.screeningDate,
          time: created.screeningTime,
          venue: created.venue,
          venueAddress: created.venueAddress,
          hall: created.hall,
          format: created.format,
          seats: created.seats,
          total: created.total,
          code: created.code,
          paymentReference: created.paymentReference,
        })
        sendCinSevenEmail({ to: account.email, ...rendered }).catch(() => {})
      }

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
    if (!isMailerConfigured()) {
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

    try {
      const rendered = ticketConfirmationEmail({
        title: ticket.title,
        poster: ticket.poster,
        date: ticket.screeningDate,
        time: ticket.screeningTime,
        venue: ticket.venue,
        venueAddress: ticket.venueAddress,
        hall: ticket.hall,
        format: ticket.format,
        seats: ticket.seats,
        total: ticket.total,
        code: ticket.code,
        paymentReference: ticket.paymentReference,
      })
      await sendCinSevenEmail({
        to: account.email,
        ...rendered,
      })
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : 'Error SMTP'
      const hint = msg.includes('534') || msg.includes('535') || msg.includes('InvalidSecondFactor')
        ? 'Gmail requiere una Contraseña de Aplicación de 16 caracteres en MAIL_PASS (backend/.env).'
        : `No se pudo enviar el correo: ${msg}`
      return response.serviceUnavailable({ message: hint })
    }

    return response.ok({ sent: true, sentTo: account.email })
  }

  async scan({ authUser, request, response }: HttpContext) {
    const payload = await request.validateUsing(scanTicketValidator)
    const normalizedCode = normalizeScannedCode(payload.code)

    if (!normalizedCode) {
      return response.notFound({
        valid: false,
        status: 'not_found',
        message: 'Código QR no válido.',
      })
    }

    const staffProfile = await Profile.findBy('user_id', authUser!.id)
    const currentStaffName = staffProfile?.displayName ?? authUser!.email.split('@')[0]

    const result = await db.transaction(async (trx) => {
      const locked = await trx
        .from('tickets')
        .where('code', normalizedCode)
        .forUpdate()
        .first()

      if (!locked) {
        return { outcome: 'not_found' as const }
      }

      if (locked.status === 'used') {
        return {
          outcome: 'already_used' as const,
          ticketId: Number(locked.id),
          checkedInBy: locked.checked_in_by ? Number(locked.checked_in_by) : null,
        }
      }

      await trx
        .from('tickets')
        .where('id', locked.id)
        .update({
          status: 'used',
          checked_in_at: new Date(),
          checked_in_by: authUser!.id,
        })

      return {
        outcome: 'registered' as const,
        ticketId: Number(locked.id),
        userId: Number(locked.user_id),
        title: String(locked.title),
      }
    })

    if (result.outcome === 'not_found') {
      return response.notFound({
        valid: false,
        status: 'not_found',
        message: 'Código QR no encontrado en CIN SEVEN.',
      })
    }

    const ticketModel = await Ticket.find(result.ticketId)
    if (!ticketModel) {
      return response.notFound({
        valid: false,
        status: 'not_found',
        message: 'Código QR no encontrado en CIN SEVEN.',
      })
    }

    if (result.outcome === 'already_used') {
      const staffNames = await resolveProfileNames([result.checkedInBy])
      const checkedInByName = result.checkedInBy
        ? staffNames.get(result.checkedInBy) ?? null
        : null
      const mapped = mapTicket(ticketModel, checkedInByName)
      return response.conflict({
        valid: false,
        status: 'already_used',
        message: 'Este boleto ya fue registrado y caducó.',
        checkedInAt: mapped.checkedInAt,
        checkedInByName,
        ticket: mapped,
      })
    }

    await Notification.create({
      userId: result.userId,
      title: `Boleto registrado · ${result.title}`,
      message: 'Tu acceso fue validado en puerta. ¡Disfruta la función!',
      kind: 'ticket',
      isRead: false,
    })

    if (isMailerConfigured() && ticketModel.customerEmail) {
      const rendered = ticketCheckedInEmail({
        title: ticketModel.title,
        venue: ticketModel.venue,
        hall: ticketModel.hall,
        seats: ticketModel.seats || [],
        code: ticketModel.code,
        checkedInByName: currentStaffName,
      })
      sendCinSevenEmail({ to: ticketModel.customerEmail, ...rendered }).catch(() => {})
    }

    const mapped = mapTicket(ticketModel, currentStaffName)
    return response.ok({
      valid: true,
      status: 'registered',
      message: 'Acceso autorizado. Boleto registrado y marcado como usado.',
      checkedInAt: mapped.checkedInAt,
      checkedInByName: currentStaffName,
      ticket: mapped,
    })
  }

  async recentScans({ response }: HttpContext) {
    const startOfToday = new Date()
    startOfToday.setHours(0, 0, 0, 0)

    const [scans, todayRow] = await Promise.all([
      Ticket.query()
        .where('status', 'used')
        .orderBy('checked_in_at', 'desc')
        .limit(50),
      db
        .from('tickets')
        .where('status', 'used')
        .where('checked_in_at', '>=', startOfToday)
        .count('* as cnt')
        .first(),
    ])

    const staffNames = await resolveProfileNames(scans.map((t) => t.checkedInBy))
    return response.ok({
      todayCount: Number(todayRow?.cnt ?? 0),
      scans: scans.map((t) =>
        mapTicket(t, t.checkedInBy ? staffNames.get(t.checkedInBy) ?? null : null)
      ),
    })
  }
}
