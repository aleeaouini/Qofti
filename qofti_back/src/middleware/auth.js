const jwt = require('jsonwebtoken');

// Token client: { sub, phone, typ: 'user' }
function requireUser(req, res, next) {
  try {
    const t = (req.headers.authorization || '').replace('Bearer ', '');
    const p = jwt.verify(t, process.env.JWT_SECRET, { algorithms: ['HS256'] });
    if (p.typ !== 'user') throw new Error('bad token');
    req.user = { id: Number(p.sub), phone: p.phone };
    next();
  } catch {
    res.status(401).json({ error: 'Connexion requise' });
  }
}

module.exports = { requireUser };