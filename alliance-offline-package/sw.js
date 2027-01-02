'use strict';
const CACHE_NAME = 'alliance-travel-offline-v3';
const CORE_FILES = ['index.html', 'manifest.webmanifest', 'icon.svg', 'apple-touch-icon.png'];
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    const urls = CORE_FILES.map(file => new URL(file, self.registration.scope).toString());
    await cache.addAll(urls);
    await self.skipWaiting();
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(key => key.startsWith('alliance-travel-') && key !== CACHE_NAME).map(key => caches.delete(key)));
    await self.clients.claim();
  })());
});
self.addEventListener('message', event => {
  if (!event.data || event.data.type !== 'CACHE_URLS' || !Array.isArray(event.data.urls)) return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    const urls = event.data.urls.filter(value => {
      try { return new URL(value, self.location.href).origin === self.location.origin; } catch (_) { return false; }
    });
    let cached = 0;
    let failed = 0;
    await Promise.all(urls.map(async value => {
      try {
        const response = await fetch(value, { cache: 'reload' });
        if (!response.ok) throw new Error('HTTP ' + response.status);
        await cache.put(value, response);
        cached++;
      } catch (_) { failed++; }
    }));
    const port = event.ports && event.ports[0];
    if (port) port.postMessage({ type: 'CACHE_RESULT', cached, failed, total: urls.length });
  })());
});
self.addEventListener('fetch', event => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;
  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response && response.ok) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put(new URL('index.html', self.registration.scope).toString(), response.clone());
        }
        return response;
      } catch (_) {
        return (await caches.match(new URL('index.html', self.registration.scope).toString())) || Response.error();
      }
    })());
    return;
  }
  event.respondWith((async () => {
    const cached = await caches.match(request);
    if (cached) return cached;
    try {
      const response = await fetch(request);
      if (response && response.ok) {
        const cache = await caches.open(CACHE_NAME);
        await cache.put(request, response.clone());
      }
      return response;
    } catch (_) { return Response.error(); }
  })());
});
