"""Extract RedFlag's embedded web assets into the Godot project.

The web build (index.html) carries every asset inline: SVG sprite fragments (`const ART`),
base64 audio (`const AUDIO`) and the two Poppins font faces. The Python art modules and the
original audio sources that produced them are not part of the hand-off, so the web build is
the single source of truth.

Outputs (relative to the project root):
    assets/art/<sprite>.svg (+ .import)    one standalone SVG per sprite
    assets/audio/<sound>.mp3|wav (+ .import)
    assets/fonts/poppins_bold.ttf, poppins_medium.ttf
    core/asset_index.gd                    sprite geometry + sound file table

Usage:
    python tools/extract_assets.py
"""
from __future__ import annotations

import argparse
import base64
import json
import math
import pathlib
import re

PROJECT_ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_SOURCE = PROJECT_ROOT / "correspondence" / "inbox" / "redflag_web" / "index.html"

# Textures are rasterised at import time. 1.5x the 1280x720 design size matches 1080p-class
# phones (the most common Android class); each sprite's own `res` factor from the web build
# is applied on top, because some sprites are drawn enlarged (e.g. the claw at 2.35x).
RASTER_BASE = 1.5
# Same cap the web build uses to keep big backgrounds light on phones.
MAX_RASTER_AREA = 2.2e6

# Seamless loops: the web build stores these as WAV for gapless looping.
LOOPED_SOUNDS = {"music_120", "music_150", "music_menu", "heartbeat"}

FONT_FILES = {"700": "poppins_bold.ttf", "500": "poppins_medium.ttf"}


class ExtractionError(Exception):
    """Raised when the web build does not have the expected structure."""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--source", type=pathlib.Path, default=DEFAULT_SOURCE, help="path to the web index.html")
    args = parser.parse_args()

    html = args.source.read_text(encoding="utf-8")
    art = _read_js_const(html, "ART")
    audio = _read_js_const(html, "AUDIO")
    fonts = _read_fonts(html)

    sprite_rows = _write_sprites(art, PROJECT_ROOT / "assets" / "art")
    sound_rows = _write_sounds(audio, PROJECT_ROOT / "assets" / "audio")
    _write_fonts(fonts, PROJECT_ROOT / "assets" / "fonts")
    _write_index(sprite_rows, sound_rows, PROJECT_ROOT / "core" / "asset_index.gd")
    print(f"{len(sprite_rows)} sprites, {len(sound_rows)} sounds, {len(fonts)} fonts extracted")


def _read_js_const(html: str, name: str) -> dict:
    """Return the JSON object assigned to `const <name>=` on its own line."""
    prefix = f"const {name}="
    for line in html.splitlines():
        if line.startswith(prefix):
            try:
                return json.loads(line[len(prefix):].rstrip().rstrip(";"))
            except json.JSONDecodeError as e:
                raise ExtractionError(f"const {name} is not valid JSON") from e
    raise ExtractionError(f"const {name} not found in the web build")


def _read_fonts(html: str) -> dict[str, bytes]:
    """Return font bytes keyed by CSS font-weight."""
    fonts = {}
    for weight, data in re.findall(r"font-weight:(\d+);[^}]*?base64,([A-Za-z0-9+/=]+)\)", html):
        fonts[weight] = base64.b64decode(data)
    missing = set(FONT_FILES) - set(fonts)
    if missing:
        raise ExtractionError(f"font weights missing from the web build: {sorted(missing)}")
    return fonts


def _write_sprites(art: dict, out_dir: pathlib.Path) -> list[tuple]:
    out_dir.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, (view_box, cw, ch, ax, ay, res, body) in art.items():
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view_box}" '
               f'width="{cw}" height="{ch}">{_flatten_nested_svg(body, name)}</svg>')
        (out_dir / f"{name}.svg").write_text(svg, encoding="utf-8")
        scale = RASTER_BASE * res
        if cw * ch * scale * scale > MAX_RASTER_AREA:
            scale = math.sqrt(MAX_RASTER_AREA / (cw * ch))
        _write_import(out_dir / f"{name}.svg.import", _texture_import(round(scale, 4)))
        rows.append((name, cw, ch, ax, ay))
    return rows


