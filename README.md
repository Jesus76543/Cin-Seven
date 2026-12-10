# CIN SEVEN

Aplicación móvil para descubrir películas y series, consultar funciones y eventos de cine, elegir asientos y guardar boletos digitales. La app está construida con Flutter/Dart; consume una API REST AdonisJS 6 y persiste las cuentas, salas, funciones, eventos, reseñas, favoritos y boletos en MySQL mediante Lucid ORM.

## Equipo

Completa los nombres y usuarios de GitHub antes de entregar:

| Integrante | Usuario de GitHub | Aportación individual |
|---|---|---|
| Nombre por completar | @usuario | Completar con commits reales |
| Nombre por completar | @usuario | Completar con commits reales |

## Tecnologías

- Flutter y Dart para Android, iOS, web y escritorio.
- AdonisJS 6, TypeScript, VineJS y Lucid ORM para la API.
- MySQL 8 / MariaDB para persistencia.
- TMDB para información de películas, series, géneros y avances. Su clave vive únicamente en el backend.
- Git y GitHub para control de versiones.

## Requisitos locales

- Node.js 20 o posterior y npm.
- Flutter SDK compatible con `mobile/pubspec.yaml`.
- MySQL 8 o MariaDB en ejecución.
- Una clave de API de TMDB.

## Preparar el backend

1. Copia `backend/.env.example` como `backend/.env`.
2. Configura `APP_KEY`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_DATABASE` y `TMDB_API_KEY`. No publiques `backend/.env`.
3. Crea la base `cinseven` (o el nombre indicado por `DB_DATABASE`) en MySQL.
4. En la raíz del repo ejecuta `npm install`.
5. Aplica las migraciones: `npm run db:migrate -w backend`.
6. Carga datos de ejemplo: `npm run db:seed -w backend`.
7. Inicia API y frontend web de referencia: `npm run dev`.

La API queda en `http://localhost:3001/api`; el frontend web existente queda en `http://localhost:5173`. El proyecto móvil se ejecuta aparte y es la entrega Flutter principal.

## Ejecutar Flutter

```powershell
cd mobile
flutter pub get
flutter run
```

En el emulador Android, la app usa `10.0.2.2:3001` para llegar al backend local. Para un teléfono físico, inicia el backend escuchando en la red local y arranca Flutter con la IP de la computadora:

```powershell
flutter run --dart-define=API_URL=http://IP_DE_TU_PC:3001/api
```

`GET /api/health` permite comprobar la conexión y el estado de MySQL desde la aplicación.

## Cuenta de administrador de demostración

El seeder crea `admin@cinseven.app` con contraseña `Admin1234!`. Cambia esa contraseña antes de desplegar el sistema fuera de la demostración local. Las pantallas administrativas aparecen únicamente para cuentas con rol `admin`.

## Funciones

- Cartelera, próximos estrenos, series, búsqueda por título y año, géneros, detalles y tráileres de TMDB.
- Perfil editable, preferencias de notificaciones, registro/inicio de sesión, favoritos y cierre de sesión que revoca el token opaco de AdonisJS Auth.
- Cines y salas cargados desde la API; horarios editables desde administración y funciones programadas por película, cine, sala, fecha y hora.
- Selección 3D de asientos, reservación y pago de demostración, boleto digital con QR y correo opcional mediante SMTP.
- Eventos, reseñas, notificaciones internas por cuenta y panel para catálogo de películas/series, eventos, funciones y salas.
- Experiencia móvil PLUS: sala 3D, selección por movimiento, boleto QR en carrusel y widget de inicio.

Las compras y pagos son simulados. El correo requiere configurar SMTP en `backend/.env`. Acceso con Google requiere configurar `GOOGLE_CLIENT_ID` en el backend y el cliente OAuth correspondiente en Flutter.

## Documentación y entrega

- [Guía de instalación y ejecución](docs/INSTALLATION_GUIDE.md)
- [Documentación de API](docs/API_DOCUMENTATION.md)
- [Diagrama entidad-relación](docs/DATABASE_ERD.md)
- [Lista de evidencias para la entrega](docs/evidence/README.md)
- [Resultados de compilación disponibles](docs/evidence/tests/build-results.md)

El backend limita solicitudes públicas en memoria y exige tokens Bearer opacos de AdonisJS Auth para datos privados. No se incluye una clave privada compartida dentro de la app móvil; TMDB y las credenciales de base permanecen en el servidor.

## Atribución

La app usa TMDB para metadatos e imágenes; CIN SEVEN no está respaldado ni certificado por TMDB. Revisa los términos de TMDB antes de publicar o monetizar.
