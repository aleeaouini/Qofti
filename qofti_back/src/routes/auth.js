const router = require('express').Router();
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const pool = require('../db');
const { requireUser } = require('../middleware/auth');
const { ZONE_CENTER, ZONE_KM, distKm } = require('../zone');

const OTP_TTL_MIN = 5;
const MAX_CODES_PER_10_MIN = 3;
const MAX_ATTEMPTS = 5;

const normPhone = (v) => String(v || '').replace(/\s|\+216/g, '');
const hash = (phone, code) =>
  crypto.createHmac('sha256', process.env.JWT_SECRET).update(`${phone}:${code}`).digest('hex');

// Dev: le code s'affiche dans la console. Prod: brancher un fournisseur SMS ici.
async function sendSms(phone, code) {
  console.log(`[OTP] ${phone} -> ${code}`);
}

router.post('/request-otp', async (req, res) => {
  try {
    const phone = normPhone(req.body && req.body.phone);
    if (!/^\d{8}$/.test(phone)) {
      return res.status(400).json({ error: 'Numéro de téléphone invalide' });
    }

    const { rows } = await pool.query(
      `SELECT count(*)::int AS n FROM otp_codes
       WHERE phone = $1 AND created_at > now() - interval '10 minutes'`,
      [phone]
    );
    if (rows[0].n >= MAX_CODES_PER_10_MIN) {
      return res.status(429).json({ error: 'Trop de demandes, réessayez dans quelques minutes' });
    }

    const code = String(crypto.randomInt(100000, 1000000));
    await pool.query(
      `INSERT INTO otp_codes (phone, code_hash, expires_at)
       VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
      [phone, hash(phone, code), String(OTP_TTL_MIN)]
    );
    await sendSms(phone, code);
    res.json({ ok: true, expires_in: OTP_TTL_MIN * 60 });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

router.post('/verify-otp', async (req, res) => {
  try {
    const phone = normPhone(req.body && req.body.phone);
    const code = String((req.body && req.body.code) || '').trim();
    if (!/^\d{8}$/.test(phone) || !/^\d{6}$/.test(code)) {
      return res.status(400).json({ error: 'Code invalide' });
    }

    const { rows } = await pool.query(
      `SELECT id, code_hash, attempts FROM otp_codes
       WHERE phone = $1 AND used = false AND expires_at > now()
       ORDER BY id DESC LIMIT 1`,
      [phone]
    );
    const otp = rows[0];
    if (!otp) return res.status(400).json({ error: 'Code invalide ou expiré' });
    if (otp.attempts >= MAX_ATTEMPTS) {
      return res.status(429).json({ error: 'Trop d\'essais, demandez un nouveau code' });
    }

    const a = Buffer.from(hash(phone, code));
    const b = Buffer.from(otp.code_hash);
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      await pool.query('UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1', [otp.id]);
      return res.status(400).json({ error: 'Code incorrect' });
    }

    // usage unique (protege contre 2 requetes simultanees)
    const used = await pool.query(
      'UPDATE otp_codes SET used = true WHERE id = $1 AND used = false RETURNING id',
      [otp.id]
    );
    if (!used.rowCount) return res.status(400).json({ error: 'Code invalide ou expiré' });

    const { rows: u } = await pool.query(
      `INSERT INTO users (phone) VALUES ($1)
       ON CONFLICT (phone) DO UPDATE SET phone = EXCLUDED.phone
       RETURNING id, phone, name, address, lat, lng`,
      [phone]
    );
    const user = u[0];
    const token = jwt.sign(
      { sub: String(user.id), phone: user.phone, typ: 'user' },
      process.env.JWT_SECRET,
      { algorithm: 'HS256', expiresIn: '30d' }
    );
    res.json({ token, user });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

router.patch('/me', requireUser, async (req, res) => {
  try {
    const b = req.body || {};
    const sets = [];
    const vals = [];
    const add = (col, v) => {
      vals.push(v);
      sets.push(`${col} = $${vals.length}`);
    };

    if ('name' in b) {
      const name = String(b.name || '').trim().replace(/\s+/g, ' ');
      if (name.length < 3 || name.length > 100) {
        return res.status(400).json({ error: 'Nom invalide' });
      }
      add('name', name);
    }
    if ('address' in b) {
      const address = String(b.address || '').trim();
      if (address.length < 6 || address.length > 300) {
        return res.status(400).json({ error: 'Adresse invalide' });
      }
      add('address', address);
    }
    if ('lat' in b || 'lng' in b) {
      const lat = Number(b.lat);
      const lng = Number(b.lng);
      if (!Number.isFinite(lat) || !Number.isFinite(lng) ||
          Math.abs(lat) > 90 || Math.abs(lng) > 180) {
        return res.status(400).json({ error: 'Position invalide' });
      }
      if (distKm(ZONE_CENTER, { lat, lng }) > ZONE_KM) {
        return res.status(400).json({ error: 'Hors zone de livraison' });
      }
      add('lat', Math.round(lat * 1e6) / 1e6);
      add('lng', Math.round(lng * 1e6) / 1e6);
    }
    if (!sets.length) return res.status(400).json({ error: 'Rien à modifier' });

    vals.push(req.user.id);
    const { rows } = await pool.query(
      `UPDATE users SET ${sets.join(', ')} WHERE id = $${vals.length}
       RETURNING id, phone, name, address, lat, lng`,
      vals
    );
    if (!rows[0]) return res.status(404).json({ error: 'Utilisateur introuvable' });
    res.json(rows[0]);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

module.exports = router;