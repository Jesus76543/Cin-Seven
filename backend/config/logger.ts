import env from '#start/env'
import { defineConfig } from '@adonisjs/core/logger'

const loggerConfig = defineConfig({
  default: 'app',
  loggers: {
    app: {
      enabled: true,
      name: 'cinseven-api',
      level: env.get('NODE_ENV') === 'production' ? 'info' : 'debug',
    },
  },
})

export default loggerConfig
