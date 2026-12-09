import { lazy, Suspense, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createPortal, flushSync } from 'react-dom';
import { Link, Route, Routes } from 'react-router-dom';
import './tickets.css';
import { Armchair, ArrowDown, ArrowLeft, ArrowRight, CalendarDays, Check, Clock3, Heart, Info, MapPin, Minus, MonitorPlay, Moon, Play, Plus, Search, ShoppingBag, Sun, Ticket, X } from 'lucide-react';
import { authRequest, createTicket, emailTicket, getMovies, getMyTickets, getOccupiedSeats, getSessionToken, imageUrl, setSessionToken } from './services/api.js';

const CinemaRoom3D = lazy(() => import('./CinemaRoom3D.jsx'));

const categories = [
  { title: 'En tendencia', path: '/trending/movie/week' },
  { title: 'Populares', path: '/movie/popular' },
  { title: 'Mejor calificadas', path: '/movie/top_rated' },
  { title: 'Próximamente', path: '/movie/upcoming' },
];
const seriesCategories = [
  { title: 'En tendencia', path: '/trending/tv/week' },
  { title: 'Populares', path: '/tv/popular' },
  { title: 'Mejor calificadas', path: '/tv/top_rated' },
  { title: 'En emisión', path: '/tv/on_the_air' },
];

const genreAccents = {
  28: '#f04b62', 12: '#f0a44b', 16: '#ae74ff', 35: '#f5c451', 80: '#d45d55',
  99: '#58c9bb', 18: '#57a9e8', 10751: '#56d5c4', 14: '#a67bff', 36: '#c8a36e',
  27: '#e34e68', 10402: '#ee71bb', 9648: '#8b83ff', 10749: '#ee799e',
  878: '#54c8ef', 10770: '#87ba75', 53: '#b4d45a', 10752: '#9aaec3', 37: '#dc9b58',
};

function getFilmAccent(film) {
  const genreAccent = film.genres?.map(genre => genreAccents[genre.id]).find(Boolean);
  if (genreAccent) return genreAccent;
  const hash = [...(film.title || 'cin-seven')].reduce((value, char) => value + char.charCodeAt(0), 0);
  return 'hsl(' + (hash % 360) + ' 76% 64%)';
}

function MovieCard({ movie, onSelect, favoriteIds, onToggleFavorite, mediaType = 'movie' }) {
  const title = movie.title || movie.name;
  const releaseDate = movie.release_date || movie.first_air_date;
  const isFavorite = mediaType === 'movie' && favoriteIds?.has(Number(movie.id));
  return <div className="movie-card">
    <button className="poster-open" onClick={() => onSelect(movie, mediaType)} aria-label={`Ver detalles de ${title}`}>
      <img src={imageUrl(movie.poster_path)} alt={`Póster de ${title}`} loading="lazy" />
      <span className="card-overlay"><span className="card-title">{title}</span><span className="card-meta">{releaseDate?.slice(0, 4) || '—'} <span className="rating">★ {movie.vote_average?.toFixed(1) || '—'}</span></span></span>
    </button>
    {mediaType === 'movie' && <button className={`favorite-toggle${isFavorite ? ' is-favorite' : ''}`} onClick={() => onToggleFavorite(movie)} aria-label={isFavorite ? `Quitar ${title} de Mi lista` : `Agregar ${title} a Mi lista`} title={isFavorite ? 'Quitar de Mi lista' : 'Agregar a Mi lista'}><Heart size={17} fill={isFavorite ? 'currentColor' : 'none'} /></button>}
  </div>;
}

function MovieRow({ category, onSelect, favoriteIds, onToggleFavorite, mediaType = 'movie' }) {
  const [movies, setMovies] = useState([]);
  const [error, setError] = useState('');
  useEffect(() => { getMovies(category.path).then(data => setMovies(data.results || [])).catch(err => setError(err.message)); }, [category.path]);
  if (error) return <section className="movie-row"><h2>{category.title}</h2><p className="inline-error">{error}</p></section>;
  return <section id={`row-${category.path.replaceAll('/', '-')}`} className="movie-row"><div className="row-heading"><h2>{category.title}</h2><div className="row-controls"><button aria-label="Desplazar a la izquierda" onClick={e => e.currentTarget.closest('.movie-row').querySelector('.movie-track').scrollBy({ left: -680, behavior: 'smooth' })}><ArrowLeft size={17}/></button><button aria-label="Desplazar a la derecha" onClick={e => e.currentTarget.closest('.movie-row').querySelector('.movie-track').scrollBy({ left: 680, behavior: 'smooth' })}><ArrowRight size={17}/></button></div></div><div className="movie-track">{movies.map(movie => <MovieCard key={movie.id} movie={movie} onSelect={onSelect} favoriteIds={favoriteIds} onToggleFavorite={onToggleFavorite} mediaType={mediaType}/>)}</div></section>;
}

