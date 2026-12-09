import 'dotenv/config';
import app from './app.js';

const port = Number(process.env.PORT) || 3001;
const server = app.listen(port, () => console.log(`API disponible en http://localhost:${port}`));
server.on('error', error => {
  if (error.code === 'EADDRINUSE') console.error(`El puerto ${port} ya está en uso. Cambia PORT en backend/.env o detén el otro proceso.`);
  else console.error(`No se pudo iniciar la API: ${error.message}`);
  process.exitCode = 1;
});