def _flatten_nested_svg(body: str, sprite: str) -> str:
    """Rewrite nested <svg x y width height viewBox> as an equivalent <g transform>.

    Godot's SVG rasteriser (ThorVG) does not place nested viewports like browsers do, which
    moved the car drivers and the offered sweets. With overflow="visible" a nested viewport
    is only a transform (default preserveAspectRatio = xMidYMid meet), so a group is exact.
    """
    def to_group(match: re.Match) -> str:
        attrs = dict(re.findall(r'([\w:-]+)="([^"]*)"', match.group(1)))
        if attrs.get("overflow") != "visible" or "preserveAspectRatio" in attrs:
            raise ExtractionError(f"{sprite}: nested <svg> needs clipping, cannot flatten")
        vx, vy, vw, vh = (float(v) for v in attrs["viewBox"].split())
        x, y = float(attrs.get("x", 0)), float(attrs.get("y", 0))
        w, h = float(attrs.get("width", vw)), float(attrs.get("height", vh))
        s = min(w / vw, h / vh)
        tx = x + (w - vw * s) / 2 - vx * s
        ty = y + (h - vh * s) / 2 - vy * s
        return f'<g transform="translate({tx:.4f} {ty:.4f}) scale({s:.6f})">'

    if "<svg" not in body:
        return body
    return re.sub(r"<svg\b([^>]*)>", to_group, body).replace("</svg>", "</g>")


def _write_sounds(audio: dict, out_dir: pathlib.Path) -> list[tuple]:
    out_dir.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, value in audio.items():
        fmt, data = value.split(":", 1)
        if fmt not in ("mp3", "wav"):
            raise ExtractionError(f"unexpected audio format {fmt!r} for {name}")
        file_name = f"{name}.{fmt}"
        (out_dir / file_name).write_bytes(base64.b64decode(data))
        looped = name in LOOPED_SOUNDS
        params = _wav_import(looped) if fmt == "wav" else _mp3_import(looped)
        _write_import(out_dir / f"{file_name}.import", params)
        rows.append((name, file_name))
    return rows


def _write_fonts(fonts: dict[str, bytes], out_dir: pathlib.Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    for weight, file_name in FONT_FILES.items():
        (out_dir / file_name).write_bytes(fonts[weight])


def _write_index(sprites: list[tuple], sounds: list[tuple], path: pathlib.Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = [
        "# Generated by tools/extract_assets.py from the RedFlag web build. Do not edit by hand.",
        "class_name AssetIndex",
        "",
        "## Sprite name -> [width, height, anchor_x, anchor_y] in 1280x720 design units.",
        "const SPRITES := {",
    ]
    lines += [f'\t"{n}": [{_num(cw)}, {_num(ch)}, {_num(ax)}, {_num(ay)}],' for n, cw, ch, ax, ay in sprites]
    lines += ["}", "", "## Sound name -> file name under res://assets/audio/.", "const SOUNDS := {"]
    lines += [f'\t"{n}": "{f}",' for n, f in sounds]
    lines += ["}", ""]
    path.write_text("\n".join(lines), encoding="utf-8")


def _num(value: float) -> str:
    return f"{float(value):g}" if float(value) != int(value) else f"{int(value)}.0"


def _write_import(path: pathlib.Path, params: dict[str, str]) -> None:
    """Write a minimal .import file; Godot fills in the remap/deps sections on import."""
    importer, resource_type = params.pop("__importer"), params.pop("__type")
    text = [f'[remap]\n\nimporter="{importer}"\ntype="{resource_type}"\n\n[params]\n']
    text += [f"{key}={value}\n" for key, value in params.items()]
    path.write_text("".join(text), encoding="utf-8")


def _texture_import(svg_scale: float) -> dict[str, str]:
    return {
        "__importer": "texture",
        "__type": "CompressedTexture2D",
        "compress/mode": "0",  # lossless: flat vector art shows block artefacts with VRAM compression
        "mipmaps/generate": "false",
        "process/fix_alpha_border": "true",
        "detect_3d/compress_to": "0",
        "svg/scale": f"{svg_scale}",
        "editor/scale_with_editor_scale": "false",
    }


def _mp3_import(looped: bool) -> dict[str, str]:
    return {"__importer": "mp3", "__type": "AudioStreamMP3", "loop": "true" if looped else "false"}


def _wav_import(looped: bool) -> dict[str, str]:
    return {
        "__importer": "wav",
        "__type": "AudioStreamWAV",
        "edit/loop_mode": "2" if looped else "1",  # 2 = forward loop, 1 = disabled
        "edit/loop_begin": "0",
        "edit/loop_end": "-1",
    }


if __name__ == "__main__":
    main()
