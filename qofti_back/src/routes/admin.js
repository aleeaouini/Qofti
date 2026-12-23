const router = require('express').Router();
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const pool = require('../db');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });
const EXT = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp' };

const upload = multer({
  storage: multer.diskStorage({
    destination: UPLOAD_DIR,
    filename: (req, file, cb) =>
      cb(null, crypto.randomBytes(12).toString('hex') + EXT[file.mimetype]),
  }),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 Mo
  fileFilter: (req, file, cb) => cb(null, !!EXT[file.mimetype]),
});

const STATUSES = ['received', 'accepted', 'preparing', 'delivering', 'delivered', 'cancelled'];
const wrap = (fn) => (req, res) => fn(req, res).catch((e) => {
  console.error(e);
  res.status(500).json({ error: 'Erreur serveur' });
});
const validNum = (v) => Number.isFinite(Number(v)) && Number(v) >= 0;

// ---- Login (max 5 essais / 15 min par IP) ----
const attempts = new Map();
function safeEqual(a, b) {
  const x = crypto.createHash('sha256').update(String(a)).digest();
  const y = crypto.createHash('sha256').update(String(b)).digest();
  return crypto.timingSafeEqual(x, y);
}

router.post('/login', (req, res) => {
  const ip = req.ip;
  const a = attempts.get(ip) || { count: 0, until: 0 };
  if (a.count >= 5 && Date.now() < a.until) {
    return res.status(429).json({ error: "Trop d'essais, réessayez plus tard" });
  }
  if (!process.env.ADMIN_PASSWORD || !process.env.JWT_SECRET) {
    return res.status(500).json({ error: 'ADMIN_PASSWORD ou JWT_SECRET manquant dans .env' });
  }
  if (!safeEqual((req.body && req.body.password) || '', process.env.ADMIN_PASSWORD)) {
    attempts.set(ip, { count: a.count + 1, until: Date.now() + 15 * 60 * 1000 });
    return res.status(401).json({ error: 'Mot de passe incorrect' });
  }
  attempts.delete(ip);
  const token = jwt.sign({ role: 'admin' }, process.env.JWT_SECRET, {
    algorithm: 'HS256',
    expiresIn: '12h',
  });
  res.json({ token });
});

// ---- Tout ce qui suit est protégé: token ADMIN uniquement ----
router.use((req, res, next) => {
  try {
    const t = (req.headers.authorization || '').replace('Bearer ', '');
    const p = jwt.verify(t, process.env.JWT_SECRET, { algorithms: ['HS256'] });
    if (p.role !== 'admin') throw new Error('not admin');
    next();
  } catch {
    res.status(401).json({ error: 'Non autorisé' });
  }
});

// ---- Commandes ----
router.get('/orders', wrap(async (req, res) => {
  const { rows } = await pool.query(`
    SELECT o.id, o.status, o.phone, o.address, o.delivery_slot, o.note,
           o.lat, o.lng,
           o.subtotal_millimes, o.discount_millimes, o.promo_code,
           o.delivery_fee_millimes, o.total_millimes, o.created_at, u.name,
           (SELECT json_agg(json_build_object('name', i.product_name,
                    'qty', i.quantity, 'price', i.unit_price_millimes))
              FROM order_items i WHERE i.order_id = o.id) AS items
    FROM orders o JOIN users u ON u.id = o.user_id
    ORDER BY o.id DESC LIMIT 200`);
  res.json(rows);
}));

