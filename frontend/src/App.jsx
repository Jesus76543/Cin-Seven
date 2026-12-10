import { useEffect, useLayoutEffect, useState } from 'react';
import { flushSync } from 'react-dom';
import { Link, Route, Routes } from 'react-router-dom';
import { ArrowDown, ArrowRight, Info, Moon, Search, Sun, Ticket, X } from 'lucide-react';
import { authRequest, getMovies, getSessionToken, imageUrl, setSessionToken } from './services/api.js';
import { categories, seriesCategories } from './data/cinemaData.js';
import AuthModal from './components/AuthModal.jsx';
import { Details, MovieCard, MovieRow } from './components/CatalogWidgets.jsx';
import DashboardSidebar from './components/DashboardSidebar.jsx';
import TicketOffice from './components/TicketOffice.jsx';

function Home() {
  const [theme, setTheme] = useState(() => (window.localStorage.getItem('cin-seven-theme') === 'light' ? 'light' : 'dark'));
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

  function selectTitle(item, mediaType = 'movie') {
    setSelected(item);
    setSelectedMediaType(mediaType);
  }

  useLayoutEffect(() => {
    document.documentElement.dataset.theme = theme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', theme === 'dark' ? '#09090b' : '#f4f3f6');
  }, [theme]);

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
      const clearOrigin = () => {
        document.documentElement.style.removeProperty('--theme-origin-x');
        document.documentElement.style.removeProperty('--theme-origin-y');
      };
      transition.finished.then(clearOrigin, clearOrigin);
    } else updateTheme();
  }

  useEffect(() => {
    if (!introVisible) return;
    const timer = window.setTimeout(() => {
      sessionStorage.setItem('cin-seven-intro-seen', '1');
      setIntroVisible(false);
    }, 2900);
    return () => window.clearTimeout(timer);
  }, [introVisible]);

  useEffect(() => {
    getMovies('/trending/movie/week').then(data => setHero(data.results?.[0] || null)).catch(err => setSearchError(err.message));
    getMovies('/trending/tv/week').then(data => setSeriesHero(data.results?.[0] || null)).catch(() => {});
    getMovies('/genres/movie').then(data => setMovieGenres(data.genres || [])).catch(() => {});
  }, []);

  useEffect(() => {
    if (!selectedGenre) {
      setGenreMovies([]);
      setGenreError('');
      return;
    }
    let active = true;
    setGenreLoading(true);
    setGenreError('');
    getMovies('/discover/movie', { with_genres: selectedGenre.id })
      .then(data => { if (active) setGenreMovies(data.results || []); })
      .catch(error => { if (active) setGenreError(error.message); })
      .finally(() => { if (active) setGenreLoading(false); });
    return () => { active = false; };
  }, [selectedGenre]);

  useEffect(() => {
    if (getSessionToken()) {
      authRequest('/me')
        .then(data => setAuthUser({ ...data.user, profile: data.user.profiles?.[0] || null }))
        .catch(() => setSessionToken(null));
    }
  }, []);

  useEffect(() => {
    if (!authUser) { setFavoriteMovies([]); return; }
    authRequest('/favorites')
      .then(data => { setFavoriteMovies(data.results || []); setFavoriteError(''); })
      .catch(err => setFavoriteError(err.message));
  }, [authUser]);

  async function toggleFavorite(movie) {
    if (!authUser) { setAuthOpen(true); return; }
    setFavoriteError('');
    try {
      if (favoriteIds.has(Number(movie.id))) {
        await authRequest(`/favorites/${movie.id}`, { method: 'DELETE' });
        setFavoriteMovies(current => current.filter(item => Number(item.id) !== Number(movie.id)));
      } else {
        await authRequest('/favorites', {
          method: 'POST',
          body: { movieId: movie.id, movieTitle: movie.title, posterPath: movie.poster_path || null },
        });
        setFavoriteMovies(current => [...current, {
          id: movie.id,
          title: movie.title,
          poster_path: movie.poster_path,
          vote_average: movie.vote_average,
          release_date: movie.release_date,
        }]);
      }
    } catch (error) {
      setFavoriteError(error.message);
      if (error.message.toLowerCase().includes('sesión')) {
        setSessionToken(null);
        setAuthUser(null);
        setAuthOpen(true);
      }
    }
  }

  useEffect(() => {
    if (!query.trim()) { setResults([]); setSearchError(''); return; }
    const timer = setTimeout(() => {
      getMovies(`/search/${catalogMode === 'tv' ? 'tv' : 'movie'}`, { query })
        .then(data => { setResults(data.results || []); setSearchError(''); })
        .catch(err => setSearchError(err.message));
    }, 300);
    return () => clearTimeout(timer);
  }, [query, catalogMode]);

  const featured = catalogMode === 'tv' ? seriesHero : hero;
  const featuredTitle = featured?.title || featured?.name;
  const featuredDate = featured?.release_date || featured?.first_air_date;

  return (
    <>
      <header className="topbar">
        <Link className="brand" to="/"><img className="brand-logo" src={logoSrc} alt="CIN SEVEN" /></Link>
        <nav>
          <a href="#catalogo" onClick={() => { setShowFavorites(false); setShowTicketOffice(false); setCatalogMode('movie'); }}>Explorar</a>
          <button className="nav-link" onClick={() => { setCatalogMode('movie'); setSelectedGenre(null); setShowFavorites(false); setShowTicketOffice(false); setQuery(''); }}>Películas</button>
          <button className="nav-link" onClick={() => { setCatalogMode('tv'); setSelectedGenre(null); setShowFavorites(false); setShowTicketOffice(false); setQuery(''); }}>Series</button>
          <button className="nav-link" onClick={() => { setShowFavorites(false); setShowTicketOffice(true); }}>Taquilla</button>
          <button className="nav-link" onClick={() => { setShowTicketOffice(false); if (authUser) { setQuery(''); setShowFavorites(true); } else setAuthOpen(true); }}>Mi lista</button>
          <a href="#acerca" onClick={() => { setShowFavorites(false); setShowTicketOffice(false); }}>Acerca de</a>
        </nav>
        <div className="top-actions">
          <label className="search-box">
            <Search size={17} />
            <input
              value={query}
              onChange={e => { setShowFavorites(false); setShowTicketOffice(false); setQuery(e.target.value); }}
              placeholder={`Buscar ${catalogMode === 'tv' ? 'series' : 'películas'}`}
              aria-label={`Buscar ${catalogMode === 'tv' ? 'series' : 'películas'}`}
            />
            {query && <button onClick={() => setQuery('')} aria-label="Limpiar búsqueda"><X size={15} /></button>}
          </label>
          <button
            className="theme-toggle"
            type="button"
            onClick={toggleTheme}
            aria-label={`Cambiar a modo ${theme === 'dark' ? 'claro' : 'oscuro'}`}
            title={`Modo ${theme === 'dark' ? 'claro' : 'oscuro'}`}
          >
            {theme === 'dark' ? <Sun size={17} /> : <Moon size={17} />}
          </button>
          <button className="ticket-nav-button" title="Abrir taquilla" aria-label="Abrir taquilla" onClick={() => { setShowFavorites(false); setShowTicketOffice(true); }}>
            <Ticket size={17} />
          </button>
          <button className="avatar" title={authUser ? 'Mi perfil' : 'Iniciar sesión'} onClick={() => setAuthOpen(true)}>
            {authUser?.profile?.displayName?.[0]?.toUpperCase() || 'C'}
          </button>
        </div>
      </header>

      {showTicketOffice ? (
        <TicketOffice user={authUser} onRequireLogin={() => setAuthOpen(true)} onBack={() => setShowTicketOffice(false)} />
      ) : showFavorites ? (
        <main className="search-results">
          <div className="section-kicker">TU CUENTA</div>
          <h1>Mi lista</h1>
          {favoriteError && <p className="inline-error">{favoriteError}</p>}
          {favoriteMovies.length ? (
            <div className="poster-grid">
              {favoriteMovies.map(movie => <MovieCard key={movie.id} movie={movie} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} />)}
            </div>
          ) : !favoriteError && (
            <p className="muted">Todavía no guardaste películas. Usa el corazón en cualquier título para añadirlo aquí.</p>
          )}
        </main>
      ) : query.trim() ? (
        <main className="search-results">
          <div className="section-kicker">BÚSQUEDA DE {catalogMode === 'tv' ? 'SERIES' : 'PELÍCULAS'}</div>
          <h1>Resultados para “{query}”</h1>
          {searchError ? (
            <p className="inline-error">{searchError}</p>
          ) : results.length ? (
            <div className="poster-grid">
              {results.map(item => <MovieCard key={item.id} movie={item} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} mediaType={catalogMode} />)}
            </div>
          ) : (
            <p className="muted">Buscando títulos...</p>
          )}
        </main>
      ) : (
        <>
          <div className="dashboard-layout">
            <DashboardSidebar
              onSelect={selectTitle}
              onShowFavorites={() => { if (authUser) { setQuery(''); setShowFavorites(true); } else setAuthOpen(true); }}
              onOpenAccount={() => setAuthOpen(true)}
            />
            <div className="dashboard-content">
              <div className="genre-toolbar" aria-label="Explora películas y series">
                <button className={catalogMode === 'movie' ? 'genre-chip active' : 'genre-chip'} onClick={() => { setCatalogMode('movie'); setSelectedGenre(null); }}>Películas</button>
                <button className={catalogMode === 'tv' ? 'genre-chip active' : 'genre-chip'} onClick={() => { setCatalogMode('tv'); setSelectedGenre(null); }}>Series</button>
                {catalogMode === 'movie' ? (
                  <>
                    {!selectedGenre && <button className="genre-chip" onClick={() => setSelectedGenre(null)}>Para ti</button>}
                    {movieGenres.map(genre => (
                      <button key={genre.id} className={selectedGenre?.id === genre.id ? 'genre-chip active' : 'genre-chip'} onClick={() => setSelectedGenre(genre)}>{genre.name}</button>
                    ))}
                  </>
                ) : (
                  seriesCategories.map(category => (
                    <button key={category.path} className="genre-chip" onClick={() => document.getElementById(`row-${category.path.replaceAll('/', '-')}`)?.scrollIntoView({ behavior: 'smooth', block: 'center' })}>{category.title}</button>
                  ))
                )}
              </div>

              <section
                className="hero"
                style={featured?.backdrop_path ? {
                  backgroundImage: `linear-gradient(90deg, #09090b 0%, rgba(9,9,11,.88) 28%, rgba(9,9,11,.2) 72%), linear-gradient(0deg, #09090b 0%, transparent 42%), url(${imageUrl(featured.backdrop_path, 'original')})`,
                } : {}}
              >
                <div className="hero-content">
                  <p className="hero-overline">{catalogMode === 'tv' ? 'SERIE DESTACADA DE LA SEMANA' : 'DESTACADA DE LA SEMANA'}</p>
                  <h1>{featuredTitle || (catalogMode === 'tv' ? 'Historias para seguir.' : 'Historias que te mueven.')}</h1>
                  <div className="hero-meta">
                    <span className="match">★ {featured?.vote_average?.toFixed(1) || '—'} puntuación</span>
                    <span>{featuredDate?.slice(0, 4) || 'Novedades semanales'}</span>
                    <span className="quality">TMDB</span>
                  </div>
                  <p className="hero-description">
                    {featured?.overview || (catalogMode === 'tv'
                      ? 'Explora nuevas series, encuentra historias que te atrapen y descubre qué ver episodio tras episodio.'
                      : 'Explora películas populares, descubre nuevos estrenos y encuentra tu próxima historia favorita.')}
                  </p>
                  <div className="hero-actions">
                    <button className="button button-primary" onClick={() => featured && selectTitle(featured, catalogMode)}><Info size={17} /> Más información</button>
                    <a className="button button-secondary" href="#catalogo"><ArrowDown size={17} /> Explorar {catalogMode === 'tv' ? 'series' : 'catálogo'}</a>
                  </div>
                </div>
                <div className="hero-caption"><span className="caption-dot" /> CIN SEVEN · {catalogMode === 'tv' ? 'SERIES' : 'CINE · PELÍCULAS'}</div>
              </section>

              <main id="catalogo" className="catalog">
                {catalogMode === 'movie' && selectedGenre ? (
                  <section className="genre-results">
                    <div className="catalog-intro">
                      <div><span className="section-kicker">EXPLORAR POR GÉNERO</span><h2>{selectedGenre.name}</h2></div>
                      <p>Películas populares de este género.</p>
                    </div>
                    {genreError ? (
                      <p className="inline-error">{genreError}</p>
                    ) : genreLoading ? (
                      <p className="muted">Buscando películas…</p>
                    ) : genreMovies.length ? (
                      <div className="poster-grid">{genreMovies.map(movie => <MovieCard key={movie.id} movie={movie} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} />)}</div>
                    ) : (
                      <p className="muted">No encontramos títulos para este género.</p>
                    )}
                  </section>
                ) : (
                  <>
                    <div className="catalog-intro">
                      <div>
                        <span className="section-kicker">{catalogMode === 'tv' ? 'UNIVERSO DE SERIES' : 'SELECCIÓN EDITORIAL'}</span>
                        <h2>{catalogMode === 'tv' ? <>Una historia<br /><em>por episodio.</em></> : <>Tu próxima película<br /><em>está aquí.</em></>}</h2>
                      </div>
                      <p>{catalogMode === 'tv' ? 'Series para descubrir, temporadas para maratonear y episodios que querrás ver uno tras otro.' : 'Una selección que se renueva. Explora los títulos que están dando de qué hablar, clásicos imprescindibles y lo que viene en camino.'}</p>
                    </div>
                    <div className="rows">{(catalogMode === 'tv' ? seriesCategories : categories).map(category => <MovieRow key={category.path} category={category} onSelect={selectTitle} favoriteIds={favoriteIds} onToggleFavorite={toggleFavorite} mediaType={catalogMode} />)}</div>
                  </>
                )}
              </main>
            </div>
          </div>

          <section id="acerca" className="about-section">
            <div className="about-brand-panel">
              <img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN" />
              <span className="section-kicker">MÁS QUE UNA PELÍCULA</span>
              <h2>Un lugar para<br /><em>vivir historias.</em></h2>
              <p>CIN SEVEN reúne películas, series y la emoción de una noche de cine en una sola experiencia. Descubre algo nuevo, prepara tus boletos y disfruta cada función a tu manera.</p>
              <button className="button button-primary" onClick={() => { setCatalogMode('movie'); setShowFavorites(false); setShowTicketOffice(false); document.getElementById('catalogo')?.scrollIntoView({ behavior: 'smooth' }); }}>
                Explorar catálogo <ArrowRight size={15} />
              </button>
            </div>
            <div className="about-values">
              <article><span>01 / DESCUBRE</span><h3>Historias para cada momento</h3><p>Explora una selección de películas y series con información, géneros y avances.</p></article>
              <article><span>02 / DISFRUTA</span><h3>La experiencia del cine</h3><p>Elige funciones, selecciona butacas y arma tu combo para la próxima salida.</p></article>
              <article><span>03 / A TU MANERA</span><h3>Tu espacio personal</h3><p>Guarda tus favoritos y encuentra rápido lo que quieres ver.</p></article>
              <small>Los metadatos e imágenes del catálogo son de TMDB. CIN SEVEN no está respaldado ni certificado por TMDB.</small>
            </div>
          </section>

          <footer>
            <Link className="brand" to="/"><img className="brand-logo footer-logo" src={logoSrc} alt="CIN SEVEN" /></Link>
            <p>Catálogo de cine para descubrir historias.</p>
            <p className="tmdb-disclaimer">Metadatos e imágenes · © TMDB</p>
          </footer>
        </>
      )}

      {introVisible && <div className="cin-seven-intro" role="dialog" aria-modal="true" aria-label="CIN SEVEN"><img src="/assets/cin-seven-mark.svg" alt="CIN SEVEN" className="intro-logo" /></div>}
      <Details movie={selected} mediaType={selectedMediaType} close={() => setSelected(null)} onRequireLogin={() => setAuthOpen(true)} />
      {authOpen && <AuthModal user={authUser} onClose={() => setAuthOpen(false)} onAuthenticated={setAuthUser} onSignOut={() => { setSessionToken(null); setAuthUser(null); setAuthOpen(false); }} />}
    </>
  );
}

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<Home />} />
      <Route path="*" element={<div className="not-found"><h1>No encontramos esa página</h1><Link to="/">Volver al inicio</Link></div>} />
    </Routes>
  );
}
