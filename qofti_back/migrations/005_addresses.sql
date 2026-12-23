CREATE TABLE IF NOT EXISTS addresses (
  id SERIAL PRIMARY KEY,
  user_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label VARCHAR(10) NOT NULL DEFAULT 'autre'
        CHECK (label IN ('dar','khedma','autre')),
  address TEXT NOT NULL,
  lat NUMERIC(9,6) NOT NULL,
  lng NUMERIC(9,6) NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS addresses_user_idx ON addresses(user_id);
-- adresse par défaut wa7da lkol user
CREATE UNIQUE INDEX IF NOT EXISTS addresses_one_default
  ON addresses(user_id) WHERE is_default;

-- na9el el adresse el 7aliya mta3 kol client k "Dar" par défaut
INSERT INTO addresses (user_id, label, address, lat, lng, is_default)
SELECT id, 'dar', address, lat, lng, true FROM users
WHERE address IS NOT NULL AND lat IS NOT NULL AND lng IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM addresses a WHERE a.user_id = users.id);