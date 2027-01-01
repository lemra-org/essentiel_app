// Lets the web app open without a network, now that Flutter no longer generates
// a service worker for that. The flutter_service_worker.js still in the build
// only removes the one that earlier versions installed.
'use strict';

const CACHE = 'essentiel-v1';
// How long to wait for a poor network before using the saved file
const PATIENCE = 4000;

self.addEventListener('install', () => self.skipWaiting());

// Only this app's caches: others may share the origin. The flutter-* ones are
// left by the service worker of earlier versions
function outdated(name) {
  return name !== CACHE && (name.startsWith('essentiel-')
    || ['flutter-app-cache', 'flutter-temp-cache', 'flutter-app-manifest'].includes(name));
}

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter(outdated).map((n) => caches.delete(n)));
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

// A browser that refuses to store anything, or has no room left, must still
// get what the server sends: failures of the cache are only logged
async function attempt(operation) {
  try {
    return await operation();
  } catch (error) {
    console.warn('Offline cache unavailable:', error);
    return undefined;
  }
}

// Asks the server whether the file changed, as the browser's own copy can be
// from the previous release. Other hosts only serve files that never change
function download(request) {
  const ours = new URL(request.url).origin === self.location.origin;
  return fetch(request, ours ? { cache: 'no-cache' } : {});
}

function networkFirst(event) {
  const { request } = event;
  const key = request.mode === 'navigate' ? './' : request;
  const cache = attempt(() => caches.open(CACHE));
  const saved = cache.then((c) => attempt(() => c?.match(key)));
  const network = download(request);
  // Must be registered at once: the event does not accept it later
  event.waitUntil(network.then((response) => {
    if (!worthSaving(request, response)) return undefined;
    // Cloned now, before the page starts reading the body
    const copy = response.clone();
    return cache.then((c) => attempt(() => c?.put(key, copy)));
  }).catch(() => {}));

  return saved.then((copy) => {
    if (!copy) return network;
    const slow = new Promise((resolve) => setTimeout(() => resolve(copy), PATIENCE));
    return Promise.race([
      // An error, or a page where a file was expected: the saved file is better
      network.then((response) => (worthSaving(request, response) ? response : copy), () => copy),
      slow,
    ]);
  });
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
    const cache = await attempt(() => caches.open(CACHE));
    if (!cache) return;
    await Promise.all(event.data.urls.filter(cacheable).map((url) => attempt(async () => {
      if (await cache.match(url)) return;
      const request = new Request(url);
      const response = await download(request);
      if (worthSaving(request, response)) await cache.put(url, response);
    })));
  })());
});
