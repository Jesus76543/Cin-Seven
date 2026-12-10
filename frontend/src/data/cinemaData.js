export const categories = [
  { title: 'En tendencia', path: '/trending/movie/week' },
  { title: 'Populares', path: '/movie/popular' },
  { title: 'Mejor calificadas', path: '/movie/top_rated' },
  { title: 'Próximamente', path: '/movie/upcoming' },
];

export const seriesCategories = [
  { title: 'En tendencia', path: '/trending/tv/week' },
  { title: 'Populares', path: '/tv/popular' },
  { title: 'Mejor calificadas', path: '/tv/top_rated' },
  { title: 'En emisión', path: '/tv/on_the_air' },
];

export const genreAccents = {
  28: '#f04b62', 12: '#f0a44b', 16: '#ae74ff', 35: '#f5c451', 80: '#d45d55',
  99: '#58c9bb', 18: '#57a9e8', 10751: '#56d5c4', 14: '#a67bff', 36: '#c8a36e',
  27: '#e34e68', 10402: '#ee71bb', 9648: '#8b83ff', 10749: '#ee799e',
  878: '#54c8ef', 10770: '#87ba75', 53: '#b4d45a', 10752: '#9aaec3', 37: '#dc9b58',
};

export function getFilmAccent(film) {
  const genreAccent = film.genres?.map(genre => genreAccents[genre.id]).find(Boolean);
  if (genreAccent) return genreAccent;
  const hash = [...(film.title || 'cin-seven')].reduce((value, char) => value + char.charCodeAt(0), 0);
  return 'hsl(' + (hash % 360) + ' 76% 64%)';
}

export const TICKET_STORAGE_KEY = 'cin-seven-demo-tickets';

export const cinemaVenues = [
  {
    id: 'centro',
    name: 'CIN SEVEN · CENTRO',
    address: 'Av. Independencia 120 · Centro',
    rooms: [
      { id: 'prime', name: 'CIN 7 PRIME', format: '4K LASER · DOLBY ATMOS', price: 125, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 10, premiumRows: ['F', 'G'], times: ['12:30', '15:20', '18:10', '21:00'], theme: 'prime' },
      { id: 'imax', name: 'CIN 7 IMAX', format: 'IMAX LASER · PANTALLA GIGANTE', price: 155, premiumSurcharge: 30, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'], seatsPerRow: 12, premiumRows: ['G', 'H'], times: ['11:50', '14:50', '17:50', '20:50'], theme: 'imax' },
      { id: 'luxe', name: 'CIN 7 LUXE', format: 'BUTACA RECLINABLE · ATMOS', price: 185, premiumSurcharge: 0, rows: ['A', 'B', 'C', 'D', 'E'], seatsPerRow: 8, premiumRows: [], times: ['13:10', '16:10', '19:10', '22:10'], theme: 'luxe' },
    ],
  },
  {
    id: 'norte',
    name: 'CIN SEVEN · NORTE',
    address: 'Paseo del Norte 880 · Zona Norte',
    rooms: [
      { id: 'premiere', name: 'CIN 7 PREMIÈRE', format: '4K · SONIDO ENVOLVENTE', price: 115, premiumSurcharge: 20, rows: ['A', 'B', 'C', 'D', 'E', 'F'], seatsPerRow: 10, premiumRows: ['E', 'F'], times: ['12:15', '15:15', '18:15', '21:15'], theme: 'prime' },
      { id: 'ultra', name: 'CIN 7 ULTRA', format: 'PANTALLA XL · 4K LASER', price: 145, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 12, premiumRows: ['F', 'G'], times: ['12:45', '15:45', '18:45', '21:45'], theme: 'imax' },
    ],
  },
  {
    id: 'sur',
    name: 'CIN SEVEN · SUR',
    address: 'Boulevard del Sur 540 · Distrito Sur',
    rooms: [
      { id: 'studio', name: 'CIN 7 STUDIO', format: '4K · SONIDO CIN SEVEN', price: 99, premiumSurcharge: 15, rows: ['A', 'B', 'C', 'D', 'E', 'F'], seatsPerRow: 8, premiumRows: ['E', 'F'], times: ['13:00', '16:00', '19:00', '22:00'], theme: 'prime' },
      { id: 'black', name: 'CIN 7 BLACK', format: 'PANTALLA PANORÁMICA · ATMOS', price: 135, premiumSurcharge: 25, rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'], seatsPerRow: 10, premiumRows: ['F', 'G'], times: ['12:00', '15:00', '18:00', '21:00'], theme: 'luxe' },
    ],
  },
];

export function loadDemoTickets() {
  try {
    const value = JSON.parse(localStorage.getItem(TICKET_STORAGE_KEY) || '[]');
    return Array.isArray(value) ? value : [];
  } catch {
    return [];
  }
}

export function dateKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

export function addCalendarDays(dateString, days) {
  const date = dateString ? new Date(`${dateString}T12:00:00`) : new Date();
  date.setDate(date.getDate() + days);
  return dateKey(date);
}

export function formatScreeningDate(dateString) {
  return new Intl.DateTimeFormat('es-MX', { weekday: 'short', day: 'numeric', month: 'short' }).format(new Date(`${dateString}T12:00:00`));
}

export const concessionProducts = [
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

export const concessionCategories = ['Todo', 'Combos', 'Palomitas', 'Bebidas', 'Snacks', 'Coleccionables'];
