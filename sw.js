// Red primero (siempre la última versión); sin internet, lo guardado.
const FILES = ['./', 'src/main.js', 'src/game.js', 'src/mind.js', 'src/vox.js', 'src/phys.js', 'src/gfx.js', 'src/ui.js', 'src/audio.js', 'font/chakra-petch-latin-500-normal.woff2', 'font/chakra-petch-latin-700-normal.woff2', 'manifest.webmanifest', 'icon.png', 'vendor/three.min.js', 'vendor/OrbitControls.js'];
self.addEventListener('install', e => e.waitUntil(caches.open('v3').then(c => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n !== 'v3' && !n.startsWith('super-')).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request).then(r => { if (r.ok) { const c = r.clone(); e.waitUntil(caches.open('v3').then(k => k.put(e.request, c))); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || Response.error())));
});
