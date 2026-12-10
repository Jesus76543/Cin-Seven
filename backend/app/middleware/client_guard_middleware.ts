import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'

// Public endpoints are throttled; private records require the user's bearer token.
const WINDOW_MS = 60_000
const REQUEST_LIMIT = 180
const clients = new Map<string, { count: number; resetAt: number }>()

export default class ClientGuardMiddleware {
  async handle(ctx: HttpContext, next: NextFn) {
    if (ctx.request.method() === 'OPTIONS') return next()
    const now = Date.now()
    const ip = ctx.request.ip()
    let bucket = clients.get(ip)
    if (!bucket || bucket.resetAt <= now) {
      bucket = { count: 0, resetAt: now + WINDOW_MS }
      clients.set(ip, bucket)
    }
    if (clients.size > 10_000) {
      for (const [clientIp, clientBucket] of clients) {
        if (clientBucket.resetAt <= now) clients.delete(clientIp)
      }
      if (clients.size > 12_000) clients.clear()
    }
    bucket.count += 1
    if (bucket.count > REQUEST_LIMIT) {
      ctx.response.header('Retry-After', Math.ceil((bucket.resetAt - now) / 1000))
      return ctx.response.status(429).send({ message: 'Demasiadas solicitudes. Intenta nuevamente en un minuto.' })
    }
    return next()
  }
}
