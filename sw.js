/* Macht das Spiel offline spielbar. Mit Internet kommt immer die neueste Version. */
const CACHE = "tamasnoopy-4";
const FILES = ["./", "leaderboard.js", "manifest.webmanifest", "icon-192.png", "icon-512.png", "mochiy-pop-one.woff2", "rounded-500.woff2", "rounded-800.woff2"];

/* Fehlt eine Datei, läuft der Rest trotzdem offline */
self.addEventListener("install", e => { self.skipWaiting(); e.waitUntil(caches.open(CACHE).then(c => Promise.allSettled(FILES.map(f => c.add(f))))); });
self.addEventListener("activate", e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith("tamasnoopy") && n !== CACHE).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET" || !e.request.url.startsWith(self.registration.scope)) return;
  e.respondWith(
    fetch(e.request).then(r => {
      if (r.ok) { const copy = r.clone(); e.waitUntil(caches.open(CACHE).then(c => c.put(e.request, copy))); }
      return r;
    }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || Response.error()))
  );
});