router.patch('/orders/:id/status', wrap(async (req, res) => {
  const { status } = req.body;
  if (!STATUSES.includes(status)) {
    return res.status(400).json({ error: 'Statut invalide' });
  }
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(
      'SELECT status FROM orders WHERE id=$1 FOR UPDATE', [req.params.id]);
    if (!rows.length) {
      await client.query('ROLLBACK');
      return res.status(404).json({ error: 'Commande introuvable' });
    }
    const old = rows[0].status;
    if (old === 'cancelled' && status !== 'cancelled') {
      await client.query('ROLLBACK');
      return res.status(409).json({ error: 'Commande annulée: impossible de la réactiver' });
    }
    if (old !== 'cancelled' && status === 'cancelled') {
            await client.query(
        `UPDATE promo_codes SET used_count = GREATEST(used_count - 1, 0)
         WHERE code = (SELECT promo_code FROM orders WHERE id = $1)`,
        [req.params.id]);
      // remet le stock
      await client.query(
        
        `UPDATE products p SET stock_kg = p.stock_kg + i.quantity
         FROM order_items i WHERE i.order_id = $1 AND i.product_id = p.id`,
        [req.params.id]);
    }
    await client.query('UPDATE orders SET status=$1 WHERE id=$2', [status, req.params.id]);
    await client.query('COMMIT');
    res.json({ ok: true });
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}));

// ---- Catégories ----
router.get('/categories', wrap(async (req, res) => {
  const { rows } = await pool.query('SELECT id, name FROM categories ORDER BY sort_order, id');
  res.json(rows);
}));

// ---- Produits ----
router.get('/products', wrap(async (req, res) => {
  const { rows } = await pool.query('SELECT * FROM products ORDER BY id');
  res.json(rows);
}));

router.post('/products', wrap(async (req, res) => {
  const b = req.body;
  const stock = b.stock_kg ?? 0;
  if (!b.name || !Number.isInteger(b.category_id) ||
      !Number.isInteger(b.price_millimes) || b.price_millimes <= 0 || !validNum(stock)) {
    return res.status(400).json({ error: 'Données invalides' });
  }
  const { rows } = await pool.query(
    `INSERT INTO products
       (category_id, name, price_millimes, unit, image_url, badge, description, stock_kg)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING *`,
    [b.category_id, String(b.name).trim(), b.price_millimes, b.unit || 'kg',
     b.image_url || null, b.badge || null, b.description || null, Number(stock)]
  );
  res.status(201).json(rows[0]);
}));

router.patch('/products/:id', wrap(async (req, res) => {
  const allowed = ['name', 'category_id', 'price_millimes', 'unit', 'image_url',
                   'badge', 'description', 'in_stock', 'stock_kg', 'low_stock_kg'];
  const sets = [];
  const vals = [];
  for (const k of allowed) {
    if (k in req.body) {
      vals.push(req.body[k]);
      sets.push(`${k}=$${vals.length}`);
    }
  }
  if (!sets.length) return res.status(400).json({ error: 'Rien à modifier' });
  if ('price_millimes' in req.body &&
      (!Number.isInteger(req.body.price_millimes) || req.body.price_millimes <= 0)) {
    return res.status(400).json({ error: 'Prix invalide' });
  }
  for (const k of ['stock_kg', 'low_stock_kg']) {
    if (k in req.body && !validNum(req.body[k])) {
      return res.status(400).json({ error: 'Stock invalide' });
    }
  }
  vals.push(req.params.id);
  const { rows } = await pool.query(
    `UPDATE products SET ${sets.join(',')} WHERE id=$${vals.length} RETURNING *`, vals);
  res.json(rows[0] || {});
}));
// ---- Avis ----
router.get('/reviews', wrap(async (req, res) => {
  const { rows } = await pool.query(`
    SELECT r.id, r.order_id, r.rating, r.comment, r.created_at,
           u.name, o.phone
    FROM reviews r
    JOIN users u  ON u.id = r.user_id
    JOIN orders o ON o.id = r.order_id
    ORDER BY r.id DESC LIMIT 200`);
  res.json(rows);
}));

router.post('/upload', (req, res) => {
  upload.single('image')(req, res, (err) => {
    if (err || !req.file) {
      return res.status(400).json({ error: 'Image invalide (jpg, png, webp, max 5 Mo)' });
    }
    res.status(201).json({ url: '/uploads/' + req.file.filename });
  });
});
module.exports = router;