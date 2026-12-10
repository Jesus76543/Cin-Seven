import router from '@adonisjs/core/services/router'
import db from '@adonisjs/lucid/services/db'
import { middleware } from '#start/kernel'

const AuthController = () => import('#controllers/auth_controller')
const MoviesController = () => import('#controllers/movies_controller')
const TicketsController = () => import('#controllers/tickets_controller')
const CinemaFeaturesController = () => import('#controllers/cinema_features_controller')
const AdminEmployeesController = () => import('#controllers/admin_employees_controller')

router
  .group(() => {
    router.get('/health', async ({ response }) => {
      try {
        await db.rawQuery('SELECT 1')
        return response.ok({ status: 'ok', database: 'connected', engine: 'AdonisJS 6 + MySQL' })
      } catch {
        return response.serviceUnavailable({
          status: 'degraded',
          database: 'disconnected',
          message: 'MySQL no está disponible.',
        })
      }
    })

    // Auth & Favoritos
    router.get('/auth/invitation-status', [AuthController, 'invitationStatus'])
    router.post('/auth/register', [AuthController, 'register'])
    router.post('/auth/login', [AuthController, 'login'])
    router.post('/auth/google', [AuthController, 'google'])
    router
      .group(() => {
        router.get('/auth/me', [AuthController, 'me'])
        router.get('/auth/favorites', [AuthController, 'favorites'])
        router.post('/auth/favorites', [AuthController, 'addFavorite'])
        router.delete('/auth/favorites/:movieId', [AuthController, 'removeFavorite'])
      })
      .use(middleware.auth())

    // Boletos y asientos ocupados
    router.get('/tickets/occupied', [TicketsController, 'occupied'])
    router
      .group(() => {
        router.get('/tickets/mine', [TicketsController, 'mine'])
        router.post('/tickets', [TicketsController, 'store'])
        router.post('/tickets/email', [TicketsController, 'email'])
      })
      .use(middleware.auth())

    // Complejos, Eventos, Reseñas y Notificaciones
    router.get('/cinemas', [CinemaFeaturesController, 'cinemas'])
    router.get('/events', [CinemaFeaturesController, 'events'])
    router.get('/reviews/:movieId', [CinemaFeaturesController, 'reviews'])
    router.post('/reviews', [CinemaFeaturesController, 'createReview']).use(middleware.auth())
    router.get('/notifications', [CinemaFeaturesController, 'notifications'])
    router.post('/notifications/:id/read', [CinemaFeaturesController, 'markNotificationRead'])

    // Escaneo y registro de boletos (Empleado + Admin)
    router
      .group(() => {
        router.post('/staff/tickets/scan', [TicketsController, 'scan'])
        router.get('/staff/tickets/scans', [TicketsController, 'recentScans'])
      })
      .use([middleware.auth(), middleware.staff()])

    // Panel Administrativo (solo Admin)
    router
      .group(() => {
        router.get('/admin/summary', [CinemaFeaturesController, 'adminSummary'])
        router.post('/admin/events', [CinemaFeaturesController, 'adminCreateEvent'])
        router.delete('/admin/events/:id', [CinemaFeaturesController, 'adminDeleteEvent'])
        router.get('/admin/employees', [AdminEmployeesController, 'index'])
        router.post('/admin/employees', [AdminEmployeesController, 'store'])
        router.delete('/admin/employees/:id', [AdminEmployeesController, 'destroy'])
      })
      .use([middleware.auth(), middleware.admin()])

    // Catálogo TMDB
    router.get('/trending/:mediaType/:window', [MoviesController, 'trending'])
    router.get('/movie/popular', [MoviesController, 'list'])
    router.get('/movie/now_playing', [MoviesController, 'list'])
    router.get('/movie/top_rated', [MoviesController, 'list'])
    router.get('/movie/upcoming', [MoviesController, 'list'])
    router.get('/tv/popular', [MoviesController, 'list'])
    router.get('/tv/top_rated', [MoviesController, 'list'])
    router.get('/tv/on_the_air', [MoviesController, 'list'])
    router.get('/genres/:mediaType', [MoviesController, 'genres'])
    router.get('/discover/:mediaType', [MoviesController, 'discover'])
    router.get('/search/:mediaType', [MoviesController, 'search'])
    router.get('/:mediaType/:id/videos', [MoviesController, 'videos'])
    router.get('/:mediaType/:id', [MoviesController, 'details'])
  })
  .prefix('/api')
