import { lazy, Suspense, useEffect, useRef, useState } from 'react';
import '../tickets.css';
import {
  Armchair,
  ArrowLeft,
  ArrowRight,
  CalendarDays,
  Check,
  Clock3,
  Eye,
  EyeOff,
  MapPin,
  Minus,
  MonitorPlay,
  Plus,
  ShoppingBag,
  Ticket,
  X,
} from 'lucide-react';
import { createTicket, emailTicket, getMovies, getMyTickets, getOccupiedSeats, imageUrl } from '../services/api.js';
import {
  addCalendarDays,
  cinemaVenues,
  concessionCategories,
  concessionProducts,
  dateKey,
  formatScreeningDate,
  loadDemoTickets,
  TICKET_STORAGE_KEY,
} from '../data/cinemaData.js';
import {
  validateCardCvv,
  validateCardExpiry,
  validateCardNumber,
  validateCardholderName,
} from '../utils/validators.js';

const CinemaRoom3D = lazy(() => import('../CinemaRoom3D.jsx'));

function DemoQr({ value }) {
  const size = 25;
  let seed = Array.from(value || 'CINSEVEN').reduce((sum, char) => ((sum * 31) + char.charCodeAt(0)) >>> 0, 17);
  const matrix = Array.from({ length: size }, () => Array(size).fill(false));
  const reserved = Array.from({ length: size }, () => Array(size).fill(false));
  function finder(top, left) {
    for (let y = -1; y <= 7; y += 1) {
      for (let x = -1; x <= 7; x += 1) {
        const row = top + y;
        const col = left + x;
        if (row < 0 || col < 0 || row >= size || col >= size) continue;
        reserved[row][col] = true;
        matrix[row][col] = y >= 0 && y <= 6 && x >= 0 && x <= 6 && (y === 0 || y === 6 || x === 0 || x === 6 || (x >= 2 && x <= 4 && y >= 2 && y <= 4));
      }
    }
  }
  finder(1, 1);
  finder(1, size - 8);
  finder(size - 8, 1);
  for (let index = 9; index < size - 9; index += 1) {
    reserved[7][index] = true;
    reserved[index][7] = true;
    matrix[7][index] = index % 2 === 0;
    matrix[index][7] = index % 2 === 0;
  }
  for (let col = size - 1; col >= 0; col -= 1) {
    for (let row = size - 1; row >= 0; row -= 1) {
      if (!reserved[row][col]) {
        seed ^= seed << 13;
        seed ^= seed >>> 17;
        seed ^= seed << 5;
        matrix[row][col] = (seed & 1) === 1;
      }
    }
  }
  const modules = [];
  matrix.forEach((row, y) => row.forEach((dark, x) => {
    if (dark) modules.push(<rect key={`${x}-${y}`} x={x + 1} y={y + 1} width="1" height="1" />);
  }));
  return (
    <svg className="ticket-qr" viewBox={`0 0 ${size + 2} ${size + 2}`} role="img" aria-label={`Código QR visual de demostración ${value}`} shapeRendering="crispEdges">
      <rect width="100%" height="100%" fill="#fff" />
      <g fill="#17121d">{modules}</g>
    </svg>
  );
}

function TicketCard({ ticket, active, style, onClick }) {
  return (
    <article className={`digital-ticket${active ? ' is-active' : ''}`} style={style} onClick={onClick}>
      <div
        className="digital-ticket-art"
        style={{
          backgroundImage: ticket.poster
            ? `linear-gradient(0deg,rgba(7,8,12,.78),transparent 60%),url(${imageUrl(ticket.poster, 'w500')})`
            : 'linear-gradient(140deg,#3c103d,#111a53 60%,#e52d4c)',
        }}
      >
        <span className="ticket-brand">CIN <b>SEVEN</b> <small>TAQUILLA</small></span>
        <span className="ticket-film-title">{ticket.title}</span>
      </div>
      <div className="digital-ticket-notch left" />
      <div className="digital-ticket-notch right" />
      <div className="digital-ticket-info">
        <div className="ticket-facts">
          <span><small>FECHA</small><strong>{formatScreeningDate(ticket.date)}</strong></span>
          <span><small>HORA</small><strong>{ticket.time}</strong></span>
        </div>
        <div className="ticket-facts">
          <span><small>COMPLEJO · SALA</small><strong>{ticket.venueShort || 'CENTRO'} · {ticket.hall || 'Sala 1'}</strong></span>
          <span><small>ASIENTOS</small><strong>{ticket.seats.join(', ')}</strong></span>
        </div>
        <div className="ticket-format-line">{ticket.format || 'FUNCIÓN CIN SEVEN'} · ${ticket.total || ticket.price || 0} MXN</div>
        {ticket.venueAddress && <div className="ticket-location-line">{ticket.venueAddress}</div>}
        <div className="ticket-qr-row">
          <DemoQr value={ticket.code} />
          <span><strong>BOLETO DIGITAL</strong><small>Código de referencia · QR en taquilla</small><b>BOLETO {ticket.code}</b></span>
        </div>
      </div>
    </article>
  );
}

