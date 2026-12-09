import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

function readBackendEnvKey(keyName) {
  if (process.env[keyName]) return process.env[keyName].trim();
  const envPath = path.resolve(__dirname, '../backend/.env');
  if (!fs.existsSync(envPath)) return '';
  const content = fs.readFileSync(envPath, 'utf8');
  for (const line of content.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const eqIdx = trimmed.indexOf('=');
    if (eqIdx === -1) continue;
    if (trimmed.slice(0, eqIdx).trim() === keyName) {
      return trimmed.slice(eqIdx + 1).trim();
    }
  }
  return '';
}

const apiClientKey = readBackendEnvKey('API_CLIENT_KEY');
const apiTarget = process.env.VITE_PROXY_TARGET || 'http://127.0.0.1:3001';

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: apiTarget,
        changeOrigin: true,
        configure(proxy) {
          proxy.on('proxyReq', (proxyReq, req) => {
            if (!apiClientKey) return;
            const timestamp = String(Date.now());
            const method = (req.method || 'GET').toUpperCase();
            const pathname = (proxyReq.path || req.url || '').split('?')[0];
            const payload = `web:${timestamp}:${method}:${pathname}`;
            const signature = crypto
              .createHmac('sha256', apiClientKey)
              .update(payload)
              .digest('hex');
            proxyReq.setHeader('X-CinSeven-Client', 'web');
            proxyReq.setHeader('X-CinSeven-Timestamp', timestamp);
            proxyReq.setHeader('X-CinSeven-Signature', signature);
          });
        },
      },
    },
  },
});
