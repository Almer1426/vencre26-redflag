'use strict';
/* Service worker RedFlag.
   Game-nya satu file HTML mandiri (art, suara, font sudah di dalam), jadi cukup simpan
   app shell di cache saat install: app terpasang langsung jalan, juga tanpa internet.

   CACHE_VERSION diisi otomatis oleh build_pwa.py dari hash isi semua file di bawah.
   Begitu ada file yang berubah, sw.js ikut berubah -> browser memasang SW baru,
   cache lama dibuang, dan versi baru dipakai saat app dibuka berikutnya. */

const CACHE_VERSION = 'redflag-e9f2efed678b';
const CACHE_PREFIX = 'redflag-';
const SHELL_URL = './';
const PRECACHE_URLS = [
  SHELL_URL,
  'manifest.webmanifest',
  'icons/icon-192.png',
  'icons/icon-512.png',
  'icons/icon-maskable-512.png',
  'icons/apple-touch-icon.png',
];

self.addEventListener('install', (event) => {
  event.waitUntil(precache());
});

self.addEventListener('activate', (event) => {
  event.waitUntil(dropOldCaches());
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;
  event.respondWith(respond(request));
});

async function precache() {
  const cache = await caches.open(CACHE_VERSION);
  // cache: 'reload' melewati HTTP cache, supaya versi baru tidak ikut menyimpan file lama.
  await cache.addAll(PRECACHE_URLS.map((url) => new Request(url, { cache: 'reload' })));
  // Aman langsung aktif: halaman tidak memuat file lain secara lazy yang bisa bentrok versi.
  await self.skipWaiting();
}

async function dropOldCaches() {
  const keys = await caches.keys();
  const stale = keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_VERSION);
  await Promise.all(stale.map((key) => caches.delete(key)));
  await self.clients.claim();
}

async function respond(request) {
  const cache = await caches.open(CACHE_VERSION);
  // Semua navigasi (./, ./index.html, start_url dengan query) dilayani app shell yang sama.
  const cached = request.mode === 'navigate'
    ? await cache.match(SHELL_URL)
    : await cache.match(request);
  return cached || fetch(request);
}
