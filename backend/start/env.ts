import { Env } from '@adonisjs/core/env'

export default await Env.create(new URL('../', import.meta.url), {
  NODE_ENV: Env.schema.enum.optional(['development', 'production', 'test'] as const),
  PORT: Env.schema.number.optional(),
  HOST: Env.schema.string.optional(),
  APP_KEY: Env.schema.string(),
  DB_HOST: Env.schema.string(),
  DB_PORT: Env.schema.number(),
  DB_USER: Env.schema.string(),
  DB_PASSWORD: Env.schema.string.optional(),
  DB_DATABASE: Env.schema.string(),
  JWT_SECRET: Env.schema.string(),
  API_CLIENT_KEY: Env.schema.string(),
  TMDB_API_KEY: Env.schema.string.optional(),
  TMDB_LANGUAGE: Env.schema.string.optional(),
})
