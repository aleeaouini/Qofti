const router = require('express').Router();
const pool = require('../db');
const { requireUser } = require('../middleware/auth');


const { HttpError } = require('../errors');
const { redeemPromo } = require('../promo');
const FREE_DELIVERY_FROM = 25000; // millimes
const DELIVERY_FEE = 2000; // millimes
const SLOTS = ['morning', 'afternoon', 'evening'];


const { ZONE_CENTER, ZONE_KM, distKm } = require('../zone');




function parseBody(body) {
  const b = body || {};
  const name = String(b.name || '').trim().slice(0, 100);
  const phone = String(b.phone || '').replace(/\s|\+216/g, '');
  const addressId = Number(b.address_id);
  const note = String(b.note || '').trim().slice(0, 300);
  const slot = b.delivery_slot;
  const promo = b.promo_code ? String(b.promo_code).trim().toUpperCase() : null;


  if (!/^\d{8}$/.test(phone)) throw new HttpError(400, 'Numéro de téléphone invalide');
  if (!Number.isInteger(addressId) || addressId <= 0) throw new HttpError(400, 'Choisissez une adresse de livraison');
  if (!SLOTS.includes(slot)) throw new HttpError(400, 'Créneau invalide');


  if (!Array.isArray(b.items) || b.items.length === 0 || b.items.length > 50) {
    throw new HttpError(400, 'Panier invalide');
  }


  // fusionne les doublons: product_id -> quantite
  const qtyById = new Map();
  for (const it of b.items) {
    const id = Number(it.product_id);
    const q = Number(it.quantity);
    if (!Number.isInteger(id) || !Number.isFinite(q) || q <= 0 || q > 50) {
      throw new HttpError(400, 'Article invalide');
    }
    qtyById.set(id, Math.round(((qtyById.get(id) || 0) + q) * 100) / 100);
  }
  return { name, phone, addressId, note, slot, promo, qtyById };
}


router.post('/', requireUser, async (req, res) => {
  let data;
  try {
    data = parseBody(req.body);
  } catch (e) {
    return res.status(e.status || 400).json({ error: e.message });
  }


  const client = await pool.connect();
  try {
    await client.query('BEGIN');


    // 0. Adresse choisie: doit appartenir au client du token
    const userId = req.user.id;
    const { rows: [addr] } = await client.query(
      `SELECT address, lat::float8 AS lat, lng::float8 AS lng
         FROM addresses WHERE id = $1 AND user_id = $2`,
      [data.addressId, userId]
    );
    if (!addr) throw new HttpError(400, 'Adresse introuvable');
    if (distKm(ZONE_CENTER, addr) > ZONE_KM) {
      throw new HttpError(400, 'Hors zone de livraison');
    }


    // 1. Prix + stock lus dans la base. FOR UPDATE bloque les lignes:
    //    2 commandes simultanées ne peuvent pas vendre le même stock.
    const ids = [...data.qtyById.keys()];
    const { rows: products } = await client.query(
      `SELECT id, name, price_millimes, stock_kg FROM products
       WHERE id = ANY($1::int[]) AND in_stock = true
       ORDER BY id FOR UPDATE`,
      [ids]
    );
    if (products.length !== ids.length) {
      throw new HttpError(400, 'Un produit est indisponible');
    }
    for (const p of products) {
      const wanted = data.qtyById.get(p.id);
      if (wanted > p.stock_kg) {
        throw new HttpError(
          409,
          p.stock_kg > 0
            ? `Stock insuffisant pour ${p.name} (reste ${p.stock_kg} kg)`
            : `${p.name} est en rupture de stock`
        );
      }
    }


    // 2. Calcul des totaux
    const lines = products.map((p) => {
      const qty = data.qtyById.get(p.id);
      return {
        product_id: p.id,
        product_name: p.name,
        unit_price_millimes: p.price_millimes,
        quantity: qty,
        line_total: Math.round(p.price_millimes * qty),
      };
    });
    const subtotal = lines.reduce((s, l) => s + l.line_total, 0);
    const discount = data.promo
      ? await redeemPromo(client, data.promo, subtotal)
      : 0;
    const afterDiscount = subtotal - discount;
    const delivery = afterDiscount >= FREE_DELIVERY_FROM ? 0 : DELIVERY_FEE;
    const total = afterDiscount + delivery;


    // 3. Nom du client (l'adresse par defaut est geree par /addresses)
    await client.query(
      `UPDATE users SET name = COALESCE(NULLIF($2, ''), name) WHERE id = $1`,
      [userId, data.name]
    );


    // 4. Commande: on COPIE l'adresse, comme ca elle ne change plus si le client la modifie
    const { rows: o } = await client.query(
      `INSERT INTO orders
        (user_id, address, phone, delivery_slot, note,
         subtotal_millimes, discount_millimes, promo_code,
         delivery_fee_millimes, total_millimes, payment_method, lat, lng)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'cash', $11, $12)
       RETURNING id`,
      [userId, addr.address, data.phone, data.slot, data.note || null,
       subtotal, discount, data.promo, delivery, total, addr.lat, addr.lng]
    );
    const orderId = o[0].id;


    // 5. Lignes + decrement du stock
    for (const l of lines) {
      await client.query(
        `INSERT INTO order_items
          (order_id, product_id, product_name, unit_price_millimes, quantity)
         VALUES ($1, $2, $3, $4, $5)`,
        [orderId, l.product_id, l.product_name, l.unit_price_millimes, l.quantity]
      );
      await client.query(
        'UPDATE products SET stock_kg = stock_kg - $1 WHERE id = $2',
        [l.quantity, l.product_id]
      );
    }


    await client.query('COMMIT');
    res.status(201).json({
      order_id: orderId,
      subtotal_millimes: subtotal,
      discount_millimes: discount,
      delivery_fee_millimes: delivery,
      total_millimes: total,
    });
  } catch (e) {
    await client.query('ROLLBACK');
    if (e instanceof HttpError) return res.status(e.status).json({ error: e.message });
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  } finally {
    client.release();
  }
});


