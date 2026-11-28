-- Demo data for the read-only database recipe.
-- Build the database with: sqlite3 data/shop.db < data/seed.sql
CREATE TABLE users (
  id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  country TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE TABLE orders (
  id INTEGER PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users (id),
  total_cents INTEGER NOT NULL,
  status TEXT NOT NULL,
  created_at TEXT NOT NULL
);

INSERT INTO users (id, email, country, created_at) VALUES
  (1, 'dana@example.com', 'DE', '2026-08-02T09:15:00Z'),
  (2, 'omar@example.com', 'JO', '2026-08-19T14:40:00Z'),
  (3, 'lea@example.com', 'FR', '2026-09-05T08:05:00Z'),
  (4, 'sam@example.com', 'DE', '2026-10-11T17:30:00Z'),
  (5, 'noor@example.com', 'JO', '2026-11-01T11:00:00Z');

INSERT INTO orders (id, user_id, total_cents, status, created_at) VALUES
  (1, 1, 4599, 'paid', '2026-09-03T10:00:00Z'),
  (2, 1, 12900, 'paid', '2026-10-14T12:30:00Z'),
  (3, 2, 2350, 'refunded', '2026-10-20T09:45:00Z'),
  (4, 3, 8800, 'paid', '2026-11-02T16:20:00Z'),
  (5, 3, 1999, 'paid', '2026-11-09T13:10:00Z'),
  (6, 4, 6400, 'pending', '2026-11-15T19:05:00Z'),
  (7, 1, 3100, 'paid', '2026-11-20T08:50:00Z'),
  (8, 2, 15750, 'paid', '2026-11-22T21:15:00Z');
