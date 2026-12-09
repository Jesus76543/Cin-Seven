import type { HttpContext } from '@adonisjs/core/http'
import Cinema from '#models/cinema'
import CinematicEvent from '#models/cinematic_event'
import Review from '#models/review'
import Notification from '#models/notification'
import Profile from '#models/profile'
import User from '#models/user'
import Ticket from '#models/ticket'
import { createEventValidator, createReviewValidator } from '#validators/cinseven_validators'

export default class CinemaFeaturesController {
  async cinemas({ response }: HttpContext) {
    const list = await Cinema.query().where('active', true).preload('halls')
    return response.ok({ cinemas: list })
  }

  async events({ response }: HttpContext) {
    const list = await CinematicEvent.query()
      .where('active', true)
      .orderBy('event_date', 'asc')
    return response.ok({ events: list })
  }

  async reviews({ params, response }: HttpContext) {
    const movieId = Number(params.movieId)
    const list = await Review.query()
      .where('movie_id', movieId)
      .orderBy('created_at', 'desc')
      .limit(50)
    return response.ok({ reviews: list })
  }

  async createReview({ authUser, request, response }: HttpContext) {
    const payload = await request.validateUsing(createReviewValidator)
    const profile = await Profile.findBy('user_id', authUser!.id)
    const review = await Review.create({
      userId: authUser!.id,
      movieId: payload.movieId,
      authorName: profile?.displayName ?? authUser!.email.split('@')[0],
      rating: payload.rating,
      comment: payload.comment,
    })
    return response.created({ review })
  }

  async notifications({ authUser, response }: HttpContext) {
    const list = await Notification.query()
      .where((q) => {
        q.whereNull('user_id')
        if (authUser) {
          q.orWhere('user_id', authUser.id)
        }
      })
      .orderBy('created_at', 'desc')
      .limit(30)
    return response.ok({ notifications: list })
  }

  async markNotificationRead({ params, response }: HttpContext) {
    const notif = await Notification.find(Number(params.id))
    if (!notif) return response.notFound({ message: 'Notificación no encontrada.' })
    notif.isRead = true
    await notif.save()
    return response.ok({ notification: notif })
  }

  async adminSummary({ response }: HttpContext) {
    const [users, tickets, events, cinemas, reviews] = await Promise.all([
      User.query().count('* as total').first(),
      Ticket.query().count('* as total').first(),
      CinematicEvent.query().count('* as total').first(),
      Cinema.query().count('* as total').first(),
      Review.query().count('* as total').first(),
    ])
    return response.ok({
      stats: {
        users: Number(users?.$extras.total ?? 0),
        tickets: Number(tickets?.$extras.total ?? 0),
        events: Number(events?.$extras.total ?? 0),
        cinemas: Number(cinemas?.$extras.total ?? 0),
        reviews: Number(reviews?.$extras.total ?? 0),
      },
    })
  }

  async adminCreateEvent({ request, response }: HttpContext) {
    const payload = await request.validateUsing(createEventValidator)
    const event = await CinematicEvent.create({
      ...payload,
      active: true,
    })
    await Notification.create({
      userId: null,
      title: `Nuevo evento: ${event.title}`,
      message: `${event.category} en ${event.venueName} el ${event.eventDate}`,
      kind: 'event',
      isRead: false,
    })
    return response.created({ event })
  }

  async adminDeleteEvent({ params, response }: HttpContext) {
    const event = await CinematicEvent.find(Number(params.id))
    if (!event) return response.notFound({ message: 'Evento no encontrado.' })
    await event.delete()
    return response.noContent()
  }
}
