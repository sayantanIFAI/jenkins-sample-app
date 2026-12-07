'use strict';
const test = require('node:test');
const assert = require('node:assert');
const server = require('../server');

test('health endpoint answers ok', async () => {
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  try {
    const res = await fetch(`http://127.0.0.1:${server.address().port}/health`);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(await res.text(), 'ok');
  } finally {
    server.closeAllConnections();
    server.close();
  }
});
