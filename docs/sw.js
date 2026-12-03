// The old web version registered a service worker here; this one clears its cache and removes itself.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(
  caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('ccc-')).map(k => caches.delete(k))))
    .then(() => self.registration.unregister())));
