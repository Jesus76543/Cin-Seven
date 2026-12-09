const TMDB_BASE_URL = 'https://api.themoviedb.org/3';
const CACHE_TTL_MS = 5 * 60 * 1000;
const cache = new Map();

async function tmdb(path, params = {}) {
  const apiKey = process.env.TMDB_API_KEY;
  if (!apiKey) {
    const error = new Error('Falta TMDB_API_KEY. Configúrala en backend/.env para cargar el catálogo.');
    error.status = 503;
    throw error;
  }
  const url = new URL(`${TMDB_BASE_URL}/${path}`);
  url.searchParams.set('api_key', apiKey);
  url.searchParams.set('language', process.env.TMDB_LANGUAGE || 'es-MX');
  for (const [key, value] of Object.entries(params)) if (value !== undefined) url.searchParams.set(key, String(value));
  const cacheKey = url.toString();
  const cached = cache.get(cacheKey);
  if (cached && cached.expires > Date.now()) return cached.value;

  const response = await fetch(url, { signal: AbortSignal.timeout(10_000) });
  if (!response.ok) {
    const error = new Error(response.status === 401 ? 'TMDB rechazó la API key. Revisa la configuración.' : `TMDB respondió con el estado ${response.status}.`);
    error.status = response.status === 401 ? 502 : response.status === 429 ? 503 : 502;
    throw error;
  }
  const data = await response.json();
  cache.set(cacheKey, { value: data, expires: Date.now() + CACHE_TTL_MS });
  return data;
}

export const getMovieList = (path, page) => tmdb(path, { page });
export const searchMovies = (query, page) => tmdb('search/movie', { query, page, include_adult: false });
export const getMovie = id => tmdb(`movie/${id}`, { append_to_response: 'credits,videos,images', include_image_language: 'es,null,en' });
export const getMovieVideos = id => tmdb(`movie/${id}/videos`);

export const getMovieGenres = () => tmdb('genre/movie/list');
export const getMoviesByGenre = (genreId, page) => tmdb('discover/movie', { with_genres: genreId, sort_by: 'popularity.desc', include_adult: false, page });

export const getTvList = (path, page) => tmdb(path, { page });
export const searchTv = (query, page) => tmdb('search/tv', { query, page, include_adult: false });
export const getTv = id => tmdb(`tv/${id}`, { append_to_response: 'credits,videos,images', include_image_language: 'es,null,en' });
export const getTvSeason = (id, seasonNumber) => tmdb(`tv/${id}/season/${seasonNumber}`, { append_to_response: 'videos,images', include_image_language: 'es,null,en' });
