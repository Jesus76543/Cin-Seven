import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'

export interface AuthPayload {
  id: number
  email: string
  role: 'user' | 'employee' | 'admin'
}

declare module '@adonisjs/core/http' {
  interface HttpContext {
    authUser?: AuthPayload
  }
}

export default class AuthMiddleware {
  async handle(ctx: HttpContext, next: NextFn) {
    try {
      const user = await ctx.auth.authenticateUsing(['api'])
      ctx.authUser = { id: user.id, email: user.email, role: user.role }
      return next()
    } catch {
      return ctx.response.unauthorized({ message: 'Tu sesión no es válida o expiró. Inicia sesión de nuevo.' })
    }
  }
}
