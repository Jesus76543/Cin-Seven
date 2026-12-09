CREATE TABLE tickets (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  code text NOT NULL UNIQUE,
  event_key text NOT NULL,
  movie_id integer NOT NULL,
  title text NOT NULL,
  poster text,
  screening_date text NOT NULL,
  screening_time text NOT NULL,
  venue text NOT NULL,
  venue_short text NOT NULL,
  venue_address text NOT NULL DEFAULT '',
  hall text NOT NULL,
  format text NOT NULL DEFAULT '',
  seats text[] NOT NULL,
  price integer NOT NULL,
  total integer NOT NULL,
  customer_email text NOT NULL,
  payment_method text NOT NULL DEFAULT 'Tarjeta de prueba',
  payment_status text NOT NULL DEFAULT 'APROBADO',
  payment_reference text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE ticket_seats (
  event_key text NOT NULL,
  seat_id text NOT NULL,
  ticket_id bigint NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (event_key, seat_id)
);

CREATE INDEX tickets_user_id_created_idx ON tickets(user_id, created_at DESC);
CREATE INDEX tickets_event_key_idx ON tickets(event_key);
