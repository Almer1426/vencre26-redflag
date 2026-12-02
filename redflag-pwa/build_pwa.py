"""Bangun versi PWA (bisa di-install sebagai app di HP) dari game web RedFlag.

Game aslinya satu file index.html mandiri hasil build rekan
(correspondence/inbox/redflag_web/). File itu tidak diubah: script ini menyalinnya
ke public/index.html lalu menambahkan tag manifest/ikon/meta app mobile di <head>,
override CSS safe-area untuk mode layar penuh, dan registrasi service worker.
Setelah itu CACHE_VERSION di public/sw.js diperbarui dari hash isi file, supaya app
yang sudah terpasang ikut ter-update begitu ada versi baru yang di-deploy.

Pemakaian:
    python build_pwa.py                      # sumber default: index.html di inbox
    python build_pwa.py path/ke/index.html   # sumber lain, mis. versi baru dari rekan
"""
from __future__ import annotations

import argparse
import hashlib
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
PUBLIC = HERE / "public"
DEFAULT_SOURCE = HERE.parent / "correspondence" / "inbox" / "redflag_web" / "index.html"

HEAD_TAGS = """\
<!-- PWA: ditambahkan oleh redflag-pwa/build_pwa.py supaya game bisa di-install sebagai app -->
<meta name="description" content="Mini-game keselamatan anak. Kenali tanda bahaya, pulang dengan aman.">
<meta name="theme-color" content="#1A222D">
<link rel="manifest" href="manifest.webmanifest">
<link rel="icon" type="image/png" sizes="192x192" href="icons/icon-192.png">
<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="RedFlag">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<style>
/* Sebagai app layar penuh (viewport-fit=cover), status bar dan home indicator menimpa
   tepi atas/bawah. Jaga jaraknya seperti kiri/kanan; di browser biasa tetap 10px.
   margin 0: margin bawaan body (8px) mendorong stage 8px keluar dari bawah layar. */
body {
  margin: 0;
  padding-top: max(10px, env(safe-area-inset-top, 0px));
  padding-bottom: max(10px, env(safe-area-inset-bottom, 0px));
}
</style>
"""

SW_REGISTRATION = """\
<script>
// PWA: service worker menyimpan game di cache supaya app terpasang bisa jalan offline.
if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('sw.js').catch((err) => {
      console.warn('RedFlag: service worker gagal didaftarkan; game tetap jalan, tanpa mode offline.', err);
    });
  });
}
</script>
"""

CACHE_VERSION_RE = re.compile(r"const CACHE_VERSION = '[^']*';")
PRECACHE_LIST_RE = re.compile(r"const PRECACHE_URLS = \[(.*?)\];", re.S)


class BuildError(Exception):
    """Input atau output build tidak sesuai harapan; pesannya menyebut apa yang perlu dicek."""


def main(argv: list[str] | None = None) -> int:
    """Jalankan build dari command line. Mengembalikan exit code (0 = sukses)."""
    parser = argparse.ArgumentParser(description="Bangun versi PWA game RedFlag ke folder public/.")
    parser.add_argument("source", nargs="?", type=pathlib.Path, default=DEFAULT_SOURCE,
                        help=f"index.html game asli (default: {DEFAULT_SOURCE})")
    args = parser.parse_args(argv)
    try:
        html = add_pwa_tags(read_game_html(args.source))
        out = PUBLIC / "index.html"
        out.write_bytes(html.encode("utf-8"))
        version = stamp_cache_version(PUBLIC / "sw.js")
    except BuildError as e:
        print(f"Build gagal: {e}", file=sys.stderr)
        return 1
    print(f"Sumber : {args.source.resolve()}")
    print(f"Output : {out} ({out.stat().st_size / 1e6:.2f} MB)")
    print(f"Cache  : {version}")
    return 0


def read_game_html(path: pathlib.Path) -> str:
    """Baca index.html game asli dan pastikan belum pernah diberi tag PWA.

    Raises:
        BuildError: file tidak bisa dibaca, bukan UTF-8, atau sudah berisi tag PWA.
    """
    try:
        html = path.read_bytes().decode("utf-8")
    except (OSError, UnicodeDecodeError) as e:
        raise BuildError(f"tidak bisa membaca {path}: {e}") from e
    if 'rel="manifest"' in html or "serviceWorker" in html:
        raise BuildError(f"{path} sudah berisi tag PWA; pakai index.html asli dari game.")
    return html


def add_pwa_tags(html: str) -> str:
    """Sisipkan tag PWA sebelum </head> dan registrasi service worker sebelum </body>."""
    html = _insert_before(html, "</head>", HEAD_TAGS)
    return _insert_before(html, "</body>", SW_REGISTRATION)


def stamp_cache_version(sw_path: pathlib.Path) -> str:
    """Isi CACHE_VERSION di sw.js dengan hash index.html + semua file di PRECACHE_URLS.

    Returns:
        Versi cache yang tertulis, mis. ``redflag-1a2b3c4d5e6f``.

    Raises:
        BuildError: format sw.js berubah, atau ada file precache yang tidak ada di public/.
    """
    sw = sw_path.read_bytes().decode("utf-8")
    listing = PRECACHE_LIST_RE.search(sw)
    if listing is None or len(CACHE_VERSION_RE.findall(sw)) != 1:
        raise BuildError(f"{sw_path.name}: baris CACHE_VERSION / PRECACHE_URLS tidak ditemukan.")
    # SHELL_URL ('./') adalah index.html; sisanya literal string di daftar precache.
    files = ["index.html", *re.findall(r"'([^']+)'", listing.group(1))]
    digest = hashlib.sha256()
    for rel in files:
        path = PUBLIC / rel
        if not path.is_file():
            raise BuildError(f"{rel} ada di PRECACHE_URLS tapi tidak ada di {PUBLIC}.")
        digest.update(rel.encode("utf-8") + b"\0" + path.read_bytes())
    version = "redflag-" + digest.hexdigest()[:12]
    stamped = CACHE_VERSION_RE.sub(f"const CACHE_VERSION = '{version}';", sw)
    if stamped != sw:
        sw_path.write_bytes(stamped.encode("utf-8"))
    return version


def _insert_before(html: str, anchor: str, snippet: str) -> str:
    count = html.count(anchor)
    if count != 1:
        raise BuildError(f"penanda {anchor} ada {count}x (harus tepat 1x); struktur index.html berubah?")
    return html.replace(anchor, snippet + anchor)


if __name__ == "__main__":
    sys.exit(main())
