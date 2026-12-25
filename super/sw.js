// Red primero, siempre preguntando si hay versión nueva: así no se mezclan archivos de dos versiones; sin internet, lo guardado.
const C = 'super-2', FILES = ['./', 'src/main.js', 'src/sim.js', 'src/data.js', 'src/geo.js', 'src/gfx.js', 'src/mundo.js', 'src/gente.js', 'src/ui.js', 'src/audio.js', 'font/lexend-latin-500-normal.woff2', 'font/lexend-latin-700-normal.woff2', 'font/staatliches-latin-400-normal.woff2', 'font/rubik-dirt-latin-400-normal.woff2', 'manifest.webmanifest', 'icon.png', '../vendor/three.min.js'];
self.addEventListener('install', e => e.waitUntil(caches.open(C).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith('super-') && n !== C).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request.url, { cache: 'no-cache' }).then(r => { if (r.ok) { const c = r.clone(); e.waitUntil(caches.open(C).then(k => k.put(e.request, c))); } return r; }).catch(() => caches.open(C).then(k => k.match(e.request, { ignoreSearch: true })).then(r => r || Response.error())));
});
