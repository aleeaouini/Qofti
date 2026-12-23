CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  phone VARCHAR(20) UNIQUE NOT NULL,
  name VARCHAR(100),
  address TEXT,
  role VARCHAR(10) NOT NULL DEFAULT 'client'
       CHECK (role IN ('client','admin','driver')),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE categories (
  id SERIAL PRIMARY KEY,
  name VARCHAR(80) NOT NULL,
  image_url TEXT,
  sort_order INT DEFAULT 0
);

CREATE TABLE products (
  id SERIAL PRIMARY KEY,
  category_id INT NOT NULL REFERENCES categories(id),
  name VARCHAR(120) NOT NULL,
  description TEXT,
  image_url TEXT,
  price_millimes INT NOT NULL,
  unit VARCHAR(10) NOT NULL DEFAULT 'kg',
  in_stock BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  user_id INT NOT NULL REFERENCES users(id),
  driver_id INT REFERENCES users(id),
  status VARCHAR(15) NOT NULL DEFAULT 'received'
         CHECK (status IN ('received','accepted','preparing','delivering','delivered','cancelled')),
  address TEXT NOT NULL,
  phone VARCHAR(20) NOT NULL,
  delivery_slot VARCHAR(10) NOT NULL,
  note TEXT,
  subtotal_millimes INT NOT NULL,
  delivery_fee_millimes INT NOT NULL DEFAULT 0,
  total_millimes INT NOT NULL,
  payment_method VARCHAR(10) DEFAULT 'cash',
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE order_items (
  id SERIAL PRIMARY KEY,
  order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id INT NOT NULL REFERENCES products(id),
  product_name VARCHAR(120) NOT NULL,
  unit_price_millimes INT NOT NULL,
  quantity NUMERIC(6,2) NOT NULL
);

INSERT INTO categories (name, sort_order) VALUES
  ('Khodra', 1), ('Ghalla', 2), ('A3chab', 3);

INSERT INTO products (category_id, name, price_millimes, unit) VALUES
  (1, 'Tomate', 1800, 'kg'),
  (1, 'Batata', 1400, 'kg'),
  (1, 'Concombre', 2200, 'kg'),
  (2, 'Fraise', 7500, 'kg'),
  (2, 'Orange', 2500, 'kg');