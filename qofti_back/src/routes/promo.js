const router = require('express').Router();
const pool = require('../db');
const { HttpError } = require('../errors');
const { previewPromo } = require('../promo');

// limite simple anti-devinette: 20 essais / 10 min / IP
const hits = new Map();
function limited(ip) {
  const now = Date.now();
  const list = (hits.get(ip) || []).filter((t) => now - t < 10 * 60 * 1000);
  list.push(now);
  hits.set(ip, list);
  return list.length > 20;
}

router.post('/check', async (req, res) => {
  try {
    if (limited(req.ip)) {
      return res.status(429).json({ error: 'Trop d\'essais, réessayez plus tard' });
    }
    const code = String((req.body && req.body.code) || '').trim().toUpperCase();
    const subtotal = Number(req.body && req.body.subtotal_millimes);
    if (!code || code.length > 30 || !Number.isFinite(subtotal) || subtotal < 0) {
      return res.status(400).json({ error: 'Code promo invalide' });
    }
    const p = await previewPromo(pool, code, Math.round(subtotal));
    res.json({ code: p.code, percent: p.percent, discount_millimes: p.discount });
  } catch (e) {
    if (e instanceof HttpError) return res.status(e.status).json({ error: e.message });
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

module.exports = router;