import { Router } from 'express';
import { z } from 'zod';
import { getMovie, getMovieVideos, getMovieList, getMovieGenres, getMoviesByGenre, searchMovies, getTv, getTvList, getTvSeason, searchTv } from '../services/tmdb.js';

const router = Router();
const idSchema = z.coerce.number().int().positive();
const pageSchema = z.coerce.number().int().min(1).max(500).default(1);

function asyncRoute(handler) {
  return (req, res, next) => Promise.resolve(handler(req, res)).catch(next);
}

router.get('/trending/movie/week', asyncRoute(async (req, res) => res.json(await getMovieList('trending/movie/week', pageSchema.parse(req.query.page)))));
router.get('/movie/popular', asyncRoute(async (req, res) => res.json(await getMovieList('movie/popular', pageSchema.parse(req.query.page)))));
router.get('/movie/now_playing', asyncRoute(async (req, res) => res.json(await getMovieList('movie/now_playing', pageSchema.parse(req.query.page)))));
router.get('/movie/top_rated', asyncRoute(async (req, res) => res.json(await getMovieList('movie/top_rated', pageSchema.parse(req.query.page)))));
router.get('/movie/upcoming', asyncRoute(async (req, res) => res.json(await getMovieList('movie/upcoming', pageSchema.parse(req.query.page)))));
router.get('/genres/movie', asyncRoute(async (req, res) => res.json(await getMovieGenres())));
router.get('/discover/movie', asyncRoute(async (req, res) => {
  const genreId = idSchema.parse(req.query.with_genres);
  res.json(await getMoviesByGenre(genreId, pageSchema.parse(req.query.page)));
}));
router.get('/search/movie', asyncRoute(async (req, res) => {
  const query = z.string().trim().min(1).max(100).parse(req.query.query);
  res.json(await searchMovies(query, pageSchema.parse(req.query.page)));
}));
router.get('/movie/:id', asyncRoute(async (req, res) => res.json(await getMovie(idSchema.parse(req.params.id)))));
router.get('/movie/:id/videos', asyncRoute(async (req, res) => res.json(await getMovieVideos(idSchema.parse(req.params.id)))));

router.get('/trending/tv/week', asyncRoute(async (req, res) => res.json(await getTvList('trending/tv/week', pageSchema.parse(req.query.page)))));
router.get('/tv/popular', asyncRoute(async (req, res) => res.json(await getTvList('tv/popular', pageSchema.parse(req.query.page)))));
router.get('/tv/top_rated', asyncRoute(async (req, res) => res.json(await getTvList('tv/top_rated', pageSchema.parse(req.query.page)))));
router.get('/tv/on_the_air', asyncRoute(async (req, res) => res.json(await getTvList('tv/on_the_air', pageSchema.parse(req.query.page)))));
router.get('/search/tv', asyncRoute(async (req, res) => {
  const query = z.string().trim().min(1).max(100).parse(req.query.query);
  res.json(await searchTv(query, pageSchema.parse(req.query.page)));
}));
router.get('/tv/:id/season/:seasonNumber', asyncRoute(async (req, res) => {
  const seasonNumber = z.coerce.number().int().min(0).max(100).parse(req.params.seasonNumber);
  res.json(await getTvSeason(idSchema.parse(req.params.id), seasonNumber));
}));
router.get('/tv/:id', asyncRoute(async (req, res) => res.json(await getTv(idSchema.parse(req.params.id)))));

export default router;
