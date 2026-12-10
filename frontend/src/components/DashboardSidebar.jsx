import { useEffect, useState } from 'react';
import { ArrowRight, Heart, Play } from 'lucide-react';
import { getMovies, imageUrl } from '../services/api.js';

export default function DashboardSidebar({ onSelect, onShowFavorites, onOpenAccount }) {
  const [movies, setMovies] = useState([]);

  useEffect(() => {
    getMovies('/trending/movie/week')
      .then(data => setMovies((data.results || []).slice(1, 5)))
      .catch(() => {});
  }, []);

  return (
    <aside className="dashboard-sidebar">
      <div className="sidebar-label">NUEVO EN CIN SEVEN</div>
      <div className="sidebar-films">
        {movies.map(movie => (
          <button className="sidebar-film" key={movie.id} onClick={() => onSelect(movie)}>
            <img src={imageUrl(movie.backdrop_path || movie.poster_path, 'w300')} alt="" />
            <span>
              <strong>{movie.title}</strong>
              <small>★ {movie.vote_average?.toFixed(1) || '—'} · {movie.release_date?.slice(0, 4) || 'Estreno'}</small>
            </span>
            <Play size={13} />
          </button>
        ))}
      </div>
      <div className="sidebar-divider" />
      <div className="sidebar-label">TU ESPACIO</div>
      <button className="sidebar-action" onClick={onShowFavorites}>
        <Heart size={16} /> Mi lista <ArrowRight size={14} />
      </button>
      <button className="sidebar-action" onClick={onOpenAccount}>
        <span className="sidebar-account-mark">C</span> Mi cuenta <ArrowRight size={14} />
      </button>
      <div className="sidebar-note">
        <span className="sidebar-live-dot" />CATÁLOGO ACTUALIZADO<br /><small>Descubre qué ver hoy</small>
      </div>
    </aside>
  );
}
