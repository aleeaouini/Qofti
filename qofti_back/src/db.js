require('dotenv').config();
const { Pool, types } = require('pg');

types.setTypeParser(1700, (v) => parseFloat(v)); // NUMERIC -> number

const pool = new Pool({ connectionString: process.env.DATABASE_URL });

module.exports = pool;