import http from 'node:http';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const port = Number(process.env.PORT || 8080);
const host = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';

const FIREBASE_CONFIG = JSON.parse(
  await fs.readFile(path.join(__dirname, 'firebase-applet-config.json'), 'utf8'),
);

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
};

async function serveFile(res, relativePath) {
  const safePath = path.normalize(relativePath).replace(/^(\.\.(\/|\\|$))+/, '');
  const fullPath = path.join(__dirname, 'public', safePath);
  const ext = path.extname(fullPath);
  const contentType = MIME_TYPES[ext] || 'application/octet-stream';
  const content = await fs.readFile(fullPath);
  res.writeHead(200, {
    'Content-Type': contentType,
    'Cache-Control':
      ext === '.jpg' || ext === '.png' ? 'public, max-age=86400' : 'no-cache',
  });
  res.end(content);
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);

    if (url.pathname === '/healthz') {
      res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ status: 'ok', service: 'sakinah-sholat' }));
      return;
    }

    if (url.pathname === '/firebase-config.json') {
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-cache',
      });
      res.end(JSON.stringify(FIREBASE_CONFIG));
      return;
    }

    if (url.pathname === '/mobile-auth' || url.pathname === '/ios-auth') {
      await serveFile(res, 'mobile-auth.html');
      return;
    }

    if (url.pathname === '/' || url.pathname === '/index.html') {
      await serveFile(res, 'index.html');
      return;
    }

    if (
      url.pathname === '/quran-data.js' ||
      url.pathname === '/app.js' ||
      url.pathname === '/styles.css' ||
      url.pathname === '/makkah-live.jpg' ||
      url.pathname === '/sakinah-logo.png'
    ) {
      await serveFile(res, url.pathname.slice(1));
      return;
    }

    res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Not found');
  } catch (err) {
    console.error('[sakinah-web]', err);
    res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Internal server error');
  }
});

server.listen(port, host, () => {
  console.log(`Sakinah Web Companion listening at http://localhost:${port}`);
});
