const { HttpError } = require('./errors');

function check(promo, subtotal) {
  if (!promo || !promo.active) throw new HttpError(400, 'Code promo invalide');
  if (promo.expires_at && new Date(promo.expires_at) <= new Date()) {
    throw new HttpError(400, 'Code promo expiré');
  }
  if (promo.max_uses != null && promo.used_count >= promo.max_uses) {
    throw new HttpError(400, 'Code promo épuisé');
  }
  if (subtotal < promo.min_subtotal_millimes) {
    throw new HttpError(
      400,
      `Commande minimum ${(promo.min_subtotal_millimes / 1000).toFixed(3)} TND pour ce code`
    );
  }
}

const discountOf = (percent, subtotal) => Math.floor((subtotal * percent) / 100);

// Apercu (panier): ne consomme rien
async function previewPromo(db, code, subtotal) {
  const { rows } = await db.query('SELECT * FROM promo_codes WHERE code = $1', [code]);
  check(rows[0], subtotal);
  return {
    code: rows[0].code,
    percent: rows[0].percent,
    discount: discountOf(rows[0].percent, subtotal),
  };
}

// Commande: verrouille la ligne, verifie, consomme (dans la transaction)
async function redeemPromo(client, code, subtotal) {
  const { rows } = await client.query(
    'SELECT * FROM promo_codes WHERE code = $1 FOR UPDATE',
    [code]
  );
  check(rows[0], subtotal);
  await client.query('UPDATE promo_codes SET used_count = used_count + 1 WHERE id = $1', [
    rows[0].id,
  ]);
  return discountOf(rows[0].percent, subtotal);
}

module.exports = { previewPromo, redeemPromo };