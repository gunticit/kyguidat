#!/usr/bin/env node
/**
 * Local dev CORS proxy for testing Kho Đất Flutter Web over Wi-Fi on real phones.
 * - Forwards `/api/*` to `https://backend.khodat.com/api/*` with permissive local CORS headers.
 * - Serves a scannable QR code page at `http://localhost:8098/qr` so you can scan with iPhone/Android camera.
 * Zero external dependencies — uses Node.js built-in http/https only.
 */
import http from 'node:http';
import https from 'node:https';

const PORT = Number(process.env.PROXY_PORT || 8098);
const WEB_PORT = Number(process.env.WEB_PORT || 8099);
const LAN_IP = process.env.LAN_IP || '127.0.0.1';
const TARGET_HOST = process.env.TARGET_HOST || 'backend.khodat.com';

const appUrl = `http://${LAN_IP}:${WEB_PORT}`;

const server = http.createServer((req, res) => {
  // Always attach permissive CORS headers for local Wi-Fi browser preview
  res.setHeader('Access-Control-Allow-Origin', req.headers.origin || '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS');
  res.setHeader(
    'Access-Control-Allow-Headers',
    req.headers['access-control-request-headers'] ||
      'Content-Type, Authorization, Accept, Cache-Control, X-Requested-With',
  );
  res.setHeader('Access-Control-Allow-Credentials', 'true');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  // QR helper page for scanning from iPhone / Android camera (Expo-like experience)
  if (req.url === '/' || req.url === '/qr') {
    const qrImg = `https://api.qrserver.com/v1/create-qr-code/?size=260x260&data=${encodeURIComponent(appUrl)}`;
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(`<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Quét QR test Kho Đất trên điện thoại</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background:#F8FAFC; color:#0F172A; display:flex; align-items:center; justify-content:center; min-height:100vh; margin:0; }
    .card { background:#fff; border:1px solid #E2E8F0; border-radius:20px; padding:32px; max-width:380px; text-align:center; box-shadow:0 8px 24px rgba(15,23,42,.06); }
    h1 { font-size:20px; margin:0 0 8px; color:#059669; }
    p { font-size:14px; color:#475569; line-height:1.5; margin:0 0 20px; }
    img { border-radius:12px; border:1px solid #E2E8F0; padding:10px; background:#fff; }
    .url { margin-top:16px; padding:10px 14px; background:#ECFDF5; color:#047857; border-radius:10px; font-weight:700; font-size:14px; word-break:break-all; }
    a { color:#047857; text-decoration:none; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Kho Đất — Mobile Wi-Fi Preview</h1>
    <p>Mở Camera trên iPhone hoặc Android (cùng mạng Wi-Fi với máy Mac) và quét mã QR bên dưới:</p>
    <img src="${qrImg}" width="260" height="260" alt="QR Code" />
    <div class="url"><a href="${appUrl}" target="_blank">${appUrl}</a></div>
  </div>
</body>
</html>`);
    return;
  }

  // Forward API requests to live production backend.khodat.com
  const proxyHeaders = { ...req.headers, host: TARGET_HOST };
  delete proxyHeaders.origin;
  delete proxyHeaders.referer;

  const proxyReq = https.request(
    {
      hostname: TARGET_HOST,
      port: 443,
      path: req.url,
      method: req.method,
      headers: proxyHeaders,
    },
    (proxyRes) => {
      const responseHeaders = { ...proxyRes.headers };
      // Override upstream CORS headers so phone browser on LAN IP is allowed
      responseHeaders['access-control-allow-origin'] = req.headers.origin || '*';
      responseHeaders['access-control-allow-credentials'] = 'true';
      res.writeHead(proxyRes.statusCode || 502, responseHeaders);
      proxyRes.pipe(res);
    },
  );

  proxyReq.on('error', (err) => {
    res.writeHead(502, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ success: false, message: `Proxy error: ${err.message}` }));
  });

  req.pipe(proxyReq);
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`✅ Local CORS API proxy: http://${LAN_IP}:${PORT}/api -> https://${TARGET_HOST}/api`);
  console.log(`📱 Mở trang quét mã QR trên Mac: http://localhost:${PORT}/qr`);
});
