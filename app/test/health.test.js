const test = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');

const app = require('../src/app');

test('GET / returns service metadata', async () => {
  const response = await request(app).get('/');

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.service, 'web');
  assert.equal(response.body.version, '1.0.0');
});
