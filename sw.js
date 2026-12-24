// Red primero (siempre la última versión); sin internet, lo guardado.
const FILES = ['./', 'main.js', 'sim.js', 'manifest.webmanifest', 'icon.png', 'vendor/three.min.js', 'vendor/OrbitControls.js'];
self.addEventListener('install', e => e.waitUntil(caches.open('v1').then(c => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request).then(r => { if (r.ok) { const c = r.clone(); e.waitUntil(caches.open('v1').then(k => k.put(e.request, c))); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || Response.error())));
});
