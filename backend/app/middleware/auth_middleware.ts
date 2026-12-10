import jwt from 'jsonwebtoken'
import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'
import env from '#start/env'
import User from '#models/user'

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
    const header = ctx.request.header('authorization') || ''
    if (!header.startsWith('Bearer ')) {
      return ctx.response.unauthorized({ message: 'Inicia sesión para continuar.' })
    }

    const token = header.slice(7).trim()
    try {
      const decoded = jwt.verify(token, env.get('JWT_SECRET')) as {
        sub?: number | string
        email?: string
        role?: 'user' | 'employee' | 'admin'
      }
      const userId = Number(decoded.sub)
      if (!Number.isFinite(userId)) {
        return ctx.response.unauthorized({ message: 'Sesión inválida.' })
      }
      const user = await User.find(userId)
      if (!user) {
        return ctx.response.unauthorized({ message: 'Tu sesión expiró.' })
      }
      ctx.authUser = { id: user.id, email: user.email, role: user.role }
      return next()
    } catch {
      return ctx.response.unauthorized({ message: 'Tu sesión expiró o no es válida.' })
    }
  }
}
