import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import Cinema from '#models/cinema'
import CinematicEvent from '#models/cinematic_event'
import Review from '#models/review'
import Notification from '#models/notification'
import Profile from '#models/profile'
import Screening from '#models/screening'
import Hall from '#models/hall'
import ManagedMovie from '#models/managed_movie'
import {
  createEventValidator,
  createHallValidator,
  createManagedMovieValidator,
  createReviewValidator,
  createScreeningValidator,
  updateHallValidator,
  updateManagedMovieValidator,
} from '#validators/cinseven_validators'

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

  async adminMovies({ response }: HttpContext) {
    const movies = await ManagedMovie.query().orderBy('created_at', 'desc')
    return response.ok({ movies })
  }

  async adminCreateMovie({ request, response }: HttpContext) {
    const payload = await request.validateUsing(createManagedMovieValidator)
    try {
      const movie = await ManagedMovie.create({ ...payload, active: true })
      return response.created({ movie })
    } catch (error) {
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') {
        return response.conflict({ message: 'Ese título de TMDB ya está en el catálogo administrado.' })
      }
      throw error
    }
  }

  async adminUpdateMovie({ params, request, response }: HttpContext) {
    const movie = await ManagedMovie.find(Number(params.id))
    if (!movie) return response.notFound({ message: 'Película no encontrada.' })
    const payload = await request.validateUsing(updateManagedMovieValidator)
    movie.merge({ ...payload, releaseDate: payload.releaseDate ?? null, posterPath: payload.posterPath ?? null })
    await movie.save()
    return response.ok({ movie })
  }

  async adminDeleteMovie({ params, response }: HttpContext) {
    const movie = await ManagedMovie.find(Number(params.id))
    if (!movie) return response.notFound({ message: 'Película no encontrada.' })
    await movie.delete()
    return response.noContent()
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

  async adminScreenings({ response }: HttpContext) {
    const results = await Screening.query().preload('cinema').preload('hall').orderBy('screening_date').orderBy('screening_time')
    return response.ok({ screenings: results })
  }

  async adminCreateScreening({ request, response }: HttpContext) {
    const payload = await request.validateUsing(createScreeningValidator)
    const hall = await Hall.query().where('id', payload.hallId).where('cinema_id', payload.cinemaId).first()
    if (!hall) return response.badRequest({ message: 'La sala no pertenece al cine seleccionado.' })
    try {
      const screening = await Screening.create({ ...payload, active: true })
      return response.created({ screening })
    } catch (error) {
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') {
        return response.conflict({ message: 'Esa sala ya tiene una función a esa hora.' })
      }
      throw error
    }
  }

  async adminDeleteScreening({ params, response }: HttpContext) {
    const screening = await Screening.find(Number(params.id))
    if (!screening) return response.notFound({ message: 'Función no encontrada.' })
    await screening.delete()
    return response.noContent()
  }

  async adminUpdateHall({ params, request, response }: HttpContext) {
    const hall = await Hall.find(Number(params.id))
    if (!hall) return response.notFound({ message: 'Sala no encontrada.' })
    const payload = await request.validateUsing(updateHallValidator)
    hall.merge(payload)
    await hall.save()
    return response.ok({ hall })
  }

  async adminCreateHall({ request, response }: HttpContext) {
    const payload = await request.validateUsing(createHallValidator)
    if (!(await Cinema.find(payload.cinemaId))) return response.notFound({ message: 'Cine no encontrado.' })
    try {
      const hall = await Hall.create(payload)
      return response.created({ hall })
    } catch (error) {
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') return response.conflict({ message: 'Ya existe una sala con ese identificador en el cine.' })
      throw error
    }
  }

  async adminDeleteHall({ params, response }: HttpContext) {
    const hall = await Hall.find(Number(params.id))
    if (!hall) return response.notFound({ message: 'Sala no encontrada.' })
    await hall.delete()
    return response.noContent()
  }

  async adminSummary({ response }: HttpContext) {
    const [
      users,
      employees,
      pendingEmployees,
      tickets,
      scannedTickets,
      events,
      cinemas,
      reviews,
      halls,
      screenings,
      movies,
    ] = await Promise.all([
      db.from('users').count('* as cnt').first(),
      db.from('users').where('role', 'employee').count('* as cnt').first(),
      db.from('employee_invitations').where('status', 'pending').count('* as cnt').first(),
      db.from('tickets').count('* as cnt').first(),
      db.from('tickets').where('status', 'used').count('* as cnt').first(),
      db.from('cinematic_events').count('* as cnt').first(),
      db.from('cinemas').count('* as cnt').first(),
      db.from('reviews').count('* as cnt').first(),
      db.from('halls').count('* as cnt').first(),
      db.from('screenings').count('* as cnt').first(),
      db.from('managed_movies').count('* as cnt').first(),
    ])
    return response.ok({
      stats: {
        users: Number(users?.cnt ?? 0),
        employees: Number(employees?.cnt ?? 0),
        pendingEmployees: Number(pendingEmployees?.cnt ?? 0),
        tickets: Number(tickets?.cnt ?? 0),
        scannedTickets: Number(scannedTickets?.cnt ?? 0),
        events: Number(events?.cnt ?? 0),
        cinemas: Number(cinemas?.cnt ?? 0),
        reviews: Number(reviews?.cnt ?? 0),
        halls: Number(halls?.cnt ?? 0),
        screenings: Number(screenings?.cnt ?? 0),
        movies: Number(movies?.cnt ?? 0),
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