// Commandes du client connecte (user_id vient du token)
router.get('/mine', requireUser, async (req, res) => {
  try {
    const { rows } = await pool.query(
      `SELECT o.id, o.status, o.delivery_slot, o.address, o.note,
              o.subtotal_millimes, o.discount_millimes, o.promo_code,
              o.delivery_fee_millimes, o.total_millimes, o.created_at,
              (SELECT r.rating FROM reviews r WHERE r.order_id = o.id) AS rating,
              (SELECT r.comment FROM reviews r WHERE r.order_id = o.id) AS review_comment,
              (SELECT json_agg(json_build_object(
                        'name', i.product_name,
                        'qty', i.quantity,
                        'price', i.unit_price_millimes) ORDER BY i.id)
                 FROM order_items i WHERE i.order_id = o.id) AS items
       FROM orders o
       WHERE o.user_id = $1
       ORDER BY o.id DESC
       LIMIT 50`,
      [req.user.id]
    );
    res.json(rows);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});


// Avis sur une commande livrée (un seul avis par commande)
router.post('/:id/review', requireUser, async (req, res) => {
  const id = Number(req.params.id);
  const rating = Number(req.body && req.body.rating);
  const comment = String((req.body && req.body.comment) || '').trim().slice(0, 500);


  if (!Number.isInteger(id) || !Number.isInteger(rating) || rating < 1 || rating > 5) {
    return res.status(400).json({ error: 'Note invalide (1 à 5)' });
  }
  try {
    const { rows } = await pool.query(
      'SELECT status FROM orders WHERE id = $1 AND user_id = $2',
      [id, req.user.id]
    );
    if (!rows.length) return res.status(404).json({ error: 'Commande introuvable' });
    if (rows[0].status !== 'delivered') {
      return res.status(400).json({ error: 'Vous pourrez noter après la livraison' });
    }
    await pool.query(
      'INSERT INTO reviews (order_id, user_id, rating, comment) VALUES ($1, $2, $3, $4)',
      [id, req.user.id, rating, comment || null]
    );
    res.status(201).json({ ok: true });
  } catch (e) {
    if (e.code === '23505') {
      return res.status(409).json({ error: 'Vous avez déjà noté cette commande' });
    }
    console.error(e);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});
module.exports = router;


