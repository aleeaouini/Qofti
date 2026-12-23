const router = require('express').Router();
const pool = require('../db');

router.get('/', async (req, res) => {
  try {
    const { category_id } = req.query;
    const { rows } = category_id
      ? await pool.query(
          'SELECT * FROM products WHERE category_id = $1 AND in_stock = true AND stock_kg > 0 ORDER BY name',
          [category_id]
        )
      : await pool.query('SELECT * FROM products WHERE in_stock = true AND stock_kg > 0 ORDER BY name');
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

router.get('/:id', async (req, res) => {
  try {
    const { rows } = await pool.query('SELECT * FROM products WHERE id = $1', [req.params.id]);
    if (!rows.length) return res.status(404).json({ error: 'Produit introuvable' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

module.exports = router;