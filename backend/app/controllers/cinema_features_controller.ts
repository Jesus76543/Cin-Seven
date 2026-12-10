import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import Cinema from '#models/cinema'
import CinematicEvent from '#models/cinematic_event'
import Review from '#models/review'
import Notification from '#models/notification'
import Profile from '#models/profile'
import Screening from '#models/screening'
import ManagedMovie from '#models/managed_movie'
import { createReviewValidator } from '#validators/cinseven_validators'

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

  async managedMovies({ response }: HttpContext) {
    const movies = await ManagedMovie.query().where('active', true).orderBy('release_date', 'asc')
    return response.ok({ movies })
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
    const readRows = await db.from('notification_reads').where('user_id', authUser!.id).select('notification_id')
    const readIds = new Set(readRows.map((r) => Number(r.notification_id)))
    const list = await Notification.query()
      .where((q) => {
        q.whereNull('user_id')
        if (authUser) {
          q.orWhere('user_id', authUser.id)
        }
      })
      .orderBy('created_at', 'desc')
      .limit(30)
    return response.ok({ notifications: list.map((n) => ({ ...n.serialize(), isRead: readIds.has(n.id) })) })
  }

  async markNotificationRead({ authUser, params, response }: HttpContext) {
    const notif = await Notification.find(Number(params.id))
    if (!notif) return response.notFound({ message: 'Notificación no encontrada.' })
    const owns = notif.userId === null || notif.userId === authUser!.id
    if (!owns) return response.notFound({ message: 'Notificación no encontrada.' })
    try {
      await db.table('notification_reads').insert({
        user_id: authUser!.id,
        notification_id: notif.id,
      })
    } catch (error) {
      // A repeated read is idempotent; the composite primary key handles races.
      if ((error as { code?: string }).code !== 'ER_DUP_ENTRY') throw error
    }
    return response.ok({ notification: { ...notif.serialize(), isRead: true } })
  }

  async screenings({ request, response }: HttpContext) {
    const query = Screening.query().where('active', true).preload('cinema').preload('hall')
    const movieId = Number(request.qs().movieId)
    const date = String(request.qs().date ?? '')
    const cinemaId = Number(request.qs().cinemaId)
    if (Number.isFinite(movieId) && movieId > 0) query.where('movie_id', movieId)
    if (/^\d{4}-\d{2}-\d{2}$/.test(date)) query.where('screening_date', date)
    if (Number.isFinite(cinemaId) && cinemaId > 0) query.where('cinema_id', cinemaId)
    const results = await query.orderBy('screening_date').orderBy('screening_time')
    return response.ok({ screenings: results })
  }
}
