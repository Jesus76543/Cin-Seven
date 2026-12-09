import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const backendDirectory = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const dataDirectory = resolve(backendDirectory, '.postgres-data');
const logFile = resolve(backendDirectory, 'postgres.log');
const pgCtl = process.env.PG_CTL || 'C:/Program Files/PostgreSQL/18/bin/pg_ctl.exe';
const operation = process.argv[2];

if (!['start', 'stop'].includes(operation)) {
  console.error('Uso: npm run db:start -w backend | npm run db:stop -w backend');
  process.exit(2);
}
if (!existsSync(dataDirectory)) {
  console.error('No existe la base local. Inicializa el entorno de CIN SEVEN antes de iniciar PostgreSQL.');
  process.exit(1);
}

const args = operation === 'start'
  ? ['-D', dataDirectory, '-l', logFile, '-o', '-p 5434 -h 127.0.0.1', 'start']
  : ['-D', dataDirectory, '-m', 'fast', 'stop'];
const child = spawn(pgCtl, args, { stdio: 'inherit', windowsHide: true });
child.on('error', error => {
  console.error(`No se pudo ejecutar pg_ctl: ${error.message}`);
  process.exitCode = 1;
});
child.on('exit', (code, signal) => {
  if (signal) process.exitCode = 1;
  else process.exitCode = code ?? 1;
});
