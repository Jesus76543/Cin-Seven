import { HttpContext, ExceptionHandler } from '@adonisjs/core/http'

export default class HttpExceptionHandler extends ExceptionHandler {
  protected debug = false

  async handle(error: unknown, ctx: HttpContext) {
    const err = error as {
      status?: number
      code?: string
      message?: string
      messages?: Array<{ message?: string; field?: string }>
    }

    // Errores de validación de VineJS (422)
    if (err.code === 'E_VALIDATION_ERROR' && Array.isArray(err.messages)) {
      const firstMsg =
        err.messages[0]?.message || 'Los datos enviados no son válidos.'
      return ctx.response.status(422).json({
        message: firstMsg,
        errors: err.messages,
      })
    }

    const status = err.status || 500
    const message =
      status < 500 && err.message
        ? err.message
        : 'Ocurrió un error interno en el servidor.'

    return ctx.response.status(status).json({ message })
  }

  async report(error: unknown, ctx: HttpContext) {
    console.error('[API Error]', error)
    return super.report(error, ctx)
  }
}
