# RedFlag — versi PWA (install sebagai app)

Game web RedFlag yang dibungkus jadi Progressive Web App: bisa di-install ke HP (ikon di
home screen, buka layar penuh dan landscape, jalan offline). Isi game tidak diubah; sumbernya
tetap `correspondence/inbox/redflag_web/index.html`.

## Struktur

- `public/` — folder yang di-deploy.
  - `index.html` — hasil build: game asli + tag PWA. Jangan edit manual.
  - `manifest.webmanifest` — nama app, ikon, `display: fullscreen`, `orientation: landscape`.
  - `sw.js` — service worker untuk cache offline. `CACHE_VERSION` diisi otomatis oleh build.
  - `icons/` — ikon PNG (192, 512, maskable 512, apple-touch 180).
- `build_pwa.py` — membuat ulang `public/index.html` dan versi cache.
- `icon-src/` — SVG sumber ikon.

Yang ditambahkan build ke `index.html`: link manifest dan ikon, meta app mobile (Android dan
iOS), override CSS kecil (`margin: 0`, padding atas/bawah ikut safe-area supaya stage tidak
tertutup home indicator), dan registrasi service worker.

## Build ulang (saat ada versi game baru)

```
python build_pwa.py                        # sumber default: index.html di inbox
python build_pwa.py path\ke\index.html     # sumber lain, mis. versi baru dari rekan
```

Lalu deploy ulang isi `public/`. App yang sudah terpasang mengunduh versi baru di background
saat dibuka, dan versi baru tampil di pembukaan berikutnya.

## Tes lokal

```
python -m http.server 8000 --directory public
```

Buka http://localhost:8000 di Chrome/Edge desktop; tombol install muncul di address bar.
Service worker hanya jalan di HTTPS atau `localhost`, jadi untuk tes di HP pakai URL hasil
deploy, bukan `http://<ip-laptop>:8000`.

## Deploy (wajib HTTPS)

Upload isi folder `public/` ke static hosting HTTPS, misalnya Netlify Drop
(app.netlify.com/drop), GitHub Pages, Cloudflare Pages, atau Vercel
(`vercel deploy public --prod`). itch.io tidak cocok: game dijalankan di dalam iframe, jadi
tidak bisa di-install sebagai app.

## Install di HP

- Android (Chrome, Edge, Samsung Internet): buka URL-nya, menu ⋮ → **Instal aplikasi** atau
  **Tambahkan ke layar utama**.
- iPhone/iPad (Safari): buka URL-nya, tombol **Bagikan** → **Tambah ke Layar Utama**.

Buka app-nya sekali saat online supaya tersimpan; setelah itu bisa dimainkan offline.

## Ganti ikon

Edit SVG di `icon-src/` (`icon.svg` untuk ikon biasa, `icon-maskable.svg` untuk maskable dan
apple-touch; isi penting harus di dalam lingkaran radius 40% dari tengah), render ulang ke PNG
dengan ukuran di atas, lalu jalankan `python build_pwa.py` lagi supaya versi cache ikut berubah.
Contoh render dengan Chrome headless:

```
chrome --headless --screenshot=public\icons\icon-512.png --window-size=512,512 --default-background-color=00000000 --hide-scrollbars file:///C:/path/ke/icon-src/icon.svg
```
