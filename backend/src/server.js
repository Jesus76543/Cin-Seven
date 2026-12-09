import 'dotenv/config';
import os from 'node:os';
import app from './app.js';

const port = Number(process.env.PORT) || 3001;
const host = process.env.HOST || '0.0.0.0';
const server = app.listen(port, host, () => {
  console.log(`API protegida disponible en http://localhost:${port} (escuchando en ${host}:${port})`);
  const nets = os.networkInterfaces();
  for (const entries of Object.values(nets)) {
    for (const net of entries || []) {
      if (net.family === 'IPv4' && !net.internal) {
        console.log(`  Red local: http://${net.address}:${port}`);
      }
    }
  }
});
server.on('error', error => {
  if (error.code === 'EADDRINUSE') console.error(`El puerto ${port} ya está en uso. Cambia PORT en backend/.env o detén el otro proceso.`);
  else console.error(`No se pudo iniciar la API: ${error.message}`);
  process.exitCode = 1;
});
