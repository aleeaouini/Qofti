CREATE TABLE IF NOT EXISTS promo_codes (
  id SERIAL PRIMARY KEY,
  code VARCHAR(30) NOT NULL UNIQUE,
  percent INT NOT NULL CHECK (percent BETWEEN 1 AND 100),
  min_subtotal_millimes INT NOT NULL DEFAULT 0 CHECK (min_subtotal_millimes >= 0),
  max_uses INT CHECK (max_uses IS NULL OR max_uses >= 1),  -- NULL = illimité
  used_count INT NOT NULL DEFAULT 0,
  expires_at TIMESTAMPTZ,                                   -- NULL = jamais
  active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO promo_codes (code, percent) VALUES ('JEDAIDA10', 10)
ON CONFLICT (code) DO NOTHING;