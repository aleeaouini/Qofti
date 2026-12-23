const jwt = require('jsonwebtoken');

function requireAdmin(req, res, next) {
  try {
    const t = (req.headers.authorization || '').replace('Bearer ', '');
    const p = jwt.verify(t, process.env.JWT_SECRET, { algorithms: ['HS256'] });
    if (p.role !== 'admin') throw new Error('not admin');
    next();
  } catch {
    res.status(401).json({ error: 'Non autorisé' });
  }
}

module.exports = { requireAdmin };