/* Macht das Spiel offline spielbar. Mit Internet kommt immer die neueste Version. */
const CACHE = "tamasnoopy";
const FILES = ["./", "manifest.webmanifest", "icon-192.png", "icon-512.png", "fonts/mochiy-pop-one.woff2", "fonts/rounded-500.woff2", "fonts/rounded-800.woff2"];

self.addEventListener("install", e => { self.skipWaiting(); e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES))); });
self.addEventListener("activate", e => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET" || !e.request.url.startsWith(self.registration.scope)) return;
  e.respondWith(
    fetch(e.request).then(r => {
      if (r.ok) { const copy = r.clone(); e.waitUntil(caches.open(CACHE).then(c => c.put(e.request, copy))); }
      return r;
    }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || Response.error()))
  );
});
