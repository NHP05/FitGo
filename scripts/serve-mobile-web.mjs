import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = path.resolve(__dirname, '..', 'mobile-app', 'build', 'web');
const PORT = Number(process.env.MOBILE_WEB_PORT || process.env.PORT || 3001);
const HOST = process.env.HOST || '127.0.0.1';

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
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
  '.wasm': 'application/wasm',
  '.task': 'application/octet-stream',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.map': 'application/json; charset=utf-8',
};

const NO_CACHE_FILES = new Set([
  'index.html',
  'main.dart.js',
  'main.dart.wasm',
  'flutter.js',
  'flutter_bootstrap.js',
  'flutter_service_worker.js',
  'manifest.json',
  'version.json',
  'pose_bridge.js',
]);

function sendFile(req, res, filePath, method) {
  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME_TYPES[ext] || 'application/octet-stream';
  const baseName = path.basename(filePath);
  const headers = {
    'Content-Type': contentType,
    'Accept-Ranges': 'bytes',
    'X-Content-Type-Options': 'nosniff',
  };

  if (NO_CACHE_FILES.has(baseName)) {
    headers['Cache-Control'] = 'no-store, no-cache, must-revalidate';
    headers['Pragma'] = 'no-cache';
    headers['Expires'] = '0';
  } else {
    headers['Cache-Control'] = 'public, max-age=3600';
  }

  fs.stat(filePath, (statErr, stats) => {
    if (statErr || !stats.isFile()) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not Found');
      return;
    }

    const totalSize = stats.size;
    const rangeHeader = req.headers.range;

    if (rangeHeader && /^bytes=\d*-\d*$/.test(rangeHeader)) {
      const [rawStart, rawEnd] = rangeHeader.replace(/^bytes=/, '').split('-');
      let start = rawStart === '' ? 0 : Number.parseInt(rawStart, 10);
      let end = rawEnd === '' ? totalSize - 1 : Number.parseInt(rawEnd, 10);

      if (rawStart === '' && rawEnd !== '') {
        const suffixLength = Number.parseInt(rawEnd, 10);
        start = Math.max(0, totalSize - suffixLength);
        end = totalSize - 1;
      }

      if (
        Number.isNaN(start) ||
        Number.isNaN(end) ||
        start < 0 ||
        start >= totalSize ||
        end < start
      ) {
        res.writeHead(416, { 'Content-Range': `bytes */${totalSize}` });
        res.end();
        return;
      }

      end = Math.min(end, totalSize - 1);
      const chunkSize = end - start + 1;
      res.writeHead(206, {
        ...headers,
        'Content-Range': `bytes ${start}-${end}/${totalSize}`,
        'Content-Length': chunkSize,
      });

      if (method === 'HEAD') {
        res.end();
        return;
      }

      const stream = fs.createReadStream(filePath, { start, end });
      stream.on('error', () => {
        if (!res.headersSent) {
          res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
        }
        res.end('Internal Server Error');
      });
      stream.pipe(res);
      return;
    }

    headers['Content-Length'] = totalSize;
    res.writeHead(200, headers);
    if (method === 'HEAD') {
      res.end();
      return;
    }

    const stream = fs.createReadStream(filePath);
    stream.on('error', () => {
      if (!res.headersSent) {
        res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
      }
      res.end('Internal Server Error');
    });
    stream.pipe(res);
  });
}

if (!fs.existsSync(path.join(ROOT_DIR, 'index.html'))) {
  console.error(
    `[FitGo Mobile Web] Missing build directory: ${ROOT_DIR}. Run "flutter build web --release" inside mobile-app/ first.`,
  );
  process.exit(1);
}

const server = http.createServer((req, res) => {
  const method = req.method || 'GET';
  if (method !== 'GET' && method !== 'HEAD') {
    res.writeHead(405, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Method Not Allowed');
    return;
  }

  let reqPathname = '/';
  try {
    const parsed = new URL(req.url || '/', `http://${HOST}:${PORT}`);
    reqPathname = decodeURIComponent(parsed.pathname);
  } catch {
    res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Bad Request');
    return;
  }

  const normalizedRel =
    reqPathname === '/' ? 'index.html' : reqPathname.replace(/^\/+/, '');
  const candidate = path.resolve(ROOT_DIR, normalizedRel);

  // Guard against directory traversal
  if (!candidate.startsWith(ROOT_DIR)) {
    res.writeHead(403, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Forbidden');
    return;
  }

  if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
    sendFile(req, res, candidate, method);
    return;
  }

  // SPA fallback only for extensionless client routes; missing static assets return real 404
  if (path.extname(normalizedRel) === '') {
    sendFile(req, res, path.join(ROOT_DIR, 'index.html'), method);
    return;
  }

  res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
  res.end(`Asset not found: ${reqPathname}`);
});

server.listen(PORT, () => {
  console.log(
    `[FitGo Mobile Web] Serving ${ROOT_DIR} at http://localhost:${PORT}`,
  );
});
