'use strict';
const http = require('node:http');

// Sample application. Replace with your own; keep GET /health.
const server = http.createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'text/plain' });
    return res.end('ok');
  }
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  res.end('Deployed automatically\n');
});

if (require.main === module) {
  server.listen(Number(process.env.PORT || 3000), '0.0.0.0');
  process.on('SIGTERM', () => server.close(() => process.exit(0)));
}

module.exports = server;
