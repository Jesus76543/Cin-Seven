import { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { Link } from 'react-router-dom';
import { ArrowLeft, ArrowRight, Heart, Play, X } from 'lucide-react';
import { getMovies, imageUrl } from '../services/api.js';
import { getFilmAccent } from '../data/cinemaData.js';

export function MovieCard({ movie, onSelect, favoriteIds, onToggleFavorite, mediaType = 'movie' }) {
  const title = movie.title || movie.name;
  const releaseDate = movie.release_date || movie.first_air_date;
  const isFavorite = mediaType === 'movie' && favoriteIds?.has(Number(movie.id));
  return (
    <div className="movie-card">
      <button className="poster-open" onClick={() => onSelect(movie, mediaType)} aria-label={`Ver detalles de ${title}`}>
        <img src={imageUrl(movie.poster_path)} alt={`Póster de ${title}`} loading="lazy" />
        <span className="card-overlay">
          <span className="card-title">{title}</span>
          <span className="card-meta">{releaseDate?.slice(0, 4) || '—'} <span className="rating">★ {movie.vote_average?.toFixed(1) || '—'}</span></span>
        </span>
      </button>
      {mediaType === 'movie' && (
        <button
          className={`favorite-toggle${isFavorite ? ' is-favorite' : ''}`}
          onClick={() => onToggleFavorite(movie)}
          aria-label={isFavorite ? `Quitar ${title} de Mi lista` : `Agregar ${title} a Mi lista`}
          title={isFavorite ? 'Quitar de Mi lista' : 'Agregar a Mi lista'}
        >
          <Heart size={17} fill={isFavorite ? 'currentColor' : 'none'} />
        </button>
      )}
    </div>
  );
}

export function MovieRow({ category, onSelect, favoriteIds, onToggleFavorite, mediaType = 'movie' }) {
  const [movies, setMovies] = useState([]);
  const [error, setError] = useState('');
  useEffect(() => {
    getMovies(category.path)
      .then(data => setMovies(data.results || []))
      .catch(err => setError(err.message));
  }, [category.path]);

  if (error) {
    return (
      <section className="movie-row">
        <h2>{category.title}</h2>
        <p className="inline-error">{error}</p>
      </section>
    );
  }
  return (
    <section id={`row-${category.path.replaceAll('/', '-')}`} className="movie-row">
      <div className="row-heading">
        <h2>{category.title}</h2>
        <div className="row-controls">
          <button
            aria-label="Desplazar a la izquierda"
            onClick={e => e.currentTarget.closest('.movie-row').querySelector('.movie-track').scrollBy({ left: -680, behavior: 'smooth' })}
          >
            <ArrowLeft size={17} />
          </button>
          <button
            aria-label="Desplazar a la derecha"
            onClick={e => e.currentTarget.closest('.movie-row').querySelector('.movie-track').scrollBy({ left: 680, behavior: 'smooth' })}
          >
            <ArrowRight size={17} />
          </button>
        </div>
      </div>
      <div className="movie-track">
        {movies.map(movie => (
          <MovieCard
            key={movie.id}
            movie={movie}
            onSelect={onSelect}
            favoriteIds={favoriteIds}
            onToggleFavorite={onToggleFavorite}
            mediaType={mediaType}
          />
        ))}
      </div>
    </section>
  );
}

function PlaybackPlayer({ movie, episode, onClose }) {
  const [apiVersion, setApiVersion] = useState(2);
  useEffect(() => {
    const onKeyDown = event => { if (event.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [onClose]);

  const embedUrl = episode
    ? `https://www.viduki.net/${apiVersion}/tv/${encodeURIComponent(movie.id)}/${episode.season_number}/${episode.episode_number}?color=f2384f`
    : `https://www.viduki.net/${apiVersion}/movie/${encodeURIComponent(movie.id)}?color=f2384f`;
  const playerTitle = episode ? `${movie.title} · T${episode.season_number} E${episode.episode_number}: ${episode.name || ''}` : movie.title;
  return (
    <div className="stream-player-overlay viduki-player-overlay" onClick={onClose}>
      <section className="stream-player-dialog viduki-player-dialog" onClick={event => event.stopPropagation()}>
        <header>
          <div>
            <strong>{playerTitle}</strong>
            <small>Viduki · {apiVersion === 1 ? 'Multi Server' : apiVersion === 2 ? 'Multi Language' : 'Multi Embeds'}</small>
          </div>
          <button className="close-button" onClick={onClose} aria-label="Cerrar reproductor"><X /></button>
        </header>
        <iframe
          key={embedUrl}
          src={embedUrl}
          title={`Reproductor de ${playerTitle}`}
          allow="autoplay; fullscreen; picture-in-picture; encrypted-media"
          referrerPolicy="strict-origin-when-cross-origin"
          allowFullScreen
        />
        <footer>
          <span>¿No carga? Prueba otra fuente:</span>
          <div className="viduki-sources" aria-label="Fuentes del reproductor">
            {[[2, 'Multi idioma'], [1, 'Multi servidor'], [3, 'Más fuentes']].map(([version, label]) => (
              <button key={version} className={apiVersion === version ? 'active' : ''} onClick={() => setApiVersion(version)}>{label}</button>
            ))}
          </div>
          <a href={embedUrl} target="_blank" rel="noreferrer">Abrir aparte ↗</a>
        </footer>
      </section>
    </div>
  );
}

export function Details({ movie, mediaType = 'movie', close }) {
  const [details, setDetails] = useState(null);
  const [detailError, setDetailError] = useState('');
  const [trailerOpen, setTrailerOpen] = useState(false);
  const [playerOpen, setPlayerOpen] = useState(false);
  const [seasonNumber, setSeasonNumber] = useState(null);
  const [seasonDetails, setSeasonDetails] = useState(null);
  const isTv = mediaType === 'tv';
  const displayTitle = details?.title || details?.name || movie?.title || movie?.name || '';

  useEffect(() => {
    if (!movie) return;
    let active = true;
    setDetails(null);
    setDetailError('');
    setSeasonDetails(null);
    setSeasonNumber(null);
    getMovies(`/${isTv ? 'tv' : 'movie'}/${movie.id}`)
      .then(data => {
        if (active) {
          setDetails(data);
          if (isTv) setSeasonNumber(data.seasons?.find(season => season.season_number > 0)?.season_number ?? data.seasons?.[0]?.season_number ?? null);
        }
      })
      .catch(err => { if (active) setDetailError(err.message); });
    return () => { active = false; };
  }, [movie?.id, isTv]);

  useEffect(() => {
    if (!isTv || !movie?.id || seasonNumber === null) { setSeasonDetails(null); return; }
    let active = true;
    setSeasonDetails(null);
    getMovies(`/tv/${movie.id}/season/${seasonNumber}`)
      .then(data => { if (active) setSeasonDetails(data); })
      .catch(err => { if (active) setDetailError(err.message); });
    return () => { active = false; };
  }, [isTv, movie?.id, seasonNumber]);

  useEffect(() => {
    if (!movie) return;
    const onKeyDown = event => { if (event.key === 'Escape') close(); };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [movie, close]);

  if (!movie) return null;
  const film = details || movie;
  const trailer = film.videos?.results?.find(video => video.site === 'YouTube' && video.type === 'Trailer') || film.videos?.results?.find(video => video.site === 'YouTube' && video.type === 'Teaser');
  const director = isTv ? film.created_by?.[0] : film.credits?.crew?.find(person => person.job === 'Director');
  const cast = film.credits?.cast?.slice(0, 5) || [];
  const backdrop = film.backdrop_path || movie.backdrop_path;
  const releaseDate = isTv ? film.first_air_date : film.release_date;
  const duration = isTv ? film.episode_run_time?.[0] : film.runtime;
  const stills = film.images?.backdrops?.filter(still => still.file_path !== backdrop).slice(0, 6) || [];
  const currentEpisode = seasonDetails?.episodes?.[0];
  const playEpisode = episode => setPlayerOpen(episode || true);

  return (
    <div className="modal-backdrop detail-backdrop-layer" onClick={close}>
      <article
        className="detail-modal"
        onClick={event => event.stopPropagation()}
        style={{
          '--film-backdrop': backdrop ? `url(${imageUrl(backdrop, 'original')})` : 'none',
          '--film-accent': getFilmAccent({ ...film, title: displayTitle }),
        }}
      >
        <button className="close-button" onClick={close} aria-label="Cerrar"><X /></button>
        <header className="detail-nav">
          <Link className="detail-wordmark" to="/" onClick={close}><img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN" /></Link>
          <span>FICHA DE {isTv ? 'SERIE' : 'PELÍCULA'}</span>
          <span className="detail-nav-year">{releaseDate?.slice(0, 4) || 'CIN SEVEN'}</span>
        </header>
        <div className="detail-layout">
          <section className="detail-main">
            <div className="detail-main-copy">
              <h2>{displayTitle}</h2>
              {film.tagline && <p className="detail-tagline">“{film.tagline}”</p>}
              <div className="detail-meta">
                <span>{releaseDate?.slice(0, 4) || 'Año no disponible'}</span>
                {duration ? <span>{isTv ? `${duration} min por episodio` : `${Math.floor(duration / 60)} h ${duration % 60} min`}</span> : null}
                <span className="detail-score">★ {film.vote_average?.toFixed(1) || '—'}</span>
                <span>{film.original_language?.toUpperCase()}</span>
                {isTv && film.number_of_seasons ? <span>{film.number_of_seasons} {film.number_of_seasons === 1 ? 'temporada' : 'temporadas'}</span> : null}
              </div>
              <div className="detail-genres">{film.genres?.map(genre => <span key={genre.id}>{genre.name}</span>)}</div>
              <p className="detail-overview">{film.overview || 'La sinopsis todavía no está disponible.'}</p>
              <div className="hero-actions">
                {isTv ? (
                  <button className="button button-primary" disabled={!film.id || !currentEpisode} onClick={() => playEpisode(currentEpisode)}>
                    <Play size={17} fill="currentColor" />Ver primer episodio
                  </button>
                ) : (
                  <button className="button button-primary" disabled={!film.id} onClick={() => setPlayerOpen(true)}>
                    <Play size={17} fill="currentColor" />Reproducir película
                  </button>
                )}
                <button className="button button-secondary" disabled={!trailer} onClick={() => trailer && setTrailerOpen(true)}>
                  <Play size={17} fill="currentColor" />{trailer ? 'Ver tráiler' : 'Tráiler no disponible'}
                </button>
                <button className="button button-secondary" onClick={close}>Volver al catálogo</button>
              </div>
            </div>
            <div className="detail-cast-strip">
              {director && <div><span>{isTv ? 'CREADA POR' : 'DIRECCIÓN'}</span><strong>{director.name}</strong></div>}
              {cast.length > 0 && <div className="detail-cast"><span>REPARTO</span><strong>{cast.map(person => person.name).join(' · ')}</strong></div>}
            </div>
          </section>
          <aside className="detail-aside">
            {film.poster_path && <img className="detail-poster" src={imageUrl(film.poster_path)} alt={`Póster de ${displayTitle}`} />}
            {trailer ? (
              <button
                className="trailer-card"
                onClick={() => setTrailerOpen(true)}
                style={{ backgroundImage: `linear-gradient(0deg,rgba(0,0,0,.83),rgba(0,0,0,.06)),url(${imageUrl(backdrop || film.poster_path)})` }}
              >
                <span><Play size={17} fill="currentColor" /></span> VER TRÁILER
              </button>
            ) : (
              <div className="detail-aside-note">
                <span>{isTv ? 'TEMPORADAS' : 'ESTRENO'}</span>
                <strong>{isTv ? film.number_of_seasons || 'Por confirmar' : releaseDate || 'Fecha por confirmar'}</strong>
                {director && <><span>{isTv ? 'CREADA POR' : 'DIRECCIÓN'}</span><strong>{director.name}</strong></>}
              </div>
            )}
            {detailError && <p className="inline-error">{detailError}</p>}
          </aside>
        </div>

        {isTv && (
          <section className="series-episodes">
            <div className="detail-gallery-heading">
              <span>EPISODIOS</span>
              <label>
                <span>Temporada</span>
                <select value={seasonNumber ?? ''} onChange={event => setSeasonNumber(Number(event.target.value))}>
                  {film.seasons?.map(season => <option key={season.id} value={season.season_number}>{season.name}</option>)}
                </select>
              </label>
            </div>
            {seasonDetails?.episodes?.length ? (
              <div className="series-episode-list">
                {seasonDetails.episodes.map(episode => (
                  <button key={episode.id} onClick={() => playEpisode(episode)}>
                    <span className="series-episode-number">{String(episode.episode_number).padStart(2, '0')}</span>
                    {episode.still_path ? <img src={imageUrl(episode.still_path, 'w300')} alt="" loading="lazy" /> : <span className="series-episode-placeholder"><Play size={18} /></span>}
                    <span className="series-episode-copy">
                      <strong>{episode.name || `Episodio ${episode.episode_number}`}</strong>
                      <small>{episode.runtime ? `${episode.runtime} min · ` : ''}{episode.air_date || ''}</small>
                      <span>{episode.overview || 'Sinopsis del episodio no disponible.'}</span>
                    </span>
                    <Play className="series-episode-play" size={17} fill="currentColor" />
                  </button>
                ))}
              </div>
            ) : (
              <p className="muted">{seasonNumber === null ? 'Cargando episodios…' : 'No hay episodios disponibles para esta temporada.'}</p>
            )}
          </section>
        )}

        {stills.length > 0 && (
          <section className="detail-gallery">
            <div className="detail-gallery-heading">
              <span>UN VISTAZO A LA HISTORIA</span>
              <span>{stills.length} FOTOGRAMAS</span>
            </div>
            <div className="detail-gallery-track">
              {stills.map((still, index) => (
                <img
                  key={still.file_path}
                  src={imageUrl(still.file_path, 'w780')}
                  alt={'Escena ' + (index + 1) + ' de ' + displayTitle}
                  loading="lazy"
                  style={{ '--still-delay': (index * 65) + 'ms' }}
                />
              ))}
            </div>
          </section>
        )}

        <div className="detail-footer"><span>CIN <b>SEVEN</b></span><span>DATOS E IMÁGENES · TMDB</span></div>
      </article>
      {playerOpen && (
        isTv
          ? <PlaybackPlayer movie={{ ...film, title: displayTitle }} episode={playerOpen === true ? currentEpisode : playerOpen} onClose={() => setPlayerOpen(false)} />
          : <PlaybackPlayer movie={film} onClose={() => setPlayerOpen(false)} />
      )}
      {trailerOpen && createPortal(
        <div className="trailer-overlay" onClick={() => setTrailerOpen(false)}>
          <section className="trailer-player" onClick={event => event.stopPropagation()}>
            <button className="close-button" onClick={() => setTrailerOpen(false)} aria-label="Cerrar tráiler"><X /></button>
            <iframe
              src={`https://www.youtube-nocookie.com/embed/${trailer.key}?autoplay=1&rel=0`}
              title={`Tráiler de ${film.title}`}
              allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
              referrerPolicy="strict-origin-when-cross-origin"
              allowFullScreen
            />
          </section>
        </div>,
        document.body,
      )}
    </div>
  );
}
