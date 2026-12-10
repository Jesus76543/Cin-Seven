import type { HttpContext } from '@adonisjs/core/http'
import env from '#start/env'

const CACHE_TTL_MS = 5 * 60 * 1000
const cache = new Map<string, { expiresAt: number; data: unknown }>()

async function fetchTmdb(path: string, queryParams: Record<string, string> = {}) {
  const apiKey = env.get('TMDB_API_KEY')?.trim()
  if (!apiKey || apiKey.includes('replace_with')) {
    const err = new Error('Falta TMDB_API_KEY. Configúrala en backend/.env para cargar el catálogo.') as Error & { status?: number }
    err.status = 503
    throw err
  }

  const url = new URL(`https://api.themoviedb.org/3${path}`)
  url.searchParams.set('api_key', apiKey)
  url.searchParams.set('language', env.get('TMDB_LANGUAGE') || 'es-MX')
  for (const [k, v] of Object.entries(queryParams)) {
    if (v) url.searchParams.set(k, v)
  }

  const cacheKey = url.toString()
  const hit = cache.get(cacheKey)
  if (hit && hit.expiresAt > Date.now()) {
    return hit.data
  }

  const res = await fetch(url)
  if (!res.ok) {
    const err = new Error('No se pudo consultar el catálogo en TMDB.') as Error & { status?: number }
    err.status = res.status
    throw err
  }
  const data = await res.json()
  cache.set(cacheKey, { expiresAt: Date.now() + CACHE_TTL_MS, data })
  return data
}

export default class MoviesController {
  async trending({ params, response }: HttpContext) {
    const data = await fetchTmdb(`/trending/${params.mediaType}/${params.window}`)
    return response.ok(data)
  }

  async list({ request, response }: HttpContext) {
    const path = request.url(false).replace(/^\/api/, '')
    const data = await fetchTmdb(path)
    return response.ok(data)
  }

  async genres({ params, response }: HttpContext) {
    const data = await fetchTmdb(`/genre/${params.mediaType}/list`)
    return response.ok(data)
  }

  async discover({ params, request, response }: HttpContext) {
    const qs = request.qs()
    const yearKey = params.mediaType === 'tv' ? 'first_air_date_year' : 'primary_release_year'
    const data = await fetchTmdb(`/discover/${params.mediaType}`, {
      with_genres: String(qs.with_genres || ''),
      page: String(qs.page || '1'),
      [yearKey]: String(qs.year || ''),
    })
    return response.ok(data)
  }

  async search({ params, request, response }: HttpContext) {
    const qs = request.qs()
    const yearKey = params.mediaType === 'tv' ? 'first_air_date_year' : 'year'
    const data = await fetchTmdb(`/search/${params.mediaType}`, {
      query: String(qs.query || ''),
      page: String(qs.page || '1'),
      [yearKey]: String(qs.year || ''),
    })
    return response.ok(data)
  }

  async details({ params, response }: HttpContext) {
    const data = await fetchTmdb(`/${params.mediaType}/${params.id}`)
    return response.ok(data)
  }

  async videos({ params, response }: HttpContext) {
    const data = await fetchTmdb(`/${params.mediaType}/${params.id}/videos`)
    return response.ok(data)
  }

  async season({ params, response }: HttpContext) {
    const seasonNumber = Number(params.seasonNumber)
    if (!Number.isInteger(seasonNumber) || seasonNumber < 0) return response.badRequest({ message: 'Número de temporada inválido.' })
    return response.ok(await fetchTmdb(`/tv/${params.id}/season/${seasonNumber}`))
  }
}
