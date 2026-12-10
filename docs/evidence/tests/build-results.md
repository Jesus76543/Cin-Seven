# Resultados de verificación disponibles

Fecha de ejecución: 2026-12-09.

| Comprobación | Resultado |
|---|---|
| `npm run build -w backend` | Correcto con autenticación Adonis, funciones, catálogo administrado y correo asociado al boleto persistido. |
| `npm run build -w frontend` | Correcto; Vite produjo los archivos de `frontend/dist`. |
| `git diff --check` | Sin errores de whitespace; Git mostró avisos informativos de conversión LF/CRLF en Windows. |
| `flutter analyze` / compilación móvil | No ejecutado: no se encontró `flutter` ni `dart` en PATH de este entorno. |
| Migraciones y endpoints contra MySQL | No ejecutados en este entorno; requieren una instancia MySQL/MariaDB local disponible. |

Estos resultados documentan únicamente comandos ejecutados en este entorno; no equivalen a una prueba funcional completa de base de datos o del dispositivo móvil. Para la entrega, añade capturas reales de Postman, la base de datos y la aplicación como indica `../README.md`.
