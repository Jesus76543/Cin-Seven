import router from '@adonisjs/core/services/router'
import db from '@adonisjs/lucid/services/db'
import { middleware } from '#start/kernel'

const AuthController = () => import('#controllers/auth_controller')
const MoviesController = () => import('#controllers/movies_controller')
const TicketsController = () => import('#controllers/tickets_controller')
const CinemaFeaturesController = () => import('#controllers/cinema_features_controller')
const AdminCatalogController = () => import('#controllers/admin_catalog_controller')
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
    router.get('/auth/config', [AuthController, 'config'])
    router.get('/auth/invitation-status', [AuthController, 'invitationStatus'])
    router.post('/auth/register', [AuthController, 'register'])
    router.post('/auth/login', [AuthController, 'login'])
    router.post('/auth/google', [AuthController, 'google'])
    router
      .group(() => {
        router.get('/auth/me', [AuthController, 'me'])
        router.post('/auth/logout', [AuthController, 'logout'])
        router.put('/auth/profile', [AuthController, 'updateProfile'])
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
    router.get('/managed-movies', [CinemaFeaturesController, 'managedMovies'])
    router.get('/reviews/:movieId', [CinemaFeaturesController, 'reviews'])
    router.post('/reviews', [CinemaFeaturesController, 'createReview']).use(middleware.auth())
    router.get('/screenings', [CinemaFeaturesController, 'screenings'])
    router.get('/notifications', [CinemaFeaturesController, 'notifications']).use(middleware.auth())
    router.post('/notifications/:id/read', [CinemaFeaturesController, 'markNotificationRead']).use(middleware.auth())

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
        router.get('/admin/summary', [AdminCatalogController, 'adminSummary'])
        router.get('/admin/movies', [AdminCatalogController, 'adminMovies'])
        router.post('/admin/movies', [AdminCatalogController, 'adminCreateMovie'])
        router.put('/admin/movies/:id', [AdminCatalogController, 'adminUpdateMovie'])
        router.delete('/admin/movies/:id', [AdminCatalogController, 'adminDeleteMovie'])
        router.post('/admin/events', [AdminCatalogController, 'adminCreateEvent'])
        router.delete('/admin/events/:id', [AdminCatalogController, 'adminDeleteEvent'])
        router.get('/admin/employees', [AdminEmployeesController, 'index'])
        router.post('/admin/employees', [AdminEmployeesController, 'store'])
        router.delete('/admin/employees/:id', [AdminEmployeesController, 'destroy'])
        router.get('/admin/screenings', [AdminCatalogController, 'adminScreenings'])
        router.post('/admin/screenings', [AdminCatalogController, 'adminCreateScreening'])
        router.delete('/admin/screenings/:id', [AdminCatalogController, 'adminDeleteScreening'])
        router.put('/admin/halls/:id', [AdminCatalogController, 'adminUpdateHall'])
        router.post('/admin/halls', [AdminCatalogController, 'adminCreateHall'])
        router.delete('/admin/halls/:id', [AdminCatalogController, 'adminDeleteHall'])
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
    router.get('/tv/:id/season/:seasonNumber', [MoviesController, 'season'])
    router.get('/:mediaType/:id', [MoviesController, 'details'])
  })
  .prefix('/api')
