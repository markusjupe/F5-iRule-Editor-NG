// CORS proxy for the AI assistant of F5 iRule Editor NG.
//
// A browser page opened from a file may only call an LM Studio server that sends CORS
// headers. If CORS cannot be enabled there, run this proxy: it listens on 127.0.0.1,
// adds the CORS headers and forwards every request to the LM Studio server.
//
//   node tools/cors-proxy.js                                  (defaults below)
//   node tools/cors-proxy.js 8787 http://192.168.178.43:1234
//
// Then set the assistant's endpoint to http://localhost:8787/v1 (the API key is passed through).
// Requires Node.js 18 or newer. No packages to install.

const http = require('http');

const port = Number(process.argv[2] || 8787);
const target = new URL(process.argv[3] || 'http://192.168.178.43:1234');

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
  'Access-Control-Max-Age': '600'
};

http.createServer((req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, CORS);
    return res.end();
  }
  const headers = { ...req.headers, host: target.host };
  const up = http.request({
    protocol: target.protocol,
    hostname: target.hostname,
    port: target.port || (target.protocol === 'https:' ? 443 : 80),
    method: req.method,
    path: req.url,
    headers
  }, upRes => {
    // Drop the server's own CORS headers: a duplicate Access-Control-Allow-Origin makes the browser reject the response
    const passed = {};
    for (const [k, v] of Object.entries(upRes.headers)) {
      if (!k.startsWith('access-control-')) passed[k] = v;
    }
    res.writeHead(upRes.statusCode || 502, { ...passed, ...CORS });
    upRes.pipe(res);
  });
  up.on('error', err => {
    res.writeHead(502, { ...CORS, 'Content-Type': 'text/plain' });
    res.end('Proxy could not reach ' + target.origin + ': ' + err.message);
  });
  req.pipe(up);
}).listen(port, '127.0.0.1', () => {
  console.log('CORS proxy on http://localhost:' + port + ' -> ' + target.origin);
});
