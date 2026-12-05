const CACHE_NAME = 'eapihs-portal-shell-v1';
const SHELL = [
  './', './index.html', './login.html', './register.html', './reset-password.html', './dashboard.html',
  './css/style.css', './css/portal-auth.css', './js/supabase-config.js', './js/auth.js', './js/club-faqs.js',
  './assets/school-logo.jpg', './manifest.webmanifest',
  'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2'
];
self.addEventListener('install', event => event.waitUntil(caches.open(CACHE_NAME).then(cache => Promise.all(SHELL.map(url => cache.add(url).catch(() => null)))).then(() => self.skipWaiting())));
self.addEventListener('activate', event => event.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE_NAME).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener('fetch', event => {
  const url = new URL(event.request.url);
  const isLocal = url.origin === self.location.origin;
  const isSupabaseLibrary = url.hostname === 'cdn.jsdelivr.net' && url.pathname.includes('/supabase-js/');
  if (event.request.method !== 'GET' || (!isLocal && !isSupabaseLibrary)) return;
  if (url.pathname.includes('/rest/v1/') || url.pathname.includes('/auth/v1/')) return;
  event.respondWith(fetch(event.request).then(response => {
    if (response && response.status === 200) { const copy = response.clone(); caches.open(CACHE_NAME).then(cache => cache.put(event.request, copy)); }
    return response;
  }).catch(() => caches.match(event.request).then(cached => cached || caches.match('./index.html'))));
});
