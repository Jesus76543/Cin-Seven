# API REST CIN SEVEN · AdonisJS 6

Base local: `http://localhost:3001/api`. Las respuestas usan JSON. La clave privada TMDB solo se consulta desde el servidor. Las rutas privadas requieren `Authorization: Bearer <token>` emitido por AdonisJS Auth; el middleware limita solicitudes públicas por IP.

## Salud

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/health` | Público | Estado API y conexión MySQL |

## Cuenta y perfil

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| POST | `/auth/register` | Público | Registro; `email`, `password`, `displayName` |
| POST | `/auth/login` | Público | Inicio; `email`, `password` |
| POST | `/auth/google` | Público | Intercambio de `idToken` OAuth verificado en servidor |
| GET | `/auth/me` | Bearer | Cuenta y perfil actuales |
| PUT | `/auth/profile` | Bearer | Edita nombre y preferencias (`favoriteGenres`, `notificationsEnabled`, `theme`) |
| POST | `/auth/logout` | Bearer | Invalida el token actual |
| GET | `/auth/favorites` | Bearer | Favoritos del usuario |
| POST | `/auth/favorites` | Bearer | Guarda `movieId`, `title`, `posterPath` |
| DELETE | `/auth/favorites/:movieId` | Bearer | Elimina un favorito |

Las contraseñas se guardan con bcrypt. AdonisJS genera tokens aleatorios de acceso, guarda solo su hash en MySQL y los invalida al cerrar sesión. Los tokens duran siete días.

## Catálogo TMDB

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/trending/:mediaType/:window` | Tendencias |
| GET | `/movie/popular`, `/movie/now_playing`, `/movie/top_rated`, `/movie/upcoming` | Listas de películas |
| GET | `/tv/popular`, `/tv/top_rated`, `/tv/on_the_air` | Listas de series |
| GET | `/genres/:mediaType` | Géneros |
| GET | `/discover/:mediaType?with_genres=ID&year=YYYY` | Descubrimiento y filtro por año/género |
| GET | `/search/:mediaType?query=TEXTO&year=YYYY` | Búsqueda por título y año |
| GET | `/:mediaType/:id` | Ficha detallada |
| GET | `/:mediaType/:id/videos` | Avances y videos |
| GET | `/tv/:id/season/:seasonNumber` | Episodios de una temporada |

## Cines, funciones y boletos

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/cinemas` | Público | Cines y salas activas |
| GET | `/screenings?movieId=ID&date=YYYY-MM-DD&cinemaId=ID` | Público | Funciones reales configuradas en MySQL |
| GET | `/tickets/occupied?eventKey=...` | Público | Asientos ocupados para la función |
| GET | `/tickets/mine` | Bearer | Boletos de la cuenta actual |
| POST | `/tickets` | Bearer | Reservación simulada; usa transacción e impide vender un asiento dos veces (`409`) |
| POST | `/tickets/email` | Bearer | Envía el boleto al correo de la cuenta si SMTP está configurado |

## Eventos, reseñas y notificaciones

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/events` | Público | Eventos activos |
| GET | `/managed-movies` | Público | Selección de películas y series administrada en MySQL |
| GET | `/reviews/:movieId` | Público | Reseñas de una película |
| POST | `/reviews` | Bearer | Publica reseña validada (`movieId`, `rating`, `comment`) |
| GET | `/notifications` | Bearer | Avisos globales y de la cuenta, con lectura individual |
| POST | `/notifications/:id/read` | Bearer | Marca como leída sin modificar el estado de otros usuarios |

## Administración · Bearer y rol `admin`

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/admin/summary` | Conteos de usuarios, boletos, eventos, cines, reseñas, salas, funciones y catálogo |
| GET / POST / PUT / DELETE | `/admin/movies` · `/admin/movies/:id` | Gestiona selección de títulos TMDB, tipo, póster, estreno y publicación |
| POST / DELETE | `/admin/events` · `/admin/events/:id` | Crea o elimina eventos |
| POST / DELETE | `/admin/screenings` · `/admin/screenings/:id` | Programa o elimina funciones asociadas a película, cine, sala, fecha y hora |
| POST / PUT / DELETE | `/admin/halls` · `/admin/halls/:id` | Crea, edita o elimina salas; `times` son horas `HH:MM` |
| GET | `/admin/screenings` | Lista funciones para administración |

Todos los cuerpos se validan con VineJS. Los cambios de sala/función se reflejan en Taquilla; el ID de película es el ID TMDB. Consultas externas se cachean brevemente en el backend.
