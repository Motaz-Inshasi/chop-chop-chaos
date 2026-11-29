// Builds the game from src/:
//   chop-chop-chaos.html  - one self-contained file (open it straight from disk)
//   docs/                 - the installable web app (PWA) that GitHub Pages serves
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { createHash } from 'node:crypto';

const here = p => new URL(p, import.meta.url);
const src = f => readFileSync(here('./src/' + f), 'utf8').replace(/^﻿/, '');
const js = ['util.js', 'audio.js', 'world.js', 'art.js', 'qr.js', 'net.js', 'game.js', 'coop.js'].map(src).join('\n');
const html = src('shell.html').replace('<!--SCRIPTS-->', () => '<script>\n' + js + '\n</script>');
writeFileSync(here('./chop-chop-chaos.html'), html);
console.log('built chop-chop-chaos.html', (html.length / 1024).toFixed(1) + ' KB');

// ---- PWA build ----
const version = createHash('sha256').update(html).digest('hex').slice(0, 10);
const headTags = [
  '<meta name="theme-color" content="#1d1420">',
  '<meta name="mobile-web-app-capable" content="yes">',
  '<meta name="apple-mobile-web-app-capable" content="yes">',
  '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">',
  '<meta name="apple-mobile-web-app-title" content="Chop Chaos">',
  '<meta name="description" content="A chef vs. angry vegetables roguelike shooter.">',
  '<link rel="manifest" href="manifest.webmanifest">',
  '<link rel="icon" type="image/png" sizes="192x192" href="icons/icon-192.png">',
  '<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">',
].join('\n');
const swRegister = `<script>
if ('serviceWorker' in navigator) window.addEventListener('load', () => navigator.serviceWorker.register('sw.js').catch(() => {}));
</script>`;
if (!html.includes('<meta name="theme-color" content="#1d1420">')) throw new Error('shell.html theme-color meta not found');
const page = '<!doctype html>\n<html lang="en">\n'
  + html.replace('<meta name="theme-color" content="#1d1420">', () => headTags)
  + '\n' + swRegister + '\n</html>\n';

const manifest = {
  name: 'Chop Chop Chaos',
  short_name: 'Chop Chaos',
  description: 'A chef vs. angry vegetables roguelike shooter.',
  id: './',
  start_url: './',
  scope: './',
  display: 'fullscreen',
  display_override: ['fullscreen', 'standalone'],
  orientation: 'landscape',
  background_color: '#1d1420',
  theme_color: '#1d1420',
  categories: ['games'],
  icons: [
    { src: 'icons/icon-192.png', sizes: '192x192', type: 'image/png', purpose: 'any' },
    { src: 'icons/icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'any' },
    { src: 'icons/maskable-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
  ],
};

// Service worker: the page is fetched network-first (a new build shows up on the next launch when online),
// everything else comes from the cache, and Google Fonts are kept for offline play.
const sw = `// Chop Chop Chaos service worker - build ${version}
const CACHE = 'ccc-${version}';
const CORE = ['./', 'index.html', 'manifest.webmanifest', 'icons/icon-192.png', 'icons/icon-512.png', 'icons/maskable-512.png', 'icons/apple-touch-icon.png'];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(CORE)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('ccc-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (req.mode === 'navigate') {
    // always ask the server (GitHub Pages lets browsers reuse a page for 10 minutes otherwise)
    e.respondWith(fetch(req.url, { cache: 'no-cache', credentials: 'same-origin' }).then(res => {
      const copy = res.clone(); caches.open(CACHE).then(c => c.put('index.html', copy));
      return res;
    }).catch(() => caches.match('index.html')));
    return;
  }
  if (url.hostname === 'fonts.googleapis.com' || url.hostname === 'fonts.gstatic.com') {
    e.respondWith(caches.open('ccc-fonts').then(c => c.match(req).then(hit => {
      const net = fetch(req).then(res => { c.put(req, res.clone()); return res; }).catch(() => hit);
      return hit || net;
    })));
    return;
  }
  if (url.origin === self.location.origin) {
    e.respondWith(caches.match(req, { ignoreSearch: true }).then(hit => hit || fetch(req)));
  }
});
`;

mkdirSync(here('./docs/icons/'), { recursive: true });
writeFileSync(here('./docs/index.html'), page);
writeFileSync(here('./docs/manifest.webmanifest'), JSON.stringify(manifest, null, 2) + '\n');
writeFileSync(here('./docs/sw.js'), sw);
writeFileSync(here('./docs/.nojekyll'), '');
console.log('built docs/ (PWA) version', version);
