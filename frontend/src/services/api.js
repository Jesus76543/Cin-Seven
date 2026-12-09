const API_URL = import.meta.env.VITE_API_URL || '/api';
const TOKEN_KEY = 'cin-seven-session';

export async function getMovies(path, params = {}) {
  const base = API_URL.startsWith('http') ? API_URL : `${window.location.origin}${API_URL}`;
  const url = new URL(`${base}${path}`);
  for (const [key, value] of Object.entries(params)) if (value) url.searchParams.set(key, value);
  const response = await fetch(url);
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    throw new Error(error.message || 'No se pudieron cargar las películas.');
  }
  return response.json();
}

export function imageUrl(path, size = 'w500') {
  return path ? `https://image.tmdb.org/t/p/${size}${path}` : '';
}

export function getSessionToken() {
  return sessionStorage.getItem(TOKEN_KEY);
}

export function setSessionToken(token) {
  if (token) sessionStorage.setItem(TOKEN_KEY, token);
  else sessionStorage.removeItem(TOKEN_KEY);
}

export async function authRequest(path, { method = 'GET', body } = {}) {
  const token = getSessionToken();
  const response = await fetch(`${API_URL}/auth${path}`, {
    method,
    headers: {
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    throw new Error(error.message || 'No se pudo completar la solicitud.');
  }
  return response.status === 204 ? null : response.json();
}

export async function playbackRequest(path, { method = 'GET', body } = {}) {
  const token = getSessionToken();
  const response = await fetch(`${API_URL}${path}`, {
    method,
    headers: {
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    throw new Error(error.message || 'No se pudo completar la reproducción.');
  }
  return response.status === 204 ? null : response.json();
}

export async function getMyTickets() {
  const token = getSessionToken();
  const response = await fetch(`${API_URL}/tickets/mine`, {
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.message || 'No se pudieron cargar tus boletos.');
  return result.tickets || [];
}

export async function getOccupiedSeats(eventKey) {
  const url = `${API_URL}/tickets/occupied?eventKey=${encodeURIComponent(eventKey)}`;
  const response = await fetch(url);
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.message || 'No se pudieron consultar los asientos.');
  return result.occupiedSeats || [];
}

export async function createTicket(ticket) {
  const token = getSessionToken();
  const response = await fetch(`${API_URL}/tickets`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify(ticket),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) {
    const err = new Error(result.message || 'No se pudo registrar el boleto.');
    err.status = response.status;
    err.occupiedSeats = result.occupiedSeats;
    throw err;
  }
  return result.ticket;
}

export async function emailTicket(ticket) {
  const token = getSessionToken();
  const response = await fetch(`${API_URL}/tickets/email`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify(ticket),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.message || 'No se pudo enviar el boleto por correo.');
  return result;
}