function Details({ movie, mediaType = 'movie', close, onRequireLogin }) {
  const [details, setDetails] = useState(null);
  const [detailError, setDetailError] = useState('');
  const [trailerOpen, setTrailerOpen] = useState(false);
  const [playerOpen, setPlayerOpen] = useState(false);
  const [seasonNumber, setSeasonNumber] = useState(null);
  const [seasonDetails, setSeasonDetails] = useState(null);
  const isTv = mediaType === 'tv';
  const displayTitle = (details?.title || details?.name || movie?.title || movie?.name || '');
  useEffect(() => {
    if (!movie) return;
    let active = true;
    setDetails(null);
    setDetailError('');
    setSeasonDetails(null);
    setSeasonNumber(null);
    getMovies(`/${isTv ? 'tv' : 'movie'}/${movie.id}`).then(data => { if (active) { setDetails(data); if (isTv) setSeasonNumber(data.seasons?.find(season => season.season_number > 0)?.season_number ?? data.seasons?.[0]?.season_number ?? null); } }).catch(err => { if (active) setDetailError(err.message); });
    return () => { active = false; };
  }, [movie?.id, isTv]);
  useEffect(() => {
    if (!isTv || !movie?.id || seasonNumber === null) { setSeasonDetails(null); return; }
    let active = true;
    setSeasonDetails(null);
    getMovies(`/tv/${movie.id}/season/${seasonNumber}`).then(data => { if (active) setSeasonDetails(data); }).catch(err => { if (active) setDetailError(err.message); });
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
  const playEpisode = episode => {
    setPlayerOpen(episode || true);
  };
  return <div className="modal-backdrop detail-backdrop-layer" onClick={close}><article className="detail-modal" onClick={event => event.stopPropagation()} style={{ '--film-backdrop': backdrop ? `url(${imageUrl(backdrop, 'original')})` : 'none', '--film-accent': getFilmAccent({ ...film, title: displayTitle }) }}>
    <button className="close-button" onClick={close} aria-label="Cerrar"><X /></button>
    <header className="detail-nav"><Link className="detail-wordmark" to="/" onClick={close}><img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN" /></Link><span>FICHA DE {isTv ? 'SERIE' : 'PELÍCULA'}</span><span className="detail-nav-year">{releaseDate?.slice(0, 4) || 'CIN SEVEN'}</span></header>
    <div className="detail-layout"><section className="detail-main"><div className="detail-main-copy"><h2>{displayTitle}</h2>{film.tagline && <p className="detail-tagline">“{film.tagline}”</p>}<div className="detail-meta"><span>{releaseDate?.slice(0, 4) || 'Año no disponible'}</span>{duration ? <span>{isTv ? `${duration} min por episodio` : `${Math.floor(duration / 60)} h ${duration % 60} min`}</span> : null}<span className="detail-score">★ {film.vote_average?.toFixed(1) || '—'}</span><span>{film.original_language?.toUpperCase()}</span>{isTv && film.number_of_seasons ? <span>{film.number_of_seasons} {film.number_of_seasons === 1 ? 'temporada' : 'temporadas'}</span> : null}</div><div className="detail-genres">{film.genres?.map(genre => <span key={genre.id}>{genre.name}</span>)}</div><p className="detail-overview">{film.overview || 'La sinopsis todavía no está disponible.'}</p><div className="hero-actions">{isTv ? <button className="button button-primary" disabled={!film.id || !currentEpisode} onClick={() => playEpisode(currentEpisode)}><Play size={17} fill="currentColor"/>Ver primer episodio</button> : <button className="button button-primary" disabled={!film.id} onClick={() => setPlayerOpen(true)}><Play size={17} fill="currentColor"/>Reproducir película</button>}<button className="button button-secondary" disabled={!trailer} onClick={() => trailer && setTrailerOpen(true)}><Play size={17} fill="currentColor"/>{trailer ? 'Ver tráiler' : 'Tráiler no disponible'}</button><button className="button button-secondary" onClick={close}>Volver al catálogo</button></div></div><div className="detail-cast-strip">{director && <div><span>{isTv ? 'CREADA POR' : 'DIRECCIÓN'}</span><strong>{director.name}</strong></div>}{cast.length > 0 && <div className="detail-cast"><span>REPARTO</span><strong>{cast.map(person => person.name).join(' · ')}</strong></div>}</div></section><aside className="detail-aside">{film.poster_path && <img className="detail-poster" src={imageUrl(film.poster_path)} alt={`Póster de ${displayTitle}`} />}{trailer ? <button className="trailer-card" onClick={() => setTrailerOpen(true)} style={{ backgroundImage: `linear-gradient(0deg,rgba(0,0,0,.83),rgba(0,0,0,.06)),url(${imageUrl(backdrop || film.poster_path)})` }}><span><Play size={17} fill="currentColor"/></span> VER TRÁILER</button> : <div className="detail-aside-note"><span>{isTv ? 'TEMPORADAS' : 'ESTRENO'}</span><strong>{isTv ? film.number_of_seasons || 'Por confirmar' : releaseDate || 'Fecha por confirmar'}</strong>{director && <><span>{isTv ? 'CREADA POR' : 'DIRECCIÓN'}</span><strong>{director.name}</strong></>}</div>}{detailError && <p className="inline-error">{detailError}</p>}</aside></div>
    {isTv && <section className="series-episodes"><div className="detail-gallery-heading"><span>EPISODIOS</span><label><span>Temporada</span><select value={seasonNumber ?? ''} onChange={event => setSeasonNumber(Number(event.target.value))}>{film.seasons?.map(season => <option key={season.id} value={season.season_number}>{season.name}</option>)}</select></label></div>{seasonDetails?.episodes?.length ? <div className="series-episode-list">{seasonDetails.episodes.map(episode => <button key={episode.id} onClick={() => playEpisode(episode)}><span className="series-episode-number">{String(episode.episode_number).padStart(2, '0')}</span>{episode.still_path ? <img src={imageUrl(episode.still_path, 'w300')} alt="" loading="lazy"/> : <span className="series-episode-placeholder"><Play size={18}/></span>}<span className="series-episode-copy"><strong>{episode.name || `Episodio ${episode.episode_number}`}</strong><small>{episode.runtime ? `${episode.runtime} min · ` : ''}{episode.air_date || ''}</small><span>{episode.overview || 'Sinopsis del episodio no disponible.'}</span></span><Play className="series-episode-play" size={17} fill="currentColor"/></button>)}</div> : <p className="muted">{seasonNumber === null ? 'Cargando episodios…' : 'No hay episodios disponibles para esta temporada.'}</p>}</section>}
    {stills.length > 0 && <section className="detail-gallery"><div className="detail-gallery-heading"><span>UN VISTAZO A LA HISTORIA</span><span>{stills.length} FOTOGRAMAS</span></div><div className="detail-gallery-track">{stills.map((still, index) => <img key={still.file_path} src={imageUrl(still.file_path, 'w780')} alt={'Escena ' + (index + 1) + ' de ' + displayTitle} loading="lazy" style={{ '--still-delay': (index * 65) + 'ms' }} />)}</div></section>}
    <div className="detail-footer"><span>CIN <b>SEVEN</b></span><span>DATOS E IMÁGENES · TMDB</span></div>
  </article>{playerOpen && (isTv ? <PlaybackPlayer movie={{ ...film, title: displayTitle }} episode={playerOpen === true ? currentEpisode : playerOpen} onClose={() => setPlayerOpen(false)}/> : <PlaybackPlayer movie={film} onClose={() => setPlayerOpen(false)}/>)}
    {trailerOpen && createPortal(<div className="trailer-overlay" onClick={() => setTrailerOpen(false)}><section className="trailer-player" onClick={event => event.stopPropagation()}><button className="close-button" onClick={() => setTrailerOpen(false)} aria-label="Cerrar tráiler"><X/></button><iframe src={`https://www.youtube-nocookie.com/embed/${trailer.key}?autoplay=1&rel=0`} title={`Tráiler de ${film.title}`} allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" referrerPolicy="strict-origin-when-cross-origin" allowFullScreen/></section></div>, document.body)}</div>;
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
  return <div className="stream-player-overlay viduki-player-overlay" onClick={onClose}><section className="stream-player-dialog viduki-player-dialog" onClick={event => event.stopPropagation()}><header><div><strong>{playerTitle}</strong><small>Viduki · {apiVersion === 1 ? 'Multi Server' : apiVersion === 2 ? 'Multi Language' : 'Multi Embeds'}</small></div><button className="close-button" onClick={onClose} aria-label="Cerrar reproductor"><X/></button></header><iframe key={embedUrl} src={embedUrl} title={`Reproductor de ${playerTitle}`} allow="autoplay; fullscreen; picture-in-picture; encrypted-media" referrerPolicy="strict-origin-when-cross-origin" allowFullScreen/><footer><span>¿No carga? Prueba otra fuente:</span><div className="viduki-sources" aria-label="Fuentes del reproductor">{[[2, 'Multi idioma'], [1, 'Multi servidor'], [3, 'Más fuentes']].map(([version, label]) => <button key={version} className={apiVersion === version ? 'active' : ''} onClick={() => setApiVersion(version)}>{label}</button>)}</div><a href={embedUrl} target="_blank" rel="noreferrer">Abrir aparte ↗</a></footer></section></div>;
}

function AuthDialog({ user, onClose, onAuthenticated, onSignOut }) {
  const [mode, setMode] = useState('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [displayName, setDisplayName] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const googleButtonRef = useRef(null);
  const googleClientId = import.meta.env.VITE_GOOGLE_CLIENT_ID;

  useEffect(() => {
    if (user || !googleClientId || !googleButtonRef.current) return;
    let cancelled = false;
    const initializeGoogle = () => {
      if (cancelled || !window.google?.accounts?.id || !googleButtonRef.current) return;
      window.google.accounts.id.initialize({
        client_id: googleClientId,
        callback: async response => {
          setBusy(true);
          setError('');
          try {
            const result = await authRequest('/google', { method: 'POST', body: { credential: response.credential } });
            setSessionToken(result.token);
            onAuthenticated(result.user);
            onClose();
          } catch (requestError) {
            setError(requestError.message);
          } finally {
            setBusy(false);
          }
        },
      });
      window.google.accounts.id.renderButton(googleButtonRef.current, { theme: 'filled_black', size: 'large', shape: 'rectangular', text: 'continue_with', width: 350, logo_alignment: 'left' });
    };
    const existing = document.querySelector('script[data-google-identity]');
    if (window.google?.accounts?.id) initializeGoogle();
    else if (existing) existing.addEventListener('load', initializeGoogle, { once: true });
    else {
      const script = document.createElement('script');
      script.src = 'https://accounts.google.com/gsi/client';
      script.async = true;
      script.defer = true;
      script.dataset.googleIdentity = 'true';
      script.addEventListener('load', initializeGoogle, { once: true });
      document.head.appendChild(script);
    }
    return () => { cancelled = true; existing?.removeEventListener('load', initializeGoogle); };
  }, [user, googleClientId]);

  async function submit(event) {
    event.preventDefault();
    setBusy(true);
    setError('');
    try {
      const result = await authRequest(mode === 'login' ? '/login' : '/register', {
        method: 'POST',
        body: mode === 'login' ? { email, password } : { email, password, displayName },
      });
      setSessionToken(result.token);
      onAuthenticated(result.user);
      onClose();
    } catch (requestError) {
      setError(requestError instanceof TypeError && requestError.message === 'Failed to fetch' ? 'No se pudo conectar con CIN SEVEN. Confirma que PostgreSQL y el backend estén iniciados e inténtalo de nuevo.' : requestError.message);
    } finally {
      setBusy(false);
    }
  }

  return <div className="modal-backdrop" onClick={onClose}><section className="auth-modal" onClick={event => event.stopPropagation()}>
    <button className="close-button" onClick={onClose} aria-label="Cerrar"><X /></button>
    <span className="eyebrow">CIN SEVEN · TU CUENTA</span>
    {user ? <><h2>Hola, {user.profile?.displayName || 'cineasta'}.</h2><p className="auth-copy">Sesión iniciada como {user.email}</p><button className="button button-secondary" onClick={onSignOut}>Cerrar sesión</button></> : <>
      <h2>{mode === 'login' ? 'Qué bueno verte.' : 'Crea tu cuenta.'}</h2>
      <p className="auth-copy">Guarda tus películas favoritas y vuelve a encontrarlas.</p>
      <form onSubmit={submit} className="auth-form">
        {mode === 'register' && <label>Nombre del perfil<input required minLength={2} maxLength={40} value={displayName} onChange={event => setDisplayName(event.target.value)} autoComplete="nickname" /></label>}
        <label>Correo electrónico<input required type="email" maxLength={254} value={email} onChange={event => setEmail(event.target.value)} autoComplete="email" /></label>
        <label>Contraseña<input required type="password" minLength={mode === 'register' ? 8 : 1} maxLength={72} value={password} onChange={event => setPassword(event.target.value)} autoComplete={mode === 'register' ? 'new-password' : 'current-password'} /></label>
        {error && <p className="inline-error" role="alert">{error}</p>}
        <button className="button button-primary auth-submit" disabled={busy}>{busy ? 'Un momento…' : mode === 'login' ? 'Iniciar sesión' : 'Crear cuenta'}</button>
      </form>
      {googleClientId ? <><div className="auth-divider"><span>o</span></div><div className="google-auth-button" ref={googleButtonRef} aria-label="Continuar con Google"/></> : <p className="google-auth-pending">Acceso con Google disponible al completar su configuración.</p>}
      <button className="auth-switch" onClick={() => { setError(''); setMode(mode === 'login' ? 'register' : 'login'); }}>{mode === 'login' ? '¿No tienes cuenta? Crear una' : '¿Ya tienes cuenta? Inicia sesión'}</button>
    </>}
  </section></div>;
}

function DashboardSidebar({ onSelect, onShowFavorites, onOpenAccount }) {
  const [movies, setMovies] = useState([]);
  useEffect(() => { getMovies('/trending/movie/week').then(data => setMovies((data.results || []).slice(1, 5))).catch(() => {}); }, []);
  return <aside className="dashboard-sidebar"><div className="sidebar-label">NUEVO EN CIN SEVEN</div><div className="sidebar-films">{movies.map(movie => <button className="sidebar-film" key={movie.id} onClick={() => onSelect(movie)}><img src={imageUrl(movie.backdrop_path || movie.poster_path, 'w300')} alt=""/><span><strong>{movie.title}</strong><small>★ {movie.vote_average?.toFixed(1) || '—'} · {movie.release_date?.slice(0, 4) || 'Estreno'}</small></span><Play size={13}/></button>)}</div><div className="sidebar-divider"/><div className="sidebar-label">TU ESPACIO</div><button className="sidebar-action" onClick={onShowFavorites}><Heart size={16}/> Mi lista <ArrowRight size={14}/></button><button className="sidebar-action" onClick={onOpenAccount}><span className="sidebar-account-mark">C</span> Mi cuenta <ArrowRight size={14}/></button><div className="sidebar-note"><span className="sidebar-live-dot"/>CATÁLOGO ACTUALIZADO<br/><small>Descubre qué ver hoy</small></div></aside>;
}

const TICKET_STORAGE_KEY = 'cin-seven-demo-tickets';
const cinemaVenues = [
  { id: 'centro', name: 'CIN SEVEN · CENTRO', address: 'Av. Independencia 120 · Centro', rooms: [
    { id: 'prime', name: 'CIN 7 PRIME', format: '4K LASER · DOLBY ATMOS', price: 125, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 10, premiumRows: ['F', 'G'], times: ['12:30', '15:20', '18:10', '21:00'], theme: 'prime' },
    { id: 'imax', name: 'CIN 7 IMAX', format: 'IMAX LASER · PANTALLA GIGANTE', price: 155, premiumSurcharge: 30, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'], seatsPerRow: 12, premiumRows: ['G', 'H'], times: ['11:50', '14:50', '17:50', '20:50'], theme: 'imax' },
    { id: 'luxe', name: 'CIN 7 LUXE', format: 'BUTACA RECLINABLE · ATMOS', price: 185, premiumSurcharge: 0, rows: ['A', 'B', 'C', 'D', 'E'], seatsPerRow: 8, premiumRows: [], times: ['13:10', '16:10', '19:10', '22:10'], theme: 'luxe' },
  ] },
  { id: 'norte', name: 'CIN SEVEN · NORTE', address: 'Paseo del Norte 880 · Zona Norte', rooms: [
    { id: 'premiere', name: 'CIN 7 PREMIÈRE', format: '4K · SONIDO ENVOLVENTE', price: 115, premiumSurcharge: 20, rows: ['A', 'B', 'C', 'D', 'E', 'F'], seatsPerRow: 10, premiumRows: ['E', 'F'], times: ['12:15', '15:15', '18:15', '21:15'], theme: 'prime' },
    { id: 'ultra', name: 'CIN 7 ULTRA', format: 'PANTALLA XL · 4K LASER', price: 145, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 12, premiumRows: ['F', 'G'], times: ['12:45', '15:45', '18:45', '21:45'], theme: 'imax' },
  ] },
  { id: 'sur', name: 'CIN SEVEN · SUR', address: 'Boulevard del Sur 540 · Distrito Sur', rooms: [
    { id: 'studio', name: 'CIN 7 STUDIO', format: '4K · SONIDO CIN SEVEN', price: 99, premiumSurcharge: 15, rows: ['A', 'B', 'C', 'D', 'E', 'F'], seatsPerRow: 8, premiumRows: ['E', 'F'], times: ['13:00', '16:00', '19:00', '22:00'], theme: 'prime' },
    { id: 'black', name: 'CIN 7 BLACK', format: 'PANTALLA PANORÁMICA · ATMOS', price: 135, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 10, premiumRows: ['F', 'G'], times: ['12:00', '15:00', '18:00', '21:00'], theme: 'luxe' },
  ] },
];

function loadDemoTickets() {
  try { const value = JSON.parse(localStorage.getItem(TICKET_STORAGE_KEY) || '[]'); return Array.isArray(value) ? value : []; } catch { return []; }
}

function dateKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

function addCalendarDays(dateString, days) {
  const date = dateString ? new Date(`${dateString}T12:00:00`) : new Date();
  date.setDate(date.getDate() + days);
  return dateKey(date);
}

function formatScreeningDate(dateString) {
  return new Intl.DateTimeFormat('es-MX', { weekday: 'short', day: 'numeric', month: 'short' }).format(new Date(`${dateString}T12:00:00`));
}

function DemoQr({ value }) {
  const size = 25;
  let seed = Array.from(value || 'CINSEVEN').reduce((sum, char) => ((sum * 31) + char.charCodeAt(0)) >>> 0, 17);
  const matrix = Array.from({ length: size }, () => Array(size).fill(false));
  const reserved = Array.from({ length: size }, () => Array(size).fill(false));
  function finder(top, left) {
    for (let y = -1; y <= 7; y += 1) for (let x = -1; x <= 7; x += 1) {
      const row = top + y; const col = left + x;
      if (row < 0 || col < 0 || row >= size || col >= size) continue;
      reserved[row][col] = true;
      matrix[row][col] = y >= 0 && y <= 6 && x >= 0 && x <= 6 && (y === 0 || y === 6 || x === 0 || x === 6 || (x >= 2 && x <= 4 && y >= 2 && y <= 4));
    }
  }
  finder(1, 1); finder(1, size - 8); finder(size - 8, 1);
  for (let index = 9; index < size - 9; index += 1) {
    reserved[7][index] = true; reserved[index][7] = true;
    matrix[7][index] = index % 2 === 0; matrix[index][7] = index % 2 === 0;
  }
  for (let col = size - 1; col >= 0; col -= 1) for (let row = size - 1; row >= 0; row -= 1) if (!reserved[row][col]) {
    seed ^= seed << 13; seed ^= seed >>> 17; seed ^= seed << 5;
    matrix[row][col] = (seed & 1) === 1;
  }
  const modules = [];
  matrix.forEach((row, y) => row.forEach((dark, x) => { if (dark) modules.push(<rect key={`${x}-${y}`} x={x + 1} y={y + 1} width="1" height="1"/>); }));
  return <svg className="ticket-qr" viewBox={`0 0 ${size + 2} ${size + 2}`} role="img" aria-label={`Código QR visual de demostración ${value}`} shapeRendering="crispEdges"><rect width="100%" height="100%" fill="#fff"/><g fill="#17121d">{modules}</g></svg>;
}

function TicketCard({ ticket, active, style, onClick }) {
  return <article className={`digital-ticket${active ? ' is-active' : ''}`} style={style} onClick={onClick}>
    <div className="digital-ticket-art" style={{ backgroundImage: ticket.poster ? `linear-gradient(0deg,rgba(7,8,12,.78),transparent 60%),url(${imageUrl(ticket.poster, 'w500')})` : 'linear-gradient(140deg,#3c103d,#111a53 60%,#e52d4c)' }}>
      <span className="ticket-brand">CIN <b>SEVEN</b> <small>TAQUILLA</small></span>
      <span className="ticket-film-title">{ticket.title}</span>
    </div>
    <div className="digital-ticket-notch left"/><div className="digital-ticket-notch right"/>
    <div className="digital-ticket-info">
      <div className="ticket-facts"><span><small>FECHA</small><strong>{formatScreeningDate(ticket.date)}</strong></span><span><small>HORA</small><strong>{ticket.time}</strong></span></div>
      <div className="ticket-facts"><span><small>COMPLEJO · SALA</small><strong>{ticket.venueShort || 'CENTRO'} · {ticket.hall || 'Sala 1'}</strong></span><span><small>ASIENTOS</small><strong>{ticket.seats.join(', ')}</strong></span></div>
      <div className="ticket-format-line">{ticket.format || 'FUNCIÓN CIN SEVEN'} · ${ticket.total || ticket.price || 0} MXN</div>
      {ticket.venueAddress && <div className="ticket-location-line">{ticket.venueAddress}</div>}
      <div className="ticket-qr-row"><DemoQr value={ticket.code}/><span><strong>BOLETO DIGITAL</strong><small>Código de referencia · no valida entrada</small><b>BOLETO {ticket.code}</b></span></div>
    </div>
  </article>;
}

function TicketCarousel({ tickets }) {
  const [activeIndex, setActiveIndex] = useState(0);
  useEffect(() => { setActiveIndex(Math.max(0, tickets.length - 1)); }, [tickets.length]);
  if (!tickets.length) return <div className="ticket-empty"><Ticket size={27}/><strong>Aún no tienes boletos</strong><span>Elige una película de cartelera o preventa para reservar tus asientos.</span></div>;
  const shift = delta => setActiveIndex(index => (index + delta + tickets.length) % tickets.length);
  return <div className="ticket-carousel">
    <div className="ticket-carousel-stage">
      {tickets.map((ticket, index) => {
        let offset = index - activeIndex;
        if (offset > tickets.length / 2) offset -= tickets.length;
        if (offset < -tickets.length / 2) offset += tickets.length;
        if (Math.abs(offset) > 2) return null;
        return <TicketCard key={ticket.code} ticket={ticket} active={offset === 0} onClick={() => setActiveIndex(index)} style={{ transform: `translateX(${offset * 34}px) rotate(${offset * -4}deg) scale(${offset === 0 ? 1 : .93})`, zIndex: 10 - Math.abs(offset), opacity: Math.abs(offset) > 1 ? 0 : 1, pointerEvents: Math.abs(offset) > 1 ? 'none' : 'auto' }}/>;
      })}
    </div>
    <div className="ticket-carousel-controls"><button onClick={() => shift(-1)} aria-label="Boleto anterior"><ArrowLeft size={17}/></button><span>{activeIndex + 1} / {tickets.length}</span><button onClick={() => shift(1)} aria-label="Boleto siguiente"><ArrowRight size={17}/></button></div>
  </div>;
}

function DemoPaymentDialog({ movieTitle, total, customerEmail, customerName, onClose, onPay }) {
  const [name, setName] = useState(customerName || '');
  const [card, setCard] = useState('4242 4242 4242 4242');
  const [expiry, setExpiry] = useState('12/30');
  const [cvv, setCvv] = useState('123');
  const [error, setError] = useState('');
  const [processing, setProcessing] = useState(false);
  const paymentTimer = useRef(null);
  useEffect(() => () => window.clearTimeout(paymentTimer.current), []);
  function submit(event) {
    event.preventDefault();
    if (card.replace(/\D/g, '') !== '4242424242424242') { setError('Usa la tarjeta de prueba precargada.'); return; }
    setError('');
    setProcessing(true);
    paymentTimer.current = window.setTimeout(() => onPay(), 800);
  }
  return <div className="demo-payment-overlay" onClick={onClose}><section className="demo-payment-dialog" onClick={event => event.stopPropagation()}><button className="close-button" onClick={onClose} aria-label="Cerrar pago"><X/></button><span className="eyebrow"><Ticket size={14}/> CIN SEVEN · PAGO DE PRUEBA</span><h2>Finaliza tu compra</h2><p className="payment-description">{movieTitle} · Cuenta: {customerEmail}</p><div className="payment-order"><span>Boletos seleccionados</span><strong>{'$' + total} MXN</strong></div><form className="demo-payment-form" onSubmit={submit}><label>Titular<input required autoComplete="cc-name" value={name} onChange={event => setName(event.target.value)} placeholder="Nombre del titular"/></label><label>Tarjeta de prueba<input required inputMode="numeric" autoComplete="off" value={card} onChange={event => setCard(event.target.value.replace(/[^0-9 ]/g, '').slice(0, 23))}/></label><div className="payment-fields"><label>Vencimiento<input required pattern="(0[1-9]|1[0-2])/[0-9]{2}" maxLength={5} value={expiry} onChange={event => setExpiry(event.target.value.replace(/[^0-9/]/g, '').slice(0, 5))}/></label><label>CVV<input required pattern="[0-9]{3,4}" maxLength={4} value={cvv} onChange={event => setCvv(event.target.value.replace(/[^0-9]/g, '').slice(0, 4))}/></label></div>{error && <p className="inline-error" role="alert">{error}</p>}<div className="demo-card-notice"><strong>Pago de prueba · no se procesa ningún cargo</strong><span>Tarjeta de prueba: 4242 4242 4242 4242 · No uses una tarjeta real. Los datos de la tarjeta no se envían ni guardan.</span></div><button className="button button-primary booking-submit" type="submit" disabled={processing}>{processing ? 'Procesando…' : 'Pagar ' + '$' + total + ' MXN'}</button></form></section></div>;
}

function TicketBookingDialog({ movie, presale, existingTickets, customerEmail, customerName, onClose, onPurchased }) {
  const startDate = presale && movie.release_date && movie.release_date >= dateKey(new Date()) ? movie.release_date : dateKey(new Date());
  const dates = [0, 1, 2].map(offset => addCalendarDays(startDate, offset));
  const [date, setDate] = useState(dates[0]);
  const [venueId, setVenueId] = useState(cinemaVenues[0].id);
  const [roomId, setRoomId] = useState(cinemaVenues[0].rooms[0].id);
  const venue = cinemaVenues.find(item => item.id === venueId) || cinemaVenues[0];
  const room = venue.rooms.find(item => item.id === roomId) || venue.rooms[0];
  const [time, setTime] = useState(room.times[1]);
  const [selectedSeats, setSelectedSeats] = useState([]);
  const [seatZone, setSeatZone] = useState('all');
  const [ticket, setTicket] = useState(null);
  const [paymentStep, setPaymentStep] = useState(false);
  const [occupiedSeats, setOccupiedSeats] = useState([]);
  const [seatError, setSeatError] = useState('');
  const eventKey = `${movie.id}-${venueId}-${room.id}-${date}-${time}`;
  const localTaken = existingTickets.filter(item => item.eventKey === eventKey).flatMap(item => item.seats);
  const taken = Array.from(new Set([...occupiedSeats, ...localTaken]));
  useEffect(() => {
    let active = true;
    setSeatError('');
    getOccupiedSeats(eventKey)
      .then(list => {
        if (!active) return;
        setOccupiedSeats(list);
        setSelectedSeats(current => current.filter(seat => !list.includes(seat)));
      })
      .catch(() => {});
    return () => { active = false; };
  }, [eventKey]);
  const firstZoneEnd = Math.ceil(room.rows.length / 3);
  const secondZoneEnd = Math.ceil(room.rows.length * 2 / 3);
  const seatZones = [
    { id: 'front', label: 'Frontal', rows: room.rows.slice(0, firstZoneEnd) },
    { id: 'center', label: 'Centro', rows: room.rows.slice(firstZoneEnd, secondZoneEnd) },
    { id: 'back', label: room.premiumRows.length ? 'Preferente' : 'Posterior', rows: room.rows.slice(secondZoneEnd) },
  ].filter(zone => zone.rows.length);
  const activeSeatZone = seatZone === 'all' ? { id: 'all', label: 'Sala completa', rows: room.rows } : seatZones.find(zone => zone.id === seatZone) || { id: 'all', label: 'Sala completa', rows: room.rows };
  const seatPrice = seat => room.price + (room.premiumRows.includes(seat[0]) ? room.premiumSurcharge : 0);
  const totalPrice = selectedSeats.reduce((total, seat) => total + seatPrice(seat), 0);
  useEffect(() => {
    const onKeyDown = event => { if (event.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [onClose]);

  function toggleSeat(seat) {
    if (taken.includes(seat)) return;
    setSelectedSeats(current => current.includes(seat) ? current.filter(item => item !== seat) : current.length >= 6 ? current : [...current, seat]);
  }

  async function createDemoTickets() {
    if (!selectedSeats.length) return;
    setSeatError('');
    const code = 'CS' + Date.now().toString(36).toUpperCase();
    const payment = { method: 'Tarjeta de prueba', status: 'APROBADO', reference: 'C7PAY' + Date.now().toString(36).toUpperCase() };
    const newTicket = { code, eventKey, movieId: movie.id, title: movie.title, poster: movie.poster_path, date, time, venue: venue.name, venueShort: venue.name.replace('CIN SEVEN · ', ''), venueAddress: venue.address, hall: room.name, format: room.format, seats: selectedSeats, price: room.price, total: totalPrice, demo: true, customerEmail, payment, createdAt: new Date().toISOString() };
    try {
      const savedTicket = await createTicket(newTicket);
      setOccupiedSeats(current => Array.from(new Set([...current, ...savedTicket.seats])));
      const sendingTicket = { ...savedTicket, emailStatus: 'sending' };
      onPurchased(sendingTicket);
      setTicket(sendingTicket);
      setPaymentStep(false);
      try {
        await emailTicket(savedTicket);
        const sentTicket = { ...savedTicket, emailStatus: 'sent' };
        onPurchased(sentTicket);
        setTicket(sentTicket);
      } catch (error) {
        const failedTicket = { ...savedTicket, emailStatus: 'failed', emailError: error.message };
        onPurchased(failedTicket);
        setTicket(failedTicket);
      }
    } catch (error) {
      setPaymentStep(false);
      if (error.status === 409 && Array.isArray(error.occupiedSeats)) {
        setOccupiedSeats(error.occupiedSeats);
        setSelectedSeats(current => current.filter(seat => !error.occupiedSeats.includes(seat)));
      }
      setSeatError(error.message || 'No se pudo completar la compra.');
    }
  }

  async function resendTicketEmail() {
    setTicket(current => ({ ...current, emailStatus: 'sending', emailError: '' }));
    try {
      await emailTicket(ticket);
      const sentTicket = { ...ticket, emailStatus: 'sent', emailError: '' };
      onPurchased(sentTicket);
      setTicket(sentTicket);
    } catch (error) {
      const failedTicket = { ...ticket, emailStatus: 'failed', emailError: error.message };
      onPurchased(failedTicket);
      setTicket(failedTicket);
    }
  }

  return <div className="ticket-booking-overlay" onClick={onClose}><section className="ticket-booking-dialog" onClick={event => event.stopPropagation()}>
    <div className="ticket-booking-mobilebar"><span>CIN SEVEN · TAQUILLA</span><button type="button" onClick={onClose} aria-label="Cerrar taquilla"><X size={18}/></button></div>
    <button className="close-button" onClick={onClose} aria-label="Cerrar taquilla"><X/></button>
    {ticket ? <div className="ticket-booked-state"><span className="eyebrow"><Ticket size={14}/> BOLETO LISTO</span><h2>¡Tu noche de cine está lista!</h2><p>Pago de prueba aprobado por {'$' + ticket.total} MXN. Referencia {ticket.payment.reference}. No se realizó ningún cargo.</p><p className="ticket-email-status" role="status">{ticket.emailStatus === 'sending' ? 'Enviando boleto por correo…' : ticket.emailStatus === 'sent' ? `Boleto enviado a ${customerEmail}` : `No se pudo enviar el correo: ${ticket.emailError || 'revisa la configuración del servidor'}`}</p>{ticket.emailStatus === 'failed' && <button className="button button-secondary" onClick={resendTicketEmail}>Reintentar envío</button>}<TicketCarousel tickets={[ticket]}/><button className="button button-primary" onClick={onClose}>Volver a taquilla</button></div> : <>
      <div className="ticket-booking-heading"><span className="eyebrow"><Ticket size={14}/> CIN SEVEN · TAQUILLA</span><h2>{movie.title}</h2><p>{presale ? 'PREVENTA · Elige tu función de estreno' : 'EN CARTELERA · Elige tu función'}</p></div>
      <div className="booking-step"><label className="booking-label"><MapPin size={16}/> Complejo</label><div className="booking-options venue-options">{cinemaVenues.map(item => <button key={item.id} className={venueId === item.id ? 'booking-option selected' : 'booking-option'} onClick={() => { setVenueId(item.id); setRoomId(item.rooms[0].id); setTime(item.rooms[0].times[1]); setSelectedSeats([]); setSeatZone('all'); }}><strong>{item.name.replace('CIN SEVEN · ', '')}</strong><small>{item.address.split(' · ')[1]}</small></button>)}</div></div>
      <div className="booking-step"><label className="booking-label"><MonitorPlay size={16}/> Sala y formato</label><div className="booking-options room-options">{venue.rooms.map(item => <button key={item.id} className={room.id === item.id ? 'booking-option selected room-option' : 'booking-option room-option'} onClick={() => { setRoomId(item.id); setTime(item.times[1]); setSelectedSeats([]); setSeatZone('all'); }}><strong>{item.name}</strong><small>{item.format}</small><em>Desde ${item.price} MXN</em></button>)}</div></div>
      <div className="booking-step"><label className="booking-label"><CalendarDays size={16}/> {presale ? 'Fecha de estreno' : 'Día de función'}</label><div className="booking-options">{dates.map(value => <button key={value} className={date === value ? 'booking-option selected' : 'booking-option'} onClick={() => { setDate(value); setSelectedSeats([]); }}><strong>{formatScreeningDate(value)}</strong>{presale && value === startDate && <small>ESTRENO</small>}</button>)}</div></div>
      <div className="booking-step"><label className="booking-label"><Clock3 size={16}/> Funciones <span>{room.name} · {room.format.split(' · ')[0]}</span></label><div className="booking-options time-options">{room.times.map(value => <button key={value} className={time === value ? 'booking-option selected' : 'booking-option'} onClick={() => { setTime(value); setSelectedSeats([]); }}>{value}<small>DISPONIBLE</small></button>)}</div></div>
      <div className="booking-step seat-selection-step"><div className="seat-selection-heading"><label className="booking-label"><Armchair size={16}/> Explora la sala y elige tus asientos</label><span>Máximo 6 · Arrastra para girar, rueda para acercarte y toca una butaca. Pulsa Preferente F–G para centrar las últimas filas.</span></div><div className="cinema-zone-controls" role="group" aria-label="Acercamiento de la sala"><button aria-pressed={seatZone === 'all'} className={seatZone === 'all' ? 'active' : ''} onClick={() => setSeatZone('all')}>Sala completa</button>{seatZones.map(zone => <button key={zone.id} aria-pressed={seatZone === zone.id} className={seatZone === zone.id ? 'active' : ''} onClick={() => setSeatZone(zone.id)}>{zone.label}<small>{zone.rows[0]}–{zone.rows[zone.rows.length - 1]}</small></button>)}</div><Suspense fallback={<div className="cinema-3d-loading">Preparando la sala inmersiva…</div>}><CinemaRoom3D room={room} backdrop={movie.backdrop_path} poster={movie.poster_path} seatZone={activeSeatZone} selectedSeats={selectedSeats} taken={taken} onToggleSeat={toggleSeat} normalPrice={room.price} premiumSurcharge={room.premiumSurcharge}/></Suspense><details className="cinema-accessible-seat-list"><summary>Elegir asiento desde una lista</summary><div>{room.rows.flatMap(row => Array.from({ length: room.seatsPerRow }, (_, index) => { const id = `${row}${index + 1}`; const disabled = taken.includes(id) || (seatZone !== 'all' && !activeSeatZone.rows.includes(row)); return <button key={id} type="button" disabled={disabled} aria-pressed={selectedSeats.includes(id)} className={selectedSeats.includes(id) ? 'selected' : ''} onClick={() => toggleSeat(id)}>{id}</button>; }))}</div></details><div className="seat-legend"><span><i/>Disponible</span><span><i className="chosen"/>Tu selección</span><span><i className="taken"/>Ocupado</span><span><i className="premium"/>Preferente · +${room.premiumSurcharge}</span></div></div>
      <div className="booking-checkout-dock">{seatError && <p className="auth-error" role="alert" style={{ marginBottom: '8px' }}>{seatError}</p>}<div className="booking-summary"><div><small>{movie.title} · {formatScreeningDate(date)} · {time}</small><strong>{selectedSeats.length} {selectedSeats.length === 1 ? 'asiento' : 'asientos'}</strong><span>{venue.name} · {room.name} · {selectedSeats.length ? selectedSeats.join(', ') : 'Elige asientos'}</span></div><strong>${totalPrice} MXN</strong></div>
        <button className="button button-primary booking-submit" disabled={!selectedSeats.length} onClick={() => setPaymentStep(true)}>Continuar al pago · {'$' + totalPrice} MXN</button>
        <p className="demo-payment-note">Pago de prueba: no se procesa ningún cargo real.</p></div>
    </>}
  {paymentStep && <DemoPaymentDialog movieTitle={movie.title} total={totalPrice} customerEmail={customerEmail} customerName={customerName} onClose={() => setPaymentStep(false)} onPay={createDemoTickets}/>}
   </section></div>;
}

const concessionProducts = [
  { id: 'classic-popcorn', name: 'Palomitas clásicas', description: 'Recién hechas · tamaño grande', price: 89, image: '/assets/concessions/palomitas-clasicas.jpg', category: 'Palomitas', tag: 'FAVORITAS', accent: '#c72e45' },
  { id: 'caramel-popcorn', name: 'Palomitas caramelo', description: 'Crujientes con caramelo dulce', price: 109, image: '/assets/concessions/palomitas-caramelo.jpg', category: 'Palomitas', tag: 'DULCES', accent: '#d68a36' },
  { id: 'butter-popcorn', name: 'Palomitas mantequilla', description: 'Extra mantequilla · tamaño jumbo', price: 99, image: '/assets/concessions/popcorn.jpg', category: 'Palomitas', tag: 'JUMBO', accent: '#bd7c29' },
  { id: 'soda', name: 'Refresco', description: '600 ml · elige tu sabor favorito', price: 59, image: '/assets/concessions/refresco-helado.jpg', category: 'Bebidas', tag: 'BEBIDAS', accent: '#6c50cf' },
  { id: 'water', name: 'Agua natural', description: 'Agua embotellada · 600 ml', price: 39, image: '/assets/concessions/agua-purificada.jpg', category: 'Bebidas', tag: 'FRESCA', accent: '#348aa8' },
  { id: 'nachos', name: 'Nachos con queso', description: 'Totopos crujientes · queso caliente', price: 99, image: '/assets/concessions/nachos.jpg', category: 'Snacks', tag: 'ANTOJOS', accent: '#d06d28' },
  { id: 'hotdog', name: 'Hot dog clásico', description: 'Pan suave · salchicha · aderezos', price: 89, image: '/assets/concessions/hot-dog-clasico.jpg', category: 'Snacks', tag: 'RECIÉN HECHO', accent: '#b84733' },
  { id: 'chocolate', name: 'Chocolate de cine', description: 'Barra de chocolate con leche', price: 49, image: '/assets/concessions/chocolates.jpg', category: 'Snacks', tag: 'DULCE', accent: '#80503c' },
  { id: 'combo-pareja', name: 'Combo pareja', description: 'Palomitas grandes · 2 refrescos · chocolate', price: 199, image: '/assets/concessions/combo-pareja.jpg', category: 'Combos', combo: true, tag: 'FAVORITO', accent: '#bb2d57' },
  { id: 'combo-amigos', name: 'Combo entre amigos', description: 'Palomitas · nachos · 3 bebidas', price: 279, image: '/assets/concessions/combo-amigos.jpg', category: 'Combos', combo: true, tag: 'PARA COMPARTIR', accent: '#5947bb' },
  { id: 'combo-familiar', name: 'Combo familiar', description: 'Palomitas jumbo · nachos · 4 bebidas', price: 329, image: '/assets/concessions/combo-familiar.jpg', category: 'Combos', combo: true, tag: 'GRAN FORMATO', accent: '#346f59' },
  { id: 'combo-maraton', name: 'Combo maratón', description: '2 palomitas · 2 nachos · 4 bebidas', price: 359, images: ['/assets/concessions/popcorn.jpg', '/assets/concessions/soda-cup.jpg', '/assets/concessions/nachos.jpg'], category: 'Combos', combo: true, tag: 'PARA LA FUNCIÓN', accent: '#324b91' },
  { id: 'club-duo', name: 'Combo Dúo Club', description: 'Palomitas grandes · 2 refrescos · precio exclusivo de socio', price: 169, images: ['/assets/concessions/palomitas-clasicas.jpg', '/assets/concessions/refresco-helado.jpg'], category: 'Combos', combo: true, tag: 'PRECIO CLUB', accent: '#a72b50' },
  { id: 'club-maraton', name: 'Combo Maratón Club', description: '2 palomitas · nachos · 4 bebidas · precio exclusivo de socio', price: 319, images: ['/assets/concessions/popcorn.jpg', '/assets/concessions/soda-cup.jpg', '/assets/concessions/nachos.jpg'], category: 'Combos', combo: true, tag: 'PRECIO CLUB', accent: '#5a48a8' },
  { id: 'collectible-bucket', name: 'Palomera colección Dune', description: 'Edición especial · dos modelos', price: 249, image: '/assets/concessions/palomera-dune.jpg', category: 'Coleccionables', tag: 'COLECCIONABLE', accent: '#3d5968' },
  { id: 'collectible-cup', name: 'Vaso CIN SEVEN', description: 'Vaso reutilizable · edición de colección', price: 169, image: '/assets/concessions/soda-cup.jpg', category: 'Coleccionables', tag: 'EDICIÓN CIN SEVEN', accent: '#bb2841' },
];

const concessionCategories = ['Todo', 'Combos', 'Palomitas', 'Bebidas', 'Snacks', 'Coleccionables'];

function TicketOffice({ onBack, user, onRequireLogin }) {
  const [nowPlaying, setNowPlaying] = useState([]);
  const [upcoming, setUpcoming] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedMovie, setSelectedMovie] = useState(null);
  const [pendingMovie, setPendingMovie] = useState(null);
  const [tickets, setTickets] = useState(loadDemoTickets);
  const [showMyTickets, setShowMyTickets] = useState(false);
  const [showConcessions, setShowConcessions] = useState(false);
  const [showClub, setShowClub] = useState(false);
  const [concessionCart, setConcessionCart] = useState({});
  const [concessionOrder, setConcessionOrder] = useState(null);
  const [activeConcessionCategory, setActiveConcessionCategory] = useState('Todo');
  const [featuredConcessionId, setFeaturedConcessionId] = useState(concessionProducts[0].id);
  useEffect(() => { if (user && pendingMovie) { setSelectedMovie(pendingMovie); setPendingMovie(null); } }, [user, pendingMovie]);
  useEffect(() => {
    if (!user?.email) return;
    let active = true;
    getMyTickets()
      .then(serverTickets => {
        if (!active) return;
        localStorage.setItem(TICKET_STORAGE_KEY, JSON.stringify(serverTickets));
        setTickets(serverTickets);
      })
      .catch(() => {});
    return () => { active = false; };
  }, [user?.email]);
  useEffect(() => {
    let active = true;
    Promise.all([getMovies('/movie/now_playing'), getMovies('/movie/upcoming')])
      .then(([playingData, upcomingData]) => { if (active) { setNowPlaying(playingData.results || []); setUpcoming(upcomingData.results || []); } })
      .catch(err => { if (active) setError(err.message); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, []);
  function chooseMovie(movie, presale) {
    if (!user) { setPendingMovie({ movie, presale }); onRequireLogin(); return; }
    setSelectedMovie({ movie, presale });
  }
  function saveTicket(ticket) {
    const updated = [ticket, ...tickets.filter(item => item.code !== ticket.code)];
    localStorage.setItem(TICKET_STORAGE_KEY, JSON.stringify(updated));
    setTickets(updated);
  }
  const userTickets = user?.email ? tickets.filter(ticket => String(ticket.customerEmail || "").trim().toLowerCase() === user.email.trim().toLowerCase()) : [];
  const concessionCount = Object.values(concessionCart).reduce((sum, quantity) => sum + quantity, 0);
  const concessionTotal = concessionProducts.reduce((sum, product) => sum + product.price * (concessionCart[product.id] || 0), 0);
  const visibleConcessions = activeConcessionCategory === 'Todo' ? concessionProducts : concessionProducts.filter(product => product.category === activeConcessionCategory);
  const featuredConcession = concessionProducts.find(product => product.id === featuredConcessionId) || concessionProducts[0];
  function selectConcessionCategory(category) {
    setActiveConcessionCategory(category);
    const nextFeatured = category === 'Todo' ? concessionProducts[0] : concessionProducts.find(product => product.category === category);
    if (nextFeatured) setFeaturedConcessionId(nextFeatured.id);
  }
  function stepFeaturedConcession(direction) {
    const currentIndex = Math.max(0, visibleConcessions.findIndex(product => product.id === featuredConcession.id));
    const nextIndex = (currentIndex + direction + visibleConcessions.length) % visibleConcessions.length;
    setFeaturedConcessionId(visibleConcessions[nextIndex].id);
  }
  function changeConcessionQuantity(productId, amount) {
    setConcessionCart(current => {
      const nextQuantity = Math.max(0, (current[productId] || 0) + amount);
      const next = { ...current };
      if (nextQuantity) next[productId] = nextQuantity;
      else delete next[productId];
      return next;
    });
  }
  function buyConcessions() {
    if (!concessionCount) return;
    if (!user) { onRequireLogin(); return; }
    const items = concessionProducts.filter(product => concessionCart[product.id]).map(product => ({ ...product, quantity: concessionCart[product.id] }));
    setConcessionOrder({ items, total: concessionTotal, number: `C7-${Date.now().toString().slice(-6)}` });
    setConcessionCart({});
  }
  const playingIds = new Set(nowPlaying.map(movie => Number(movie.id)));
  const presaleMovies = upcoming.filter(movie => !playingIds.has(Number(movie.id)) && (!movie.release_date || movie.release_date >= dateKey(new Date())));
  const renderMovie = (movie, presale) => <article className="office-movie" key={`${presale ? 'pre' : 'now'}-${movie.id}`}>
    <button className="office-poster" onClick={() => chooseMovie(movie, presale)} aria-label={`Elegir función para ${movie.title}`}><img src={imageUrl(movie.poster_path)} alt={`Póster de ${movie.title}`} loading="lazy"/><span className={`office-ribbon${presale ? ' presale' : ''}`}>{presale ? 'PREVENTA' : 'CARTELERA'}</span><span className="office-poster-play"><Ticket size={18}/></span></button>
    <div className="office-movie-info"><div><strong>{movie.title}</strong><small>{presale && movie.release_date ? `Estreno · ${formatScreeningDate(movie.release_date)}` : `★ ${movie.vote_average?.toFixed(1) || '—'} · ${movie.release_date?.slice(0,4) || 'Cine'}`}</small></div><button onClick={() => chooseMovie(movie, presale)}>{presale ? 'Preventa' : 'Funciones'} <ArrowRight size={14}/></button></div>
  </article>;
  return <main className="ticket-office-page">
    <div className="ticket-office-top"><button className="ticket-back" onClick={onBack}><ArrowLeft size={16}/> Volver al catálogo</button><span className="ticket-office-kicker">CIN SEVEN · TU CINE, TU NOCHE</span><h1>La función<br/><em>comienza aquí.</em></h1><p>Elige película, horario y asiento. Tus boletos digitales se guardan en este dispositivo.</p><div className="office-tabs"><button className={!showMyTickets && !showConcessions && !showClub ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowConcessions(false); setShowClub(false); }}>Cartelera y preventa</button><button className={showConcessions ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowClub(false); setShowConcessions(true); }}>Dulcería <ShoppingBag size={14}/>{concessionCount ? ` · ${concessionCount}` : ''}</button><button className={showClub ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowConcessions(false); setShowClub(true); }}>Club CIN SEVEN</button><button className={showMyTickets ? 'active' : ''} onClick={() => { if (!user) { onRequireLogin(); return; } setShowConcessions(false); setShowClub(false); setShowMyTickets(true); }}>Mis boletos{userTickets.length ? ` · ${userTickets.length}` : ''}</button></div></div>
    {showClub ? <section className="club-section"><div className="club-hero"><span className="section-kicker">CIN SEVEN · CLUB</span><h2>Tu cine viene<br/><em>con beneficios.</em></h2><p>Únete al club de quienes siempre tienen un buen plan para la función.</p><div className="club-member-card"><span>MEMBRESÍA CIN SEVEN</span><strong>{user?.profile?.displayName || user?.email || 'Invitado'}</strong><small>{user ? 'MIEMBRO · NIVEL ESTRELLA' : 'INICIA SESIÓN PARA ACTIVAR TUS BENEFICIOS'}</small><b>C7</b></div></div><div className="club-perks"><article><span>01</span><strong>Combos exclusivos</strong><p>Precios especiales en combos seleccionados para miembros.</p></article><article><span>02</span><strong>Promociones antes que nadie</strong><p>Entérate primero de preventas, funciones y promociones.</p></article><article><span>03</span><strong>Beneficios de cumpleaños</strong><p>Una sorpresa especial para celebrar tu mes de cine.</p></article></div><div className="club-exclusive"><div className="office-section-heading"><span className="section-kicker">SOLO PARA MIEMBROS</span><h2>Combos Club</h2><p>Promociones de demostración que puedes agregar al pedido de dulcería.</p></div><div className="club-combos">{[{id:'club-duo',name:'Dúo Club',description:'Palomitas grandes y dos refrescos',price:169,old:199,emoji:'🍿'},{id:'club-maraton',name:'Maratón Club',description:'Dos palomitas, nachos y cuatro bebidas',price:319,old:359,emoji:'🎬'}].map(combo => <article key={combo.id}><span>{combo.emoji}</span><small>PRECIO CLUB</small><h3>{combo.name}</h3><p>{combo.description}</p><strong>${combo.price} <del>${combo.old}</del> MXN</strong><button className="button button-primary" onClick={() => { setShowClub(false); setShowMyTickets(false); setShowConcessions(true); setActiveConcessionCategory('Todo'); setFeaturedConcessionId(combo.id); }}>Ver dulcería</button></article>)}</div></div>{!user && <button className="button button-primary club-join" onClick={onRequireLogin}>Inicia sesión para unirte al club</button>}</section> : showConcessions ? <section className="concessions-section">
      <div className="office-section-heading"><span className="section-kicker">CIN SEVEN · DULCERÍA</span><h2>Elige tu antojo</h2><p>Arma tu combo para la función. Selecciona un producto y descubre cómo cambia la experiencia.</p></div>
      <div className="concessions-layout">
        <section className="concession-store" style={{ '--product-color': featuredConcession.accent }}>
          <div className="concession-categories" role="group" aria-label="Filtrar productos de dulcería">{concessionCategories.map(category => <button key={category} className={activeConcessionCategory === category ? 'active' : ''} aria-pressed={activeConcessionCategory === category} onClick={() => selectConcessionCategory(category)}>{category}<span>{category === 'Todo' ? concessionProducts.length : concessionProducts.filter(product => product.category === category).length}</span></button>)}</div>
          <div className="concession-stage">
            <div className="concession-stage-copy" key={`copy-${featuredConcession.id}`}>
              <span className="concession-stage-index">CIN SEVEN · {String(concessionProducts.findIndex(product => product.id === featuredConcession.id) + 1).padStart(2, '0')} / {String(concessionProducts.length).padStart(2, '0')}</span>
              <span className="concession-stage-tag">{featuredConcession.tag}</span>
              <h3>{featuredConcession.name}</h3><p>{featuredConcession.description}</p>
              <strong className="concession-feature-price">${featuredConcession.price}<small> MXN</small></strong>
              <div className="concession-feature-actions">{concessionCart[featuredConcession.id] ? <div className="concession-quantity"><button aria-label={`Quitar ${featuredConcession.name}`} onClick={() => changeConcessionQuantity(featuredConcession.id, -1)}><Minus size={15}/></button><span>{concessionCart[featuredConcession.id]}</span><button aria-label={`Agregar ${featuredConcession.name}`} onClick={() => changeConcessionQuantity(featuredConcession.id, 1)}><Plus size={15}/></button></div> : <button className="concession-add" onClick={() => changeConcessionQuantity(featuredConcession.id, 1)}><Plus size={16}/> Agregar al pedido</button>}<span>Preparado para tu función</span></div>
            </div>
            <div className="concession-stage-visual" key={`visual-${featuredConcession.id}`} aria-hidden="true">
              <div className="concession-stage-orbit"/>
              {featuredConcession.images ? <div className="concession-combo-stack">{featuredConcession.images.map((src, index) => <img key={`${src}-${index}`} src={src} alt="" style={{ '--stack-index': index }}/>)}</div> : featuredConcession.image ? <><img className="concession-feature-image" src={featuredConcession.image} alt=""/>{featuredConcession.id !== 'collectible-bucket' && <span className="concession-feature-brand">CIN SEVEN</span>}</> : <span className="concession-feature-emoji">{featuredConcession.emoji}</span>}
              <div className="concession-stage-controls"><button onClick={() => stepFeaturedConcession(-1)} aria-label="Producto anterior"><ArrowLeft size={17}/></button><button onClick={() => stepFeaturedConcession(1)} aria-label="Siguiente producto"><ArrowRight size={17}/></button></div>
            </div>
          </div>
          <div className="concession-product-rail" aria-label="Productos disponibles">{visibleConcessions.map(product => <button key={product.id} className={featuredConcession.id === product.id ? 'active' : ''} aria-pressed={featuredConcession.id === product.id} onClick={() => setFeaturedConcessionId(product.id)}><span className="concession-rail-image">{product.images ? <img src={product.images[0]} alt=""/> : product.image ? <img src={product.image} alt=""/> : <span>{product.emoji}</span>}</span><span className="concession-rail-copy"><strong>{product.name}</strong><small>${product.price} MXN</small></span></button>)}</div>
        </section>
        <aside className="concession-checkout"><span className="section-kicker">TU PEDIDO</span><h3><ShoppingBag size={17}/> Dulcería <small>{concessionCount} {concessionCount === 1 ? 'artículo' : 'artículos'}</small></h3>{concessionCount ? <div className="concession-order-lines">{concessionProducts.filter(product => concessionCart[product.id]).map(product => <div key={product.id}><span>{concessionCart[product.id]} × {product.name}</span><strong>${product.price * concessionCart[product.id]}</strong></div>)}</div> : <p className="concession-empty">Agrega tus favoritos y aparecerán aquí.</p>}<div className="concession-total"><span>Total</span><strong>${concessionTotal} MXN</strong></div><button className="button button-primary concession-pay" disabled={!concessionCount} onClick={buyConcessions}>Continuar con el pedido <ArrowRight size={15}/></button><small className="concession-checkout-note">Pedido de demostración · pago simulado</small></aside>
      </div>
    </section> : showMyTickets ? <section className="my-tickets-section"><div className="office-section-heading"><span className="section-kicker">TU COLECCIÓN</span><h2>Mis boletos</h2></div><TicketCarousel tickets={userTickets}/></section> : loading ? <p className="office-state">Cargando cartelera desde TMDB…</p> : error ? <p className="inline-error office-state">{error}</p> : <>
      <section className="office-movie-section"><div className="office-section-heading"><span className="section-kicker">HOY EN CIN SEVEN</span><h2>En cartelera</h2><p>Películas disponibles en nuestras salas y funciones.</p></div>{nowPlaying.length ? <div className="office-movie-grid">{nowPlaying.slice(0, 8).map(movie => renderMovie(movie, false))}</div> : <p className="office-state">No hay películas disponibles en cartelera en este momento.</p>}</section>
      <section className="office-movie-section presale-section"><div className="office-section-heading"><span className="section-kicker">SÉ DE LOS PRIMEROS</span><h2>Preventa</h2><p>Aparta tus asientos para próximos estrenos.</p></div>{presaleMovies.length ? <div className="office-movie-grid">{presaleMovies.slice(0, 8).map(movie => renderMovie(movie, true))}</div> : <p className="office-state">No hay estrenos próximos disponibles para preventa.</p>}</section>
    </>}
    {concessionOrder && <div className="concession-success-backdrop" onClick={() => setConcessionOrder(null)}><section className="concession-success" onClick={event => event.stopPropagation()}><span className="concession-success-icon"><Check size={25}/></span><span className="section-kicker">PEDIDO CONFIRMADO</span><h2>¡Que disfrutes la función!</h2><p>Tu pedido <strong>{concessionOrder.number}</strong> quedó registrado para recoger en dulcería.</p><div>{concessionOrder.items.map(item => <span key={item.id}>{item.quantity} × {item.name}</span>)}</div><strong className="concession-success-total">Total · ${concessionOrder.total} MXN</strong><button className="button button-primary" onClick={() => setConcessionOrder(null)}>Listo</button></section></div>}
    {selectedMovie && <TicketBookingDialog movie={selectedMovie.movie} presale={selectedMovie.presale} existingTickets={userTickets} customerEmail={user.email} customerName={user.profile?.displayName || ''} onClose={() => setSelectedMovie(null)} onPurchased={saveTicket}/>}
  </main>;
}

function Home() {
  const [theme, setTheme] = useState(() => window.localStorage.getItem('cin-seven-theme') === 'light' ? 'light' : 'dark');
  const [hero, setHero] = useState(null);
  const [seriesHero, setSeriesHero] = useState(null);
  const [catalogMode, setCatalogMode] = useState('movie');
  const [selected, setSelected] = useState(null);
  const [selectedMediaType, setSelectedMediaType] = useState('movie');
  const [showTicketOffice, setShowTicketOffice] = useState(false);
  const [introVisible, setIntroVisible] = useState(() => !sessionStorage.getItem('cin-seven-intro-seen'));
  const [query, setQuery] = useState('');
  const [results, setResults] = useState([]);
  const [searchError, setSearchError] = useState('');
  const [authOpen, setAuthOpen] = useState(false);
  const [authUser, setAuthUser] = useState(null);
  const [favoriteMovies, setFavoriteMovies] = useState([]);
  const [favoriteError, setFavoriteError] = useState('');
  const [showFavorites, setShowFavorites] = useState(false);
  const [movieGenres, setMovieGenres] = useState([]);
  const [selectedGenre, setSelectedGenre] = useState(null);
  const [genreMovies, setGenreMovies] = useState([]);
  const [genreLoading, setGenreLoading] = useState(false);
  const [genreError, setGenreError] = useState('');
  const favoriteIds = new Set(favoriteMovies.map(movie => Number(movie.id)));
  const logoSrc = theme === 'dark' ? '/assets/cin-seven-horizontal.svg' : '/assets/cin-seven-horizontal-light.svg';
  function selectTitle(item, mediaType = 'movie') { setSelected(item); setSelectedMediaType(mediaType); }
  useLayoutEffect(() => { document.documentElement.dataset.theme = theme; document.querySelector('meta[name="theme-color"]')?.setAttribute('content', theme === 'dark' ? '#09090b' : '#f4f3f6'); }, [theme]);
  function toggleTheme(event) {
    const nextTheme = theme === 'dark' ? 'light' : 'dark';
    const rect = event.currentTarget.getBoundingClientRect();
    document.documentElement.style.setProperty('--theme-origin-x', `${rect.left + rect.width / 2}px`);
    document.documentElement.style.setProperty('--theme-origin-y', `${rect.top + rect.height / 2}px`);
    const updateTheme = () => {
      document.documentElement.dataset.theme = nextTheme;
      window.localStorage.setItem('cin-seven-theme', nextTheme);
      setTheme(nextTheme);
    };
    if (document.startViewTransition && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      const transition = document.startViewTransition(() => flushSync(updateTheme));
      const clearOrigin = () => { document.documentElement.style.removeProperty('--theme-origin-x'); document.documentElement.style.removeProperty('--theme-origin-y'); };
      transition.finished.then(clearOrigin, clearOrigin);
    } else updateTheme();
  }
  useEffect(() => { if (!introVisible) return; const timer = window.setTimeout(() => { sessionStorage.setItem('cin-seven-intro-seen', '1'); setIntroVisible(false); }, 2900); return () => window.clearTimeout(timer); }, [introVisible]);
  useEffect(() => { getMovies('/trending/movie/week').then(data => setHero(data.results?.[0] || null)).catch(err => setSearchError(err.message)); getMovies('/trending/tv/week').then(data => setSeriesHero(data.results?.[0] || null)).catch(() => {}); getMovies('/genres/movie').then(data => setMovieGenres(data.genres || [])).catch(() => {}); }, []);
  useEffect(() => { if (!selectedGenre) { setGenreMovies([]); setGenreError(''); return; } let active = true; setGenreLoading(true); setGenreError(''); getMovies('/discover/movie', { with_genres: selectedGenre.id }).then(data => { if (active) setGenreMovies(data.results || []); }).catch(error => { if (active) setGenreError(error.message); }).finally(() => { if (active) setGenreLoading(false); }); return () => { active = false; }; }, [selectedGenre]);
  useEffect(() => { if (getSessionToken()) authRequest('/me').then(data => setAuthUser({ ...data.user, profile: data.user.profiles?.[0] || null })).catch(() => setSessionToken(null)); }, []);
  useEffect(() => { if (!authUser) { setFavoriteMovies([]); return; } authRequest('/favorites').then(data => { setFavoriteMovies(data.results || []); setFavoriteError(''); }).catch(err => setFavoriteError(err.message)); }, [authUser]);
  async function toggleFavorite(movie) {
    if (!authUser) { setAuthOpen(true); return; }
    setFavoriteError('');
    try {
      if (favoriteIds.has(Number(movie.id))) {
        await authRequest(`/favorites/${movie.id}`, { method: 'DELETE' });
        setFavoriteMovies(current => current.filter(item => Number(item.id) !== Number(movie.id)));
      } else {
        await authRequest('/favorites', { method: 'POST', body: { movieId: movie.id, movieTitle: movie.title, posterPath: movie.poster_path || null } });
        setFavoriteMovies(current => [...current, { id: movie.id, title: movie.title, poster_path: movie.poster_path, vote_average: movie.vote_average, release_date: movie.release_date }]);
      }
    } catch (error) {
      setFavoriteError(error.message);
      if (error.message.toLowerCase().includes('sesión')) { setSessionToken(null); setAuthUser(null); setAuthOpen(true); }
    }
  }
  useEffect(() => { if (!query.trim()) { setResults([]); setSearchError(''); return; } const timer = setTimeout(() => getMovies(`/search/${catalogMode === 'tv' ? 'tv' : 'movie'}`, { query }).then(data => { setResults(data.results || []); setSearchError(''); }).catch(err => setSearchError(err.message)), 300); return () => clearTimeout(timer); }, [query, catalogMode]);
  return <>
    <header className="topbar"><Link className="brand" to="/"><img className="brand-logo" src={logoSrc} alt="CIN SEVEN" /></Link><nav><a href="#catalogo" onClick={() => { setShowFavorites(false); setShowTicketOffice(false); setCatalogMode('movie'); }}>Explorar</a><button className="nav-link" onClick={() => { setCatalogMode('movie'); setSelectedGenre(null); setShowFavorites(false); setShowTicketOffice(false); setQuery(''); }}>Películas</button><button className="nav-link" onClick={() => { setCatalogMode('tv'); setSelectedGenre(null); setShowFavorites(false); setShowTicketOffice(false); setQuery(''); }}>Series</button><button className="nav-link" onClick={() => { setShowFavorites(false); setShowTicketOffice(true); }}>Taquilla</button><button className="nav-link" onClick={() => { setShowTicketOffice(false); if (authUser) { setQuery(''); setShowFavorites(true); } else setAuthOpen(true); }}>Mi lista</button><a href="#acerca" onClick={() => { setShowFavorites(false); setShowTicketOffice(false); }}>Acerca de</a></nav><div className="top-actions"><label className="search-box"><Search size={17}/><input value={query} onChange={e => { setShowFavorites(false); setShowTicketOffice(false); setQuery(e.target.value); }} placeholder={`Buscar ${catalogMode === 'tv' ? 'series' : 'películas'}`} aria-label={`Buscar ${catalogMode === 'tv' ? 'series' : 'películas'}`} />{query && <button onClick={() => setQuery('')} aria-label="Limpiar búsqueda"><X size={15}/></button>}</label><button className="theme-toggle" type="button" onClick={toggleTheme} aria-label={`Cambiar a modo ${theme === 'dark' ? 'claro' : 'oscuro'}`} title={`Modo ${theme === 'dark' ? 'claro' : 'oscuro'}`}>{theme === 'dark' ? <Sun size={17}/> : <Moon size={17}/>}</button><button className="ticket-nav-button" title="Abrir taquilla" aria-label="Abrir taquilla" onClick={() => { setShowFavorites(false); setShowTicketOffice(true); }}><Ticket size={17}/></button><button className="avatar" title={authUser ? 'Mi perfil' : 'Iniciar sesión'} onClick={() => setAuthOpen(true)}>{authUser?.profile?.displayName?.[0]?.toUpperCase() || 'C'}</button></div></header>
    {showTicketOffice ? <TicketOffice user={authUser} onRequireLogin={() => setAuthOpen(true)} onBack={() => setShowTicketOffice(false)}/> : showFavorites ? <main className="search-results"><div className="section-kicker">TU CUENTA</div><h1>Mi lista</h1>{favoriteError && <p className="inline-error">{favoriteError}</p>}{favoriteMovies.length ? <div className="poster-grid">{favoriteMovies.map(movie => <MovieCard key={movie.id} movie={movie} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} />)}</div> : !favoriteError && <p className="muted">Todavía no guardaste películas. Usa el corazón en cualquier título para añadirlo aquí.</p>}</main> : query.trim() ? <main className="search-results"><div className="section-kicker">BÚSQUEDA DE {catalogMode === 'tv' ? 'SERIES' : 'PELÍCULAS'}</div><h1>Resultados para “{query}”</h1>{searchError ? <p className="inline-error">{searchError}</p> : results.length ? <div className="poster-grid">{results.map(item => <MovieCard key={item.id} movie={item} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} mediaType={catalogMode}/>)}</div> : <p className="muted">Buscando títulos...</p>}</main> : <>
      <div className="dashboard-layout"><DashboardSidebar onSelect={selectTitle} onShowFavorites={() => { if (authUser) { setQuery(''); setShowFavorites(true); } else setAuthOpen(true); }} onOpenAccount={() => setAuthOpen(true)}/><div className="dashboard-content">
      <div className="genre-toolbar" aria-label="Explora películas y series"><button className={catalogMode === 'movie' ? 'genre-chip active' : 'genre-chip'} onClick={() => { setCatalogMode('movie'); setSelectedGenre(null); }}>Películas</button><button className={catalogMode === 'tv' ? 'genre-chip active' : 'genre-chip'} onClick={() => { setCatalogMode('tv'); setSelectedGenre(null); }}>Series</button>{catalogMode === 'movie' ? <>{!selectedGenre && <button className="genre-chip" onClick={() => setSelectedGenre(null)}>Para ti</button>}{movieGenres.map(genre => <button key={genre.id} className={selectedGenre?.id === genre.id ? 'genre-chip active' : 'genre-chip'} onClick={() => setSelectedGenre(genre)}>{genre.name}</button>)}</> : seriesCategories.map(category => <button key={category.path} className="genre-chip" onClick={() => document.getElementById(`row-${category.path.replaceAll('/', '-')}`)?.scrollIntoView({ behavior: 'smooth', block: 'center' })}>{category.title}</button>)}</div>
      {(() => { const featured = catalogMode === 'tv' ? seriesHero : hero; const title = featured?.title || featured?.name; const date = featured?.release_date || featured?.first_air_date; return <section className="hero" style={featured?.backdrop_path ? { backgroundImage: `linear-gradient(90deg, #09090b 0%, rgba(9,9,11,.88) 28%, rgba(9,9,11,.2) 72%), linear-gradient(0deg, #09090b 0%, transparent 42%), url(${imageUrl(featured.backdrop_path, 'original')})` } : {}}>
        <div className="hero-content"><p className="hero-overline">{catalogMode === 'tv' ? 'SERIE DESTACADA DE LA SEMANA' : 'DESTACADA DE LA SEMANA'}</p><h1>{title || (catalogMode === 'tv' ? 'Historias para seguir.' : 'Historias que te mueven.')}</h1><div className="hero-meta"><span className="match">★ {featured?.vote_average?.toFixed(1) || '—'} puntuación</span><span>{date?.slice(0,4) || 'Novedades semanales'}</span><span className="quality">TMDB</span></div><p className="hero-description">{featured?.overview || (catalogMode === 'tv' ? 'Explora nuevas series, encuentra historias que te atrapen y descubre qué ver episodio tras episodio.' : 'Explora películas populares, descubre nuevos estrenos y encuentra tu próxima historia favorita.')}</p><div className="hero-actions"><button className="button button-primary" onClick={() => featured && selectTitle(featured, catalogMode)}><Info size={17}/> Más información</button><a className="button button-secondary" href="#catalogo"><ArrowDown size={17}/> Explorar {catalogMode === 'tv' ? 'series' : 'catálogo'}</a></div></div>
        <div className="hero-caption"><span className="caption-dot"/> CIN SEVEN · {catalogMode === 'tv' ? 'SERIES' : 'CINE · PELÍCULAS'}</div>
      </section>; })()}
      <main id="catalogo" className="catalog">{catalogMode === 'movie' && selectedGenre ? <section className="genre-results"><div className="catalog-intro"><div><span className="section-kicker">EXPLORAR POR GÉNERO</span><h2>{selectedGenre.name}</h2></div><p>Películas populares de este género.</p></div>{genreError ? <p className="inline-error">{genreError}</p> : genreLoading ? <p className="muted">Buscando películas…</p> : genreMovies.length ? <div className="poster-grid">{genreMovies.map(movie => <MovieCard key={movie.id} movie={movie} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite}/>)}</div> : <p className="muted">No encontramos títulos para este género.</p>}</section> : <><div className="catalog-intro"><div><span className="section-kicker">{catalogMode === 'tv' ? 'UNIVERSO DE SERIES' : 'SELECCIÓN EDITORIAL'}</span><h2>{catalogMode === 'tv' ? <>Una historia<br/><em>por episodio.</em></> : <>Tu próxima película<br/><em>está aquí.</em></>}</h2></div><p>{catalogMode === 'tv' ? 'Series para descubrir, temporadas para maratonear y episodios que querrás ver uno tras otro.' : 'Una selección que se renueva. Explora los títulos que están dando de qué hablar, clásicos imprescindibles y lo que viene en camino.'}</p></div><div className="rows">{(catalogMode === 'tv' ? seriesCategories : categories).map(category => <MovieRow key={category.path} category={category} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} mediaType={catalogMode}/>)}</div></>}</main></div></div>
      <section id="acerca" className="about-section"><div className="about-brand-panel"><img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN"/><span className="section-kicker">MÁS QUE UNA PELÍCULA</span><h2>Un lugar para<br/><em>vivir historias.</em></h2><p>CIN SEVEN reúne películas, series y la emoción de una noche de cine en una sola experiencia. Descubre algo nuevo, prepara tus boletos y disfruta cada función a tu manera.</p><button className="button button-primary" onClick={() => { setCatalogMode('movie'); setShowFavorites(false); setShowTicketOffice(false); document.getElementById('catalogo')?.scrollIntoView({ behavior: 'smooth' }); }}>Explorar catálogo <ArrowRight size={15}/></button></div><div className="about-values"><article><span>01 / DESCUBRE</span><h3>Historias para cada momento</h3><p>Explora una selección de películas y series con información, géneros y avances.</p></article><article><span>02 / DISFRUTA</span><h3>La experiencia del cine</h3><p>Elige funciones, selecciona butacas y arma tu combo para la próxima salida.</p></article><article><span>03 / A TU MANERA</span><h3>Tu espacio personal</h3><p>Guarda tus favoritos y encuentra rápido lo que quieres ver.</p></article><small>Los metadatos e imágenes del catálogo son de TMDB. CIN SEVEN no está respaldado ni certificado por TMDB.</small></div></section>
      <footer><Link className="brand" to="/"><img className="brand-logo footer-logo" src={logoSrc} alt="CIN SEVEN" /></Link><p>Catálogo de cine para descubrir historias.</p><p className="tmdb-disclaimer">Metadatos e imágenes · © TMDB</p></footer>
    </>}
    {introVisible && <div className="cin-seven-intro" role="dialog" aria-modal="true" aria-label="CIN SEVEN"><img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN" className="intro-logo"/></div>}
    <Details movie={selected} mediaType={selectedMediaType} close={() => setSelected(null)} onRequireLogin={() => setAuthOpen(true)}/>
    {authOpen && <AuthDialog user={authUser} onClose={() => setAuthOpen(false)} onAuthenticated={setAuthUser} onSignOut={() => { setSessionToken(null); setAuthUser(null); setAuthOpen(false); }} />}
  </>;
}

export default function App() { return <Routes><Route path="/" element={<Home/>}/><Route path="*" element={<div className="not-found"><h1>No encontramos esa página</h1><Link to="/">Volver al inicio</Link></div>}/></Routes>; }

