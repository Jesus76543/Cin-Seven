import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'

export default class StaffMiddleware {
  async handle(ctx: HttpContext, next: NextFn) {
    if (!ctx.authUser || (ctx.authUser.role !== 'employee' && ctx.authUser.role !== 'admin')) {
      return ctx.response.forbidden({
        message: 'Se requieren permisos de empleado o administrador.',
      })
    }
    return next()
  }
}
