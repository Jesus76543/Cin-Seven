# CIN SEVEN

Primera etapa de una plataforma de descubrimiento de cine: catálogo y búsqueda con React + Vite y una API Express que consulta TMDB en el servidor. La aplicación muestra catálogo, filtros por género y tráilers de YouTube. El reproductor HLS queda preparado para contenido propio, licenciado o de dominio público en Cloudflare Stream.

## Requisitos

- Node.js 20 o posterior
- Una API key de TMDB

## Puesta en marcha

1. Copia `backend/.env.example` a `backend/.env` y añade tu API key de TMDB.
2. En esta copia local, PostgreSQL 18 se inicializó en `backend/.postgres-data` y escucha en `127.0.0.1:5434`. La cadena y secretos locales ya están en `backend/.env`.
3. Desde la raíz, instala dependencias: `npm install`.
4. Aplica el esquema de la base: `npm run db:migrate -w backend`.
5. Inicia el backend y el frontend: `npm run dev`.
6. Abre `http://localhost:5173`.

El backend se ejecuta en `http://localhost:3001`. Puedes cambiar la URL del frontend con `frontend/.env` y `VITE_API_URL`.

## API inicial

- `GET /api/health`
- `GET /api/trending/movie/week`
- `GET /api/movie/popular`
- `GET /api/movie/now_playing`
- `GET /api/movie/top_rated`
- `GET /api/movie/upcoming`
- `GET /api/genres/movie`
- `GET /api/discover/movie?with_genres=28`
- `GET /api/search/movie?query=...`
- `GET /api/movie/:id`
- `GET /api/movie/:id/videos`

La API aplica Helmet, límite básico de solicitudes y validación de parámetros. Las respuestas de TMDB se guardan en caché en memoria durante cinco minutos.

## Cuentas y PostgreSQL

El backend usa PostgreSQL con `pg`. La migración `backend/migrations/001_users_profiles_favorites.sql` crea usuarios, perfiles y favoritos. Las rutas `POST /api/auth/register`, `POST /api/auth/login` y `GET /api/auth/me` cubren registro, inicio de sesión y sesión actual; las rutas `/api/auth/favorites` guardan favoritos para el usuario autenticado. Las contraseñas se guardan con bcrypt y las sesiones usan JWT.

Para usar una base alojada con TLS, establece también `DATABASE_SSL=true` si el proveedor lo requiere. No compartas ni subas `backend/.env` al repositorio.

La base local puede arrancarse o detenerse desde la raíz con `npm run db:start -w backend` y `npm run db:stop -w backend`. Los datos persistentes están en `backend/.postgres-data/`, ignorada por Git.

## Atribución

Este producto usa la API de TMDB, pero no está respaldado ni certificado por TMDB. Los metadatos e imágenes son de © TMDB. Consulta los términos y requisitos de atribución de TMDB antes de publicar o monetizar el servicio.

## Reproducción autorizada con Cloudflare Stream

El backend entrega tokens de reproducción temporales solo a usuarios autenticados y solo para videos registrados como activos. El reproductor usa HLS y guarda el progreso individual en PostgreSQL. TMDB no proporciona películas completas.

1. Configura `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_STREAM_TOKEN` y `CLOUDFLARE_CUSTOMER_CODE` en `backend/.env`. El token debe tener permiso para administrar Stream.
2. Sube a Cloudflare Stream únicamente un video que tengas derecho a distribuir y activa la opción de URL firmada para ese video.
3. Copia el UID del video y el ID de la película en TMDB. Sustituye `123456` por ese ID y registra la relación en PostgreSQL:

```sql
INSERT INTO stream_assets (movie_id, stream_uid, enabled)
VALUES (123456, 'CLOUDFLARE_VIDEO_UID', true)
ON CONFLICT (movie_id) DO UPDATE
SET stream_uid = EXCLUDED.stream_uid, enabled = true, updated_at = now();
```

4. Reinicia el backend. La ficha de esa película mostrará “Reproducir película”; al iniciar sesión, el reproductor pedirá un token temporal y guardará el avance.

La migración `002_stream_playback.sql` crea el registro de videos autorizados y la tabla de progreso. Nunca pongas el token de Cloudflare en el frontend ni compartas `backend/.env`.

## Reproducción local de Big Buck Bunny (sin Cloudflare)

La barra lateral tiene una opción de demostración local para el cortometraje abierto *Big Buck Bunny* de Blender. La descarga de Spring en Blender Studio requiere una suscripción, así que esta prueba usa una película que Blender ofrece desde su servidor público. Descarga el ZIP oficial [`bbb_sunflower_1080p_30fps_normal.mp4.zip`](https://download.blender.org/demo/movies/BBB/bbb_sunflower_1080p_30fps_normal.mp4.zip), extrae el MP4 y guárdalo como `frontend/public/videos/big-buck-bunny.mp4` (crea las carpetas si no existen). Luego recarga CIN SEVEN y selecciona **Big Buck Bunny · LOCAL** en la barra lateral. El navegador reproducirá el archivo desde Vite; no necesita Cloudflare, cuenta ni inicio de sesión.

Conserva esta atribución al presentar o redistribuir el video: **© copyright 2008, Blender Foundation / www.bigbuckbunny.org**. La película está bajo CC BY 3.0; consulta [la página oficial de descargas y licencia](https://peach.blender.org/download/).

## Taquilla y boletos digitales

El botón **Taquilla** muestra únicamente los títulos que TMDB reporta como `now_playing` o como próximos estrenos (`upcoming`). La preventa excluye títulos ya en cartelera y fechas pasadas. El flujo incluye tres complejos, varias salas y formatos, múltiples horarios y una sala animada en perspectiva 3D para elegir asientos estándar o premium. El pago está en modo de prueba y no procesa cargos reales. Los boletos incluyen póster, cine, sala, función, asientos y código de referencia; los datos se guardan localmente y el servidor puede enviarlos por correo una vez configurado Gmail SMTP.

Para activar el correo de boletos, configura las variables `MAIL_*` de `backend/.env.example` en `backend/.env`. En Gmail crea una contraseña de aplicación y colócala en `MAIL_PASS`; no uses la contraseña normal de Gmail ni compartas ese valor. El servidor envía cada boleto al correo de la cuenta que hizo la reserva.

Para activar el acceso/registro con Google, configura la pantalla de consentimiento y crea un ID OAuth de tipo **Aplicación web** en Google Cloud Console. Agrega `http://localhost:5173` a los orígenes JavaScript autorizados. Coloca el mismo ID de cliente en `GOOGLE_CLIENT_ID` de `backend/.env` y `VITE_GOOGLE_CLIENT_ID` de `frontend/.env.local` (puedes copiar `frontend/.env.example`). Reinicia ambos servidores. Al validar la cuenta de Google, CIN SEVEN crea el perfil si aún no existe o inicia sesión en la cuenta existente con ese correo.
