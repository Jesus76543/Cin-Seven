# Documentación API REST — CIN SEVEN (AdonisJS 6)

**Base URL:** `http://<HOST>:3001/api`

## Seguridad y Headers Obligatorios
Todas las rutas `/api/*` están protegidas por `ClientGuardMiddleware` (`HMAC-SHA256`):
- `X-CinSeven-Client`: `mobile` o `web`
- `X-CinSeven-Timestamp`: epoch en milisegundos (ventana ±5 min)
- `X-CinSeven-Signature`: `HMAC_SHA256(API_CLIENT_KEY, "${client}:${timestamp}:${METHOD}:${pathname}")`

Las rutas privadas requieren además:
- `Authorization: Bearer <JWT>`

---

## Endpoints

### Salud
- `GET /api/health` → `200 { status: "ok", database: "connected", engine: "AdonisJS 6 + MySQL" }`

### Autenticación y Favoritos
- `POST /api/auth/register` (`email`, `password`, `displayName`) → `201 { token, user }`
- `POST /api/auth/login` (`email`, `password`) → `200 { token, user }`
- `POST /api/auth/google` (`idToken`) → `200 { token, user }`
- `GET /api/auth/me` *(Auth)* → `200 { user }`
- `GET /api/auth/favorites` *(Auth)* → `200 { favorites }`
- `POST /api/auth/favorites` *(Auth)* (`movieId`, `title`, `posterPath`) → `201`
- `DELETE /api/auth/favorites/:movieId` *(Auth)* → `204`

### Catálogo TMDB
- `GET /api/trending/:mediaType/:window`
- `GET /api/movie/popular` | `now_playing` | `top_rated` | `upcoming`
- `GET /api/tv/popular` | `top_rated` | `on_the_air`
- `GET /api/genres/:mediaType`
- `GET /api/discover/:mediaType?with_genres=...`
- `GET /api/search/:mediaType?query=...`
- `GET /api/:mediaType/:id` & `GET /api/:mediaType/:id/videos`

### Taquilla y Boletos (Transaccional)
- `GET /api/tickets/occupied?eventKey=...` → `200 { eventKey, occupiedSeats }`
- `GET /api/tickets/mine` *(Auth)* → `200 { tickets }`
- `POST /api/tickets` *(Auth)* → `201 { ticket }` | `409 { code: "SEATS_TAKEN", occupiedSeats }`
- `POST /api/tickets/email` *(Auth)* → `200 { sent: true }`

### Complejos, Eventos, Reseñas y Notificaciones
- `GET /api/cinemas` → `200 { cinemas }`
- `GET /api/events` → `200 { events }`
- `GET /api/reviews/:movieId` → `200 { reviews }`
- `POST /api/reviews` *(Auth)* (`movieId`, `rating`, `comment`) → `201 { review }`
- `GET /api/notifications` → `200 { notifications }`
- `POST /api/notifications/:id/read` → `200 { notification }`

### Panel Administrativo *(Auth + Role `admin`)*
- `GET /api/admin/summary` → `200 { stats }`
- `POST /api/admin/events` (`title`, `category`, `description`, `eventDate`, `venueName`, `price`) → `201 { event }`
- `DELETE /api/admin/events/:id` → `204`
