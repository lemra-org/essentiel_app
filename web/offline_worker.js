// Lets the web app open without a network, now that Flutter no longer generates
// a service worker for that. The flutter_service_worker.js still in the build
// only removes the one that earlier versions installed.
'use strict';

const CACHE = 'essentiel-v1';
// How long to wait for a poor network before using the saved file
const PATIENCE = 4000;

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter((n) => n !== CACHE).map((n) => caches.delete(n)));
    await self.clients.claim();
  })());
});

// The app saves the card list itself, so the API is never cached here
function cacheable(url) {
  const { origin, pathname, hostname } = new URL(url);
  if (hostname === 'fonts.gstatic.com') return true;
  return origin === self.location.origin
    && !pathname.startsWith('/api/') && pathname !== '/healthz';
}

// Never replace a good file with an error page, including one sent as a success
function worthSaving(request, response) {
  if (!response.ok || response.status !== 200) return false;
  const isPage = (response.headers.get('content-type') || '').includes('text/html');
  const path = new URL(request.url).pathname;
  return !isPage || request.mode === 'navigate' || path.endsWith('/') || path.endsWith('.html');
}

async function networkFirst(event) {
  const { request } = event;
  const cache = await caches.open(CACHE);
  const key = request.mode === 'navigate' ? './' : request;
  const saved = await cache.match(key);
  const network = fetch(request).then(async (response) => {
    if (worthSaving(request, response)) await cache.put(key, response.clone());
    return response;
  });
  if (!saved) return network;
  event.waitUntil(network.catch(() => {}));
  const slow = new Promise((resolve) => setTimeout(() => resolve(saved), PATIENCE));
  return Promise.race([
    network.then((response) => (response.ok ? response : saved), () => saved),
    slow,
  ]);
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET' || !cacheable(request.url)) return;
  event.respondWith(networkFirst(event));
});

// The page lists what it loaded before this worker was there to see it
self.addEventListener('message', (event) => {
  if (!event.data || event.data.type !== 'keep') return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await Promise.all(event.data.urls.filter(cacheable).map(async (url) => {
      if (await cache.match(url)) return;
      const request = new Request(url);
      const response = await fetch(request).catch(() => null);
      if (response && worthSaving(request, response)) await cache.put(url, response);
    }));
  })());
});
