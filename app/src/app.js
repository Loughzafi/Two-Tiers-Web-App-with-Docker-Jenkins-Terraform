const express = require('express');
const pool = require('./db');

const app = express();

app.get('/', (_req, res) => {
  res.json({
    message: '2-tier web app is running',
    service: 'web',
    version: '1.0.0'
  });
});

app.get('/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    return res.status(200).json({ status: 'ok', database: 'connected' });
  } catch (error) {
    return res.status(503).json({
      status: 'error',
      database: 'disconnected',
      error: error.message
    });
  }
});

app.get('/users', async (_req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, name, email, created_at FROM users ORDER BY id ASC'
    );
    return res.status(200).json({ count: rows.length, data: rows });
  } catch (error) {
    return res.status(500).json({ error: 'Failed to load users' });
  }
});

module.exports = app;