function TicketCarousel({ tickets }) {
  const [activeIndex, setActiveIndex] = useState(0);
  useEffect(() => { setActiveIndex(Math.max(0, tickets.length - 1)); }, [tickets.length]);
  if (!tickets.length) {
    return (
      <div className="ticket-empty">
        <Ticket size={27} />
        <strong>Aún no tienes boletos</strong>
        <span>Elige una película de cartelera o preventa para reservar tus asientos.</span>
      </div>
    );
  }
  const shift = delta => setActiveIndex(index => (index + delta + tickets.length) % tickets.length);
  return (
    <div className="ticket-carousel">
      <div className="ticket-carousel-stage">
        {tickets.map((ticket, index) => {
          let offset = index - activeIndex;
          if (offset > tickets.length / 2) offset -= tickets.length;
          if (offset < -tickets.length / 2) offset += tickets.length;
          if (Math.abs(offset) > 2) return null;
          return (
            <TicketCard
              key={ticket.code}
              ticket={ticket}
              active={offset === 0}
              onClick={() => setActiveIndex(index)}
              style={{
                transform: `translateX(${offset * 34}px) rotate(${offset * -4}deg) scale(${offset === 0 ? 1 : 0.93})`,
                zIndex: 10 - Math.abs(offset),
                opacity: Math.abs(offset) > 1 ? 0 : 1,
                pointerEvents: Math.abs(offset) > 1 ? 'none' : 'auto',
              }}
            />
          );
        })}
      </div>
      <div className="ticket-carousel-controls">
        <button onClick={() => shift(-1)} aria-label="Boleto anterior"><ArrowLeft size={17} /></button>
        <span>{activeIndex + 1} / {tickets.length}</span>
        <button onClick={() => shift(1)} aria-label="Boleto siguiente"><ArrowRight size={17} /></button>
      </div>
    </div>
  );
}

function DemoPaymentDialog({ movieTitle, total, customerEmail, customerName, onClose, onPay }) {
  const [name, setName] = useState(customerName || '');
  const [card, setCard] = useState('4242 4242 4242 4242');
  const [expiry, setExpiry] = useState('12/30');
  const [cvv, setCvv] = useState('123');
  const [showCvv, setShowCvv] = useState(false);
  const [fieldErrors, setFieldErrors] = useState({});
  const [error, setError] = useState('');
  const [processing, setProcessing] = useState(false);
  const paymentTimer = useRef(null);
  useEffect(() => () => window.clearTimeout(paymentTimer.current), []);

  function runValidation() {
    return {
      name: validateCardholderName(name),
      card: validateCardNumber(card),
      expiry: validateCardExpiry(expiry),
      cvv: validateCardCvv(cvv),
    };
  }

  function handleBlur(field) {
    const validators = {
      name: () => validateCardholderName(name),
      card: () => validateCardNumber(card),
      expiry: () => validateCardExpiry(expiry),
      cvv: () => validateCardCvv(cvv),
    };
    setFieldErrors(current => ({ ...current, [field]: validators[field]() }));
  }

  function submit(event) {
    event.preventDefault();
    const nextErrors = runValidation();
    setFieldErrors(nextErrors);
    const firstError = Object.values(nextErrors).find(Boolean);
    if (firstError) {
      setError(firstError);
      return;
    }
    setError('');
    setProcessing(true);
    paymentTimer.current = window.setTimeout(() => onPay(), 800);
  }

  return (
    <div className="demo-payment-overlay" onClick={onClose}>
      <section className="demo-payment-dialog" onClick={event => event.stopPropagation()}>
        <button className="close-button" onClick={onClose} aria-label="Cerrar pago"><X /></button>
        <span className="eyebrow"><Ticket size={14} /> CIN SEVEN · PAGO DE PRUEBA</span>
        <h2>Finaliza tu compra</h2>
        <p className="payment-description">{movieTitle} · Cuenta: {customerEmail}</p>
        <div className="payment-order"><span>Boletos seleccionados</span><strong>{'$' + total} MXN</strong></div>
        <form className="demo-payment-form" onSubmit={submit} noValidate>
          <label>
            Titular
            <input
              autoComplete="cc-name"
              className={fieldErrors.name ? 'has-error' : ''}
              value={name}
              onChange={event => {
                const next = event.target.value;
                setName(next);
                if (fieldErrors.name) setFieldErrors(current => ({ ...current, name: validateCardholderName(next) }));
              }}
              onBlur={() => handleBlur('name')}
              placeholder="Nombre del titular"
            />
            {fieldErrors.name && <span className="field-error" role="alert">{fieldErrors.name}</span>}
          </label>
          <label>
            Tarjeta de prueba
            <input
              inputMode="numeric"
              autoComplete="off"
              className={fieldErrors.card ? 'has-error' : ''}
              value={card}
              onChange={event => {
                const next = event.target.value.replace(/[^0-9 ]/g, '').slice(0, 23);
                setCard(next);
                if (fieldErrors.card) setFieldErrors(current => ({ ...current, card: validateCardNumber(next) }));
              }}
              onBlur={() => handleBlur('card')}
            />
            {fieldErrors.card && <span className="field-error" role="alert">{fieldErrors.card}</span>}
          </label>
          <div className="payment-fields">
            <label>
              Vencimiento
              <input
                maxLength={5}
                className={fieldErrors.expiry ? 'has-error' : ''}
                value={expiry}
                onChange={event => {
                  const next = event.target.value.replace(/[^0-9/]/g, '').slice(0, 5);
                  setExpiry(next);
                  if (fieldErrors.expiry) setFieldErrors(current => ({ ...current, expiry: validateCardExpiry(next) }));
                }}
                onBlur={() => handleBlur('expiry')}
                placeholder="MM/AA"
              />
              {fieldErrors.expiry && <span className="field-error" role="alert">{fieldErrors.expiry}</span>}
            </label>
            <label>
              CVV
              <div className="password-input-wrap">
                <input
                  type={showCvv ? 'text' : 'password'}
                  inputMode="numeric"
                  maxLength={4}
                  className={fieldErrors.cvv ? 'has-error' : ''}
                  value={cvv}
                  onChange={event => {
                    const next = event.target.value.replace(/[^0-9]/g, '').slice(0, 4);
                    setCvv(next);
                    if (fieldErrors.cvv) setFieldErrors(current => ({ ...current, cvv: validateCardCvv(next) }));
                  }}
                  onBlur={() => handleBlur('cvv')}
                />
                <button
                  type="button"
                  className="password-toggle-btn"
                  onClick={() => setShowCvv(value => !value)}
                  aria-label={showCvv ? 'Ocultar CVV' : 'Mostrar CVV'}
                  aria-pressed={showCvv}
                >
                  {showCvv ? <EyeOff size={15} /> : <Eye size={15} />}
                </button>
              </div>
              {fieldErrors.cvv && <span className="field-error" role="alert">{fieldErrors.cvv}</span>}
            </label>
          </div>
          {error && <p className="inline-error" role="alert">{error}</p>}
          <div className="demo-card-notice">
            <strong>Pago de prueba · no se procesa ningún cargo</strong>
            <span>Tarjeta de prueba: 4242 4242 4242 4242 · No uses una tarjeta real. Los datos de la tarjeta no se envían ni guardan.</span>
          </div>
          <button className="button button-primary booking-submit" type="submit" disabled={processing}>
            {processing ? 'Procesando…' : 'Pagar ' + '$' + total + ' MXN'}
          </button>
        </form>
      </section>
    </div>
  );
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
  const activeSeatZone = seatZone === 'all'
    ? { id: 'all', label: 'Sala completa', rows: room.rows }
    : seatZones.find(zone => zone.id === seatZone) || { id: 'all', label: 'Sala completa', rows: room.rows };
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
    const newTicket = {
      code,
      eventKey,
      movieId: movie.id,
      title: movie.title,
      poster: movie.poster_path,
      date,
      time,
      venue: venue.name,
      venueShort: venue.name.replace('CIN SEVEN · ', ''),
      venueAddress: venue.address,
      hall: room.name,
      format: room.format,
      seats: selectedSeats,
      price: room.price,
      total: totalPrice,
      demo: true,
      customerEmail,
      payment,
      createdAt: new Date().toISOString(),
    };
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

  return (
    <div className="ticket-booking-overlay" onClick={onClose}>
      <section className="ticket-booking-dialog" onClick={event => event.stopPropagation()}>
        <div className="ticket-booking-mobilebar">
          <span>CIN SEVEN · TAQUILLA</span>
          <button type="button" onClick={onClose} aria-label="Cerrar taquilla"><X size={18} /></button>
        </div>
        <button className="close-button" onClick={onClose} aria-label="Cerrar taquilla"><X /></button>
        {ticket ? (
          <div className="ticket-booked-state">
            <span className="eyebrow"><Ticket size={14} /> BOLETO LISTO</span>
            <h2>¡Tu noche de cine está lista!</h2>
            <p>Pago de prueba aprobado por {'$' + ticket.total} MXN. Referencia {ticket.payment.reference}. No se realizó ningún cargo.</p>
            <p className="ticket-email-status" role="status">
              {ticket.emailStatus === 'sending'
                ? 'Enviando boleto por correo…'
                : ticket.emailStatus === 'sent'
                  ? `Boleto enviado a ${customerEmail}`
                  : `No se pudo enviar el correo: ${ticket.emailError || 'revisa la configuración del servidor'}`}
            </p>
            {ticket.emailStatus === 'failed' && <button className="button button-secondary" onClick={resendTicketEmail}>Reintentar envío</button>}
            <TicketCarousel tickets={[ticket]} />
            <button className="button button-primary" onClick={onClose}>Volver a taquilla</button>
          </div>
        ) : (
          <>
            <div className="ticket-booking-heading">
              <span className="eyebrow"><Ticket size={14} /> CIN SEVEN · TAQUILLA</span>
              <h2>{movie.title}</h2>
              <p>{presale ? 'PREVENTA · Elige tu función de estreno' : 'EN CARTELERA · Elige tu función'}</p>
            </div>
            <div className="booking-step">
              <label className="booking-label"><MapPin size={16} /> Complejo</label>
              <div className="booking-options venue-options">
                {cinemaVenues.map(item => (
                  <button
                    key={item.id}
                    className={venueId === item.id ? 'booking-option selected' : 'booking-option'}
                    onClick={() => { setVenueId(item.id); setRoomId(item.rooms[0].id); setTime(item.rooms[0].times[1]); setSelectedSeats([]); setSeatZone('all'); }}
                  >
                    <strong>{item.name.replace('CIN SEVEN · ', '')}</strong>
                    <small>{item.address.split(' · ')[1]}</small>
                  </button>
                ))}
              </div>
            </div>
            <div className="booking-step">
              <label className="booking-label"><MonitorPlay size={16} /> Sala y formato</label>
              <div className="booking-options room-options">
                {venue.rooms.map(item => (
                  <button
                    key={item.id}
                    className={room.id === item.id ? 'booking-option selected room-option' : 'booking-option room-option'}
                    onClick={() => { setRoomId(item.id); setTime(item.times[1]); setSelectedSeats([]); setSeatZone('all'); }}
                  >
                    <strong>{item.name}</strong>
                    <small>{item.format}</small>
                    <em>Desde ${item.price} MXN</em>
                  </button>
                ))}
              </div>
            </div>
            <div className="booking-step">
              <label className="booking-label"><CalendarDays size={16} /> {presale ? 'Fecha de estreno' : 'Día de función'}</label>
              <div className="booking-options">
                {dates.map(value => (
                  <button key={value} className={date === value ? 'booking-option selected' : 'booking-option'} onClick={() => { setDate(value); setSelectedSeats([]); }}>
                    <strong>{formatScreeningDate(value)}</strong>
                    {presale && value === startDate && <small>ESTRENO</small>}
                  </button>
                ))}
              </div>
            </div>
            <div className="booking-step">
              <label className="booking-label"><Clock3 size={16} /> Funciones <span>{room.name} · {room.format.split(' · ')[0]}</span></label>
              <div className="booking-options time-options">
                {room.times.map(value => (
                  <button key={value} className={time === value ? 'booking-option selected' : 'booking-option'} onClick={() => { setTime(value); setSelectedSeats([]); }}>
                    {value}<small>DISPONIBLE</small>
                  </button>
                ))}
              </div>
            </div>
            <div className="booking-step seat-selection-step">
              <div className="seat-selection-heading">
                <label className="booking-label"><Armchair size={16} /> Explora la sala y elige tus asientos</label>
                <span>Máximo 6 · Arrastra para girar, rueda para acercarte y toca una butaca. Pulsa Preferente F–G para centrar las últimas filas.</span>
              </div>
              <div className="cinema-zone-controls" role="group" aria-label="Acercamiento de la sala">
                <button aria-pressed={seatZone === 'all'} className={seatZone === 'all' ? 'active' : ''} onClick={() => setSeatZone('all')}>Sala completa</button>
                {seatZones.map(zone => (
                  <button key={zone.id} aria-pressed={seatZone === zone.id} className={seatZone === zone.id ? 'active' : ''} onClick={() => setSeatZone(zone.id)}>
                    {zone.label}<small>{zone.rows[0]}–{zone.rows[zone.rows.length - 1]}</small>
                  </button>
                ))}
              </div>
              <Suspense fallback={<div className="cinema-3d-loading">Preparando la sala inmersiva…</div>}>
                <CinemaRoom3D
                  room={room}
                  backdrop={movie.backdrop_path}
                  poster={movie.poster_path}
                  seatZone={activeSeatZone}
                  selectedSeats={selectedSeats}
                  taken={taken}
                  onToggleSeat={toggleSeat}
                  normalPrice={room.price}
                  premiumSurcharge={room.premiumSurcharge}
                />
              </Suspense>
              <details className="cinema-accessible-seat-list">
                <summary>Elegir asiento desde una lista</summary>
                <div>
                  {room.rows.flatMap(row => Array.from({ length: room.seatsPerRow }, (_, index) => {
                    const id = `${row}${index + 1}`;
                    const disabled = taken.includes(id) || (seatZone !== 'all' && !activeSeatZone.rows.includes(row));
                    return (
                      <button
                        key={id}
                        type="button"
                        disabled={disabled}
                        aria-pressed={selectedSeats.includes(id)}
                        className={selectedSeats.includes(id) ? 'selected' : ''}
                        onClick={() => toggleSeat(id)}
                      >
                        {id}
                      </button>
                    );
                  }))}
                </div>
              </details>
              <div className="seat-legend">
                <span><i />Disponible</span>
                <span><i className="chosen" />Tu selección</span>
                <span><i className="taken" />Ocupado</span>
                <span><i className="premium" />Preferente · +${room.premiumSurcharge}</span>
              </div>
            </div>
            <div className="booking-checkout-dock">
              {seatError && <p className="auth-error" role="alert" style={{ marginBottom: '8px' }}>{seatError}</p>}
              <div className="booking-summary">
                <div>
                  <small>{movie.title} · {formatScreeningDate(date)} · {time}</small>
                  <strong>{selectedSeats.length} {selectedSeats.length === 1 ? 'asiento' : 'asientos'}</strong>
                  <span>{venue.name} · {room.name} · {selectedSeats.length ? selectedSeats.join(', ') : 'Elige asientos'}</span>
                </div>
                <strong>${totalPrice} MXN</strong>
              </div>
              <button className="button button-primary booking-submit" disabled={!selectedSeats.length} onClick={() => setPaymentStep(true)}>
                Continuar al pago · {'$' + totalPrice} MXN
              </button>
              <p className="demo-payment-note">Pago de prueba: no se procesa ningún cargo real.</p>
            </div>
          </>
        )}
        {paymentStep && (
          <DemoPaymentDialog
            movieTitle={movie.title}
            total={totalPrice}
            customerEmail={customerEmail}
            customerName={customerName}
            onClose={() => setPaymentStep(false)}
            onPay={createDemoTickets}
          />
        )}
      </section>
    </div>
  );
}

export default function TicketOffice({ onBack, user, onRequireLogin }) {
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

  useEffect(() => {
    if (user && pendingMovie) {
      setSelectedMovie(pendingMovie);
      setPendingMovie(null);
    }
  }, [user, pendingMovie]);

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
      .then(([playingData, upcomingData]) => {
        if (active) {
          setNowPlaying(playingData.results || []);
          setUpcoming(upcomingData.results || []);
        }
      })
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

  const userTickets = user?.email
    ? tickets.filter(ticket => !ticket.isUsed && String(ticket.customerEmail || '').trim().toLowerCase() === user.email.trim().toLowerCase())
    : [];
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

  const renderMovie = (movie, presale) => (
    <article className="office-movie" key={`${presale ? 'pre' : 'now'}-${movie.id}`}>
      <button className="office-poster" onClick={() => chooseMovie(movie, presale)} aria-label={`Elegir función para ${movie.title}`}>
        <img src={imageUrl(movie.poster_path)} alt={`Póster de ${movie.title}`} loading="lazy" />
        <span className={`office-ribbon${presale ? ' presale' : ''}`}>{presale ? 'PREVENTA' : 'CARTELERA'}</span>
        <span className="office-poster-play"><Ticket size={18} /></span>
      </button>
      <div className="office-movie-info">
        <div>
          <strong>{movie.title}</strong>
          <small>{presale && movie.release_date ? `Estreno · ${formatScreeningDate(movie.release_date)}` : `★ ${movie.vote_average?.toFixed(1) || '—'} · ${movie.release_date?.slice(0, 4) || 'Cine'}`}</small>
        </div>
        <button onClick={() => chooseMovie(movie, presale)}>{presale ? 'Preventa' : 'Funciones'} <ArrowRight size={14} /></button>
      </div>
    </article>
  );

  return (
    <main className="ticket-office-page">
      <div className="ticket-office-top">
        <button className="ticket-back" onClick={onBack}><ArrowLeft size={16} /> Volver al catálogo</button>
        <span className="ticket-office-kicker">CIN SEVEN · TU CINE, TU NOCHE</span>
        <h1>La función<br /><em>comienza aquí.</em></h1>
        <p>Elige película, horario y asiento. Tus boletos digitales se guardan en este dispositivo.</p>
        <div className="office-tabs">
          <button className={!showMyTickets && !showConcessions && !showClub ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowConcessions(false); setShowClub(false); }}>Cartelera y preventa</button>
          <button className={showConcessions ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowClub(false); setShowConcessions(true); }}>Dulcería <ShoppingBag size={14} />{concessionCount ? ` · ${concessionCount}` : ''}</button>
          <button className={showClub ? 'active' : ''} onClick={() => { setShowMyTickets(false); setShowConcessions(false); setShowClub(true); }}>Club CIN SEVEN</button>
          <button className={showMyTickets ? 'active' : ''} onClick={() => { if (!user) { onRequireLogin(); return; } setShowConcessions(false); setShowClub(false); setShowMyTickets(true); }}>Mis boletos{userTickets.length ? ` · ${userTickets.length}` : ''}</button>
        </div>
      </div>

      {showClub ? (
        <section className="club-section">
          <div className="club-hero">
            <span className="section-kicker">CIN SEVEN · CLUB</span>
            <h2>Tu cine viene<br /><em>con beneficios.</em></h2>
            <p>Únete al club de quienes siempre tienen un buen plan para la función.</p>
            <div className="club-member-card">
              <span>MEMBRESÍA CIN SEVEN</span>
              <strong>{user?.profile?.displayName || user?.email || 'Invitado'}</strong>
              <small>{user ? 'MIEMBRO · NIVEL ESTRELLA' : 'INICIA SESIÓN PARA ACTIVAR TUS BENEFICIOS'}</small>
              <b>C7</b>
            </div>
          </div>
          <div className="club-perks">
            <article><span>01</span><strong>Combos exclusivos</strong><p>Precios especiales en combos seleccionados para miembros.</p></article>
            <article><span>02</span><strong>Promociones antes que nadie</strong><p>Entérate primero de preventas, funciones y promociones.</p></article>
            <article><span>03</span><strong>Beneficios de cumpleaños</strong><p>Una sorpresa especial para celebrar tu mes de cine.</p></article>
          </div>
          <div className="club-exclusive">
            <div className="office-section-heading">
              <span className="section-kicker">SOLO PARA MIEMBROS</span>
              <h2>Combos Club</h2>
              <p>Promociones de demostración que puedes agregar al pedido de dulcería.</p>
            </div>
            <div className="club-combos">
              {[
                { id: 'club-duo', name: 'Dúo Club', description: 'Palomitas grandes y dos refrescos', price: 169, old: 199, emoji: '🍿' },
                { id: 'club-maraton', name: 'Maratón Club', description: 'Dos palomitas, nachos y cuatro bebidas', price: 319, old: 359, emoji: '🎬' },
              ].map(combo => (
                <article key={combo.id}>
                  <span>{combo.emoji}</span>
                  <small>PRECIO CLUB</small>
                  <h3>{combo.name}</h3>
                  <p>{combo.description}</p>
                  <strong>${combo.price} <del>${combo.old}</del> MXN</strong>
                  <button
                    className="button button-primary"
                    onClick={() => {
                      setShowClub(false);
                      setShowMyTickets(false);
                      setShowConcessions(true);
                      setActiveConcessionCategory('Todo');
                      setFeaturedConcessionId(combo.id);
                    }}
                  >
                    Ver dulcería
                  </button>
                </article>
              ))}
            </div>
          </div>
          {!user && <button className="button button-primary club-join" onClick={onRequireLogin}>Inicia sesión para unirte al club</button>}
        </section>
      ) : showConcessions ? (
        <section className="concessions-section">
          <div className="office-section-heading">
            <span className="section-kicker">CIN SEVEN · DULCERÍA</span>
            <h2>Elige tu antojo</h2>
            <p>Arma tu combo para la función. Selecciona un producto y descubre cómo cambia la experiencia.</p>
          </div>
          <div className="concessions-layout">
            <section className="concession-store" style={{ '--product-color': featuredConcession.accent }}>
              <div className="concession-categories" role="group" aria-label="Filtrar productos de dulcería">
                {concessionCategories.map(category => (
                  <button
                    key={category}
                    className={activeConcessionCategory === category ? 'active' : ''}
                    aria-pressed={activeConcessionCategory === category}
                    onClick={() => selectConcessionCategory(category)}
                  >
                    {category}<span>{category === 'Todo' ? concessionProducts.length : concessionProducts.filter(product => product.category === category).length}</span>
                  </button>
                ))}
              </div>
              <div className="concession-stage">
                <div className="concession-stage-copy" key={`copy-${featuredConcession.id}`}>
                  <span className="concession-stage-index">CIN SEVEN · {String(concessionProducts.findIndex(product => product.id === featuredConcession.id) + 1).padStart(2, '0')} / {String(concessionProducts.length).padStart(2, '0')}</span>
                  <span className="concession-stage-tag">{featuredConcession.tag}</span>
                  <h3>{featuredConcession.name}</h3>
                  <p>{featuredConcession.description}</p>
                  <strong className="concession-feature-price">${featuredConcession.price}<small> MXN</small></strong>
                  <div className="concession-feature-actions">
                    {concessionCart[featuredConcession.id] ? (
                      <div className="concession-quantity">
                        <button aria-label={`Quitar ${featuredConcession.name}`} onClick={() => changeConcessionQuantity(featuredConcession.id, -1)}><Minus size={15} /></button>
                        <span>{concessionCart[featuredConcession.id]}</span>
                        <button aria-label={`Agregar ${featuredConcession.name}`} onClick={() => changeConcessionQuantity(featuredConcession.id, 1)}><Plus size={15} /></button>
                      </div>
                    ) : (
                      <button className="concession-add" onClick={() => changeConcessionQuantity(featuredConcession.id, 1)}><Plus size={16} /> Agregar al pedido</button>
                    )}
                    <span>Preparado para tu función</span>
                  </div>
                </div>
                <div className="concession-stage-visual" key={`visual-${featuredConcession.id}`} aria-hidden="true">
                  <div className="concession-stage-orbit" />
                  {featuredConcession.images ? (
                    <div className="concession-combo-stack">
                      {featuredConcession.images.map((src, index) => <img key={`${src}-${index}`} src={src} alt="" style={{ '--stack-index': index }} />)}
                    </div>
                  ) : featuredConcession.image ? (
                    <>
                      <img className="concession-feature-image" src={featuredConcession.image} alt="" />
                      {featuredConcession.id !== 'collectible-bucket' && <span className="concession-feature-brand">CIN SEVEN</span>}
                    </>
                  ) : (
                    <span className="concession-feature-emoji">{featuredConcession.emoji}</span>
                  )}
                  <div className="concession-stage-controls">
                    <button onClick={() => stepFeaturedConcession(-1)} aria-label="Producto anterior"><ArrowLeft size={17} /></button>
                    <button onClick={() => stepFeaturedConcession(1)} aria-label="Siguiente producto"><ArrowRight size={17} /></button>
                  </div>
                </div>
              </div>
              <div className="concession-product-rail" aria-label="Productos disponibles">
                {visibleConcessions.map(product => (
                  <button
                    key={product.id}
                    className={featuredConcession.id === product.id ? 'active' : ''}
                    aria-pressed={featuredConcession.id === product.id}
                    onClick={() => setFeaturedConcessionId(product.id)}
                  >
                    <span className="concession-rail-image">
                      {product.images ? <img src={product.images[0]} alt="" /> : product.image ? <img src={product.image} alt="" /> : <span>{product.emoji}</span>}
                    </span>
                    <span className="concession-rail-copy">
                      <strong>{product.name}</strong>
                      <small>${product.price} MXN</small>
                    </span>
                  </button>
                ))}
              </div>
            </section>
            <aside className="concession-checkout">
              <span className="section-kicker">TU PEDIDO</span>
              <h3><ShoppingBag size={17} /> Dulcería <small>{concessionCount} {concessionCount === 1 ? 'artículo' : 'artículos'}</small></h3>
              {concessionCount ? (
                <div className="concession-order-lines">
                  {concessionProducts.filter(product => concessionCart[product.id]).map(product => (
                    <div key={product.id}><span>{concessionCart[product.id]} × {product.name}</span><strong>${product.price * concessionCart[product.id]}</strong></div>
                  ))}
                </div>
              ) : (
                <p className="concession-empty">Agrega tus favoritos y aparecerán aquí.</p>
              )}
              <div className="concession-total"><span>Total</span><strong>${concessionTotal} MXN</strong></div>
              <button className="button button-primary concession-pay" disabled={!concessionCount} onClick={buyConcessions}>Continuar con el pedido <ArrowRight size={15} /></button>
              <small className="concession-checkout-note">Pedido de demostración · pago simulado</small>
            </aside>
          </div>
        </section>
      ) : showMyTickets ? (
        <section className="my-tickets-section">
          <div className="office-section-heading">
            <span className="section-kicker">TU COLECCIÓN</span>
            <h2>Mis boletos</h2>
          </div>
          <TicketCarousel tickets={userTickets} />
        </section>
      ) : loading ? (
        <p className="office-state">Cargando cartelera desde TMDB…</p>
      ) : error ? (
        <p className="inline-error office-state">{error}</p>
      ) : (
        <>
          <section className="office-movie-section">
            <div className="office-section-heading"><span className="section-kicker">HOY EN CIN SEVEN</span><h2>En cartelera</h2><p>Películas disponibles en nuestras salas y funciones.</p></div>
            {nowPlaying.length ? <div className="office-movie-grid">{nowPlaying.slice(0, 8).map(movie => renderMovie(movie, false))}</div> : <p className="office-state">No hay películas disponibles en cartelera en este momento.</p>}
          </section>
          <section className="office-movie-section presale-section">
            <div className="office-section-heading"><span className="section-kicker">SÉ DE LOS PRIMEROS</span><h2>Preventa</h2><p>Aparta tus asientos para próximos estrenos.</p></div>
            {presaleMovies.length ? <div className="office-movie-grid">{presaleMovies.slice(0, 8).map(movie => renderMovie(movie, true))}</div> : <p className="office-state">No hay estrenos próximos disponibles para preventa.</p>}
          </section>
        </>
      )}

      {concessionOrder && (
        <div className="concession-success-backdrop" onClick={() => setConcessionOrder(null)}>
          <section className="concession-success" onClick={event => event.stopPropagation()}>
            <span className="concession-success-icon"><Check size={25} /></span>
            <span className="section-kicker">PEDIDO CONFIRMADO</span>
            <h2>¡Que disfrutes la función!</h2>
            <p>Tu pedido <strong>{concessionOrder.number}</strong> quedó registrado para recoger en dulcería.</p>
            <div>{concessionOrder.items.map(item => <span key={item.id}>{item.quantity} × {item.name}</span>)}</div>
            <strong className="concession-success-total">Total · ${concessionOrder.total} MXN</strong>
            <button className="button button-primary" onClick={() => setConcessionOrder(null)}>Listo</button>
          </section>
        </div>
      )}

      {selectedMovie && (
        <TicketBookingDialog
          movie={selectedMovie.movie}
          presale={selectedMovie.presale}
          existingTickets={userTickets}
          customerEmail={user.email}
          customerName={user.profile?.displayName || ''}
          onClose={() => setSelectedMovie(null)}
          onPurchased={saveTicket}
        />
      )}
    </main>
  );
}
