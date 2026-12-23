require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const app = express();
app.use(cors());
app.use(express.json());


app.get('/', (req, res) => res.json({ app: 'Qofti API', status: 'ok' }));
app.use('/categories', require('./routes/categories'));
app.use('/products', require('./routes/products'));
app.use('/orders', require('./routes/orders'));
app.use('/promo', require('./routes/promo'));
app.use('/api/admin/promos', require('./routes/adminPromos'));
app.use('/api/admin', require('./routes/admin'));
app.use('/auth', require('./routes/auth'));
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));
app.use('/addresses', require('./routes/addresses'));

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`API sur http://localhost:${port}`));