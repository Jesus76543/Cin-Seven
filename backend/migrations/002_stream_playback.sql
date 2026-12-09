CREATE TABLE stream_assets (
  movie_id bigint PRIMARY KEY CHECK (movie_id > 0),
  stream_uid text NOT NULL UNIQUE,
  enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE watch_progress (
  user_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  movie_id bigint NOT NULL CHECK (movie_id > 0),
  position_seconds integer NOT NULL DEFAULT 0 CHECK (position_seconds >= 0),
  duration_seconds integer NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, movie_id)
);

CREATE INDEX watch_progress_recent_idx ON watch_progress(user_id, updated_at DESC);
