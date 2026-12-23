const router = require('express').Router();
const pool = require('../db');
const { HttpError } = require('../errors');
const { requireAdmin } = require('../middleware/admin');

router.use(requireAdmin);

const wrap = (fn) => (req, res) =>
  fn(req, res).catch((e) => {
    if (e instanceof HttpError) return res.status(e.status).json({ error: e.message });
    if (e.code === '23505') return res.status(409).json({ error: 'Ce code existe déjà' });
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  });

const isInt = (n) => Number.isInteger(n);

// valide seulement les champs presents (liste blanche)
function parseFields(b) {
  const out = {};
  if ('code' in b) {
    const c = String(b.code || '').trim().toUpperCase();
    if (!/^[A-Z0-9_-]{3,30}$/.test(c)) {
      throw new HttpError(400, 'Code invalide (3 à 30 lettres, chiffres, - ou _)');
    }
    out.code = c;
  }
  if ('percent' in b) {
    const n = Number(b.percent);
    if (!isInt(n) || n < 1 || n > 100) throw new HttpError(400, 'Pourcentage invalide (1 à 100)');
    out.percent = n;
  }
  if ('min_subtotal_millimes' in b) {
    const n = Number(b.min_subtotal_millimes);
    if (!isInt(n) || n < 0) throw new HttpError(400, 'Minimum invalide');
    out.min_subtotal_millimes = n;
  }
  if ('max_uses' in b) {
    if (b.max_uses === null || b.max_uses === '') {
      out.max_uses = null;
    } else {
      const n = Number(b.max_uses);
      if (!isInt(n) || n < 1) throw new HttpError(400, "Nombre d'utilisations invalide");
      out.max_uses = n;
    }
  }
  if ('expires_at' in b) {
    if (b.expires_at === null || b.expires_at === '') {
      out.expires_at = null;
    } else {
      const d = new Date(b.expires_at);
      if (Number.isNaN(d.getTime())) throw new HttpError(400, 'Date invalide');
      out.expires_at = d.toISOString();
    }
  }
  if ('active' in b) out.active = !!b.active;
  return out;
}

router.get('/', wrap(async (req, res) => {
  const { rows } = await pool.query('SELECT * FROM promo_codes ORDER BY id DESC');
  res.json(rows);
}));

router.post('/', wrap(async (req, res) => {
  const f = parseFields(req.body || {});
  if (!f.code || f.percent == null) throw new HttpError(400, 'Code et pourcentage requis');
  const keys = Object.keys(f);
  const { rows } = await pool.query(
    `INSERT INTO promo_codes (${keys.join(',')})
     VALUES (${keys.map((_, i) => `$${i + 1}`).join(',')}) RETURNING *`,
    keys.map((k) => f[k])
  );
  res.status(201).json(rows[0]);
}));

router.patch('/:id', wrap(async (req, res) => {
  const f = parseFields(req.body || {});
  delete f.code; // le code ne change pas: creer un nouveau
  const keys = Object.keys(f);
  if (!keys.length) throw new HttpError(400, 'Rien à modifier');
  const vals = keys.map((k) => f[k]);
  vals.push(req.params.id);
  const { rows } = await pool.query(
    `UPDATE promo_codes SET ${keys.map((k, i) => `${k}=$${i + 1}`).join(',')}
     WHERE id=$${vals.length} RETURNING *`,
    vals
  );
  if (!rows[0]) throw new HttpError(404, 'Code introuvable');
  res.json(rows[0]);
}));

router.delete('/:id', wrap(async (req, res) => {
  await pool.query('DELETE FROM promo_codes WHERE id=$1', [req.params.id]);
  res.json({ ok: true });
}));

module.exports = router;