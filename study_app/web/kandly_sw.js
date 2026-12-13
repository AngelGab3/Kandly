const CACHE_NAME = 'kandly-shell-v2';
const SHELL_ASSETS = [
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
  './sqlite3.wasm',
  './drift_worker.js',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(SHELL_ASSETS)).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(
        keys.filter((k) => k !== CACHE_NAME && k !== 'kandly-graphics-v1').map((k) => caches.delete(k)),
      ),
    ).then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  // Never cache live API/sync mutations or due endpoints
  if (
    url.pathname.startsWith('/cards') ||
    url.pathname.startsWith('/metrics') ||
    url.pathname.startsWith('/health') ||
    url.pathname.startsWith('/functions/')
  ) {
    return;
  }

  // Navigation & shell assets: network-first with cache fallback
  event.respondWith(
    fetch(req)
      .then((resp) => {
        if (resp && resp.status === 200) {
          const clone = resp.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(req, clone));
        }
        return resp;
      })
      .catch(() => caches.match(req)),
  );
});
