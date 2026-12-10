# Guía de instalación y ejecución

## 1. Requisitos

Instala Node.js 20+, Flutter, Android Studio (o un dispositivo/emulador) y MySQL 8/MariaDB. Obtén una clave de TMDB para que el servidor pueda cargar el catálogo.

## 2. Base de datos y API

1. Inicia MySQL y crea la base configurada en `DB_DATABASE` (por defecto `cinseven`).
2. Si no existe, copia `backend/.env.example` a `backend/.env`. Si ya existe de una configuración anterior de PostgreSQL, conserva tus claves privadas y añade los campos MySQL que aparecen en el ejemplo; no reemplaces el archivo completo.
3. Genera una clave segura para `APP_KEY` desde PowerShell con `node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"` y pega el resultado localmente. Completa `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD` y `DB_DATABASE` con la configuración de tu instancia MySQL.
4. En la raíz ejecuta `npm install`.
5. Ejecuta `npm run db:migrate -w backend` y `npm run db:seed -w backend`.
6. Ejecuta `npm run dev`. La API escucha en el puerto 3001.
7. Abre `http://localhost:3001/api/health`; se espera `status: ok` y `database: connected`.

## 3. App móvil

```powershell
cd mobile
flutter pub get
flutter run
```

El emulador Android apunta a `10.0.2.2:3001`. Para un dispositivo conectado a la misma red Wi-Fi, usa `flutter run --dart-define=API_URL=http://IP_DE_TU_PC:3001/api`. Permite el acceso entrante al puerto 3001 en el firewall local si hace falta.

## 4. Datos de demostración

El seeder agrega una cuenta administrativa local, cines, salas, eventos y notificaciones globales de bienvenida. Cuenta: `admin@cinseven.app`; contraseña: `Admin1234!`. Cambia o elimina la cuenta de demostración si el servidor se expone fuera de la red local.

Los horarios almacenados en las salas sirven como alternativa de demostración. El panel permite programar funciones concretas por TMDB ID, cine, sala, fecha y hora; cuando existen, la taquilla muestra esos horarios para la película y sede elegidas.

## 5. Integraciones opcionales

- **Google:** configura `GOOGLE_CLIENT_ID` en `backend/.env` y los IDs OAuth de cada plataforma en los ajustes de Flutter.
- **Correo de boletos:** configura `MAIL_HOST`, `MAIL_PORT`, `MAIL_SECURE`, `MAIL_USER` y `MAIL_PASS` en `backend/.env`. Para Gmail usa contraseña de aplicación.
- **Pagos:** el checkout actual es de demostración y no procesa cargos.

## 6. Comprobación rápida

1. Entra con la cuenta de demostración y confirma que aparece el Panel Administrativo.
2. Abre catálogo y verifica búsqueda, filtros y ficha de película/serie.
3. Edita el nombre del perfil y cierra sesión; inicia con otra cuenta para verificar que favoritos y boletos son por usuario.
4. Desde administración crea un evento, sala y función; vuelve a Taquilla y confirma que aparece el horario.
5. Reserva un asiento de prueba y revisa el boleto digital en «Mi Cine».

## 7. Actualizar base al recibir cambios

Después de traer cambios del repositorio ejecuta `npm install` y `npm run db:migrate -w backend`. Las migraciones son incrementales y preservan los registros existentes. No reemplaces tu archivo `backend/.env` con el ejemplo.
