const router = require('express').Router();
const pool = require('../db');
const { requireUser } = require('../middleware/auth');
const { HttpError } = require('../errors');
const { ZONE_CENTER, ZONE_KM, distKm } = require('../zone');


const LABELS = ['dar', 'khedma', 'autre'];
const MAX = 5;
const COLS = 'id, label, address, lat::float8 AS lat, lng::float8 AS lng, is_default';


function validate(d) {
  if (!LABELS.includes(d.label)) throw new HttpError(400, 'Type invalide');
  const address = String(d.address || '').trim();
  if (address.length < 6 || address.length > 300) throw new HttpError(400, 'Adresse invalide');
  const lat = Number(d.lat);
  const lng = Number(d.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng) ||
      Math.abs(lat) > 90 || Math.abs(lng) > 180) {
    throw new HttpError(400, 'Position invalide');
  }
  if (distKm(ZONE_CENTER, { lat, lng }) > ZONE_KM) {
    throw new HttpError(400, 'Hors zone de livraison');
  }
  return {
    label: d.label,
    address,
    lat: Math.round(lat * 1e6) / 1e6,
    lng: Math.round(lng * 1e6) / 1e6,
  };
}


// users.address/lat/lng = copie de l'adresse par défaut (le reste du code l'utilise)
async function syncUser(c, uid) {
  const { rows } = await c.query(
    'SELECT address, lat, lng FROM addresses WHERE user_id = $1 AND is_default', [uid]);
  const d = rows[0] || {};
  await c.query('UPDATE users SET address = $2, lat = $3, lng = $4 WHERE id = $1',
    [uid, d.address ?? null, d.lat ?? null, d.lng ?? null]);
}


// transaction + gestion d'erreurs. fn retourne [status, body]
async function run(res, fn) {
  const c = await pool.connect();
  try {
    await c.query('BEGIN');
    const [status, body] = await fn(c);
    await c.query('COMMIT');
    res.status(status).json(body);
  } catch (e) {
    await c.query('ROLLBACK');
    if (e instanceof HttpError) return res.status(e.status).json({ error: e.message });
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  } finally {
    c.release();
  }
}


router.get('/', requireUser, async (req, res) => {
  try {
    const { rows } = await pool.query(
      `SELECT ${COLS} FROM addresses WHERE user_id = $1
       ORDER BY is_default DESC, id`, [req.user.id]);
    res.json(rows);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});


router.post('/', requireUser, (req, res) => run(res, async (c) => {
  const uid = req.user.id;
  const d = validate(req.body || {});
  await c.query('SELECT id FROM users WHERE id = $1 FOR UPDATE', [uid]); // anti-course
  const { rows: [{ n }] } = await c.query(
    'SELECT count(*)::int AS n FROM addresses WHERE user_id = $1', [uid]);
  if (n >= MAX) throw new HttpError(400, `Maximum ${MAX} adresses`);


  const makeDefault = n === 0 || (req.body && req.body.is_default === true);
  if (makeDefault) {
    await c.query('UPDATE addresses SET is_default = false WHERE user_id = $1', [uid]);
  }
  const { rows } = await c.query(
    `INSERT INTO addresses (user_id, label, address, lat, lng, is_default)
     VALUES ($1, $2, $3, $4, $5, $6) RETURNING ${COLS}`,
    [uid, d.label, d.address, d.lat, d.lng, makeDefault]);
  if (makeDefault) await syncUser(c, uid);
  return [201, rows[0]];
}));


router.patch('/:id', requireUser, (req, res) => run(res, async (c) => {
  const uid = req.user.id;
  const id = Number(req.params.id);
  const b = req.body || {};
  const { rows: old } = await c.query(
    `SELECT ${COLS} FROM addresses WHERE id = $1 AND user_id = $2 FOR UPDATE`, [id, uid]);
  if (!old.length) throw new HttpError(404, 'Adresse introuvable');
  const o = old[0];


  const d = validate({
    label: b.label ?? o.label,
    address: b.address ?? o.address,
    lat: b.lat ?? o.lat,
    lng: b.lng ?? o.lng,
  });
  const makeDefault = b.is_default === true && !o.is_default;
  if (makeDefault) {
    await c.query('UPDATE addresses SET is_default = false WHERE user_id = $1', [uid]);
  }
  const { rows } = await c.query(
    `UPDATE addresses
        SET label = $3, address = $4, lat = $5, lng = $6,
            is_default = is_default OR $7
      WHERE id = $1 AND user_id = $2 RETURNING ${COLS}`,
    [id, uid, d.label, d.address, d.lat, d.lng, makeDefault]);
  if (rows[0].is_default) await syncUser(c, uid);
  return [200, rows[0]];
}));


router.delete('/:id', requireUser, (req, res) => run(res, async (c) => {
  const uid = req.user.id;
  const { rows } = await c.query(
    'DELETE FROM addresses WHERE id = $1 AND user_id = $2 RETURNING is_default',
    [Number(req.params.id), uid]);
  if (!rows.length) throw new HttpError(404, 'Adresse introuvable');
  if (rows[0].is_default) {
    // une autre adresse devient la principale
    await c.query(
      `UPDATE addresses SET is_default = true
       WHERE id = (SELECT id FROM addresses WHERE user_id = $1 ORDER BY id LIMIT 1)`,
      [uid]);
  }
  await syncUser(c, uid);
  return [200, { ok: true }];
}));


module.exports = router;


