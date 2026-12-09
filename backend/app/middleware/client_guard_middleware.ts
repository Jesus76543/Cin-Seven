import crypto from 'node:crypto'
import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'
import env from '#start/env'

const ALLOWED_CLIENTS = new Set(['mobile', 'web'])
const MAX_SKEW_MS = 5 * 60 * 1000

export default class ClientGuardMiddleware {
  async handle(ctx: HttpContext, next: NextFn) {
    if (ctx.request.method() === 'OPTIONS') {
      return next()
    }

    const secret = env.get('API_CLIENT_KEY').trim()
    const client = String(ctx.request.header('x-cinseven-client') || '').trim().toLowerCase()
    const timestampRaw = String(ctx.request.header('x-cinseven-timestamp') || '').trim()
    const signature = String(ctx.request.header('x-cinseven-signature') || '').trim().toLowerCase()

    if (!ALLOWED_CLIENTS.has(client) || !timestampRaw || !/^[a-f0-9]{64}$/.test(signature)) {
      return ctx.response.forbidden({
        message: 'Acceso denegado. Usa la aplicación oficial de CIN SEVEN.',
      })
    }

    const timestamp = Number(timestampRaw)
    if (!Number.isFinite(timestamp) || Math.abs(Date.now() - timestamp) > MAX_SKEW_MS) {
      return ctx.response.forbidden({
        message: 'Solicitud expirada o no autorizada.',
      })
    }

    const pathname = ctx.request.url(false)
    const payload = `${client}:${timestampRaw}:${ctx.request.method().toUpperCase()}:${pathname}`
    const expected = crypto.createHmac('sha256', secret).update(payload).digest('hex')

    const providedBuf = Buffer.from(signature, 'hex')
    const expectedBuf = Buffer.from(expected, 'hex')
    if (providedBuf.length !== expectedBuf.length || !crypto.timingSafeEqual(providedBuf, expectedBuf)) {
      return ctx.response.forbidden({
        message: 'Acceso denegado. Firma de cliente inválida.',
      })
    }

    return next()
  }
}
