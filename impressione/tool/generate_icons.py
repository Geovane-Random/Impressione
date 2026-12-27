"""Gera os ícones multiplataforma do Impressione a partir de app_icon.svg.

Usa Chromium/Edge/Chrome headless para rasterizar o SVG com fidelidade total
e Pillow para redimensionar, aplicar fundos/bordas por plataforma e empacotar
o arquivo .ico do Windows.

Uso:
    python impressione/tool/generate_icons.py
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

SCRIPT_DIR = Path(__file__).resolve().parent
FLUTTER_ROOT = SCRIPT_DIR.parent
ICONS_DIR = FLUTTER_ROOT / "assets" / "icons"
SVG_SOURCE = ICONS_DIR / "app_icon.svg"

TEAL_LIGHT = "#0F766E"
TEAL_DARK = "#5EEAD4"
TILE_BG_LIGHT = (240, 253, 250, 255)   # #F0FDFA - teal-50 (destaca a folha branca)
TILE_BORDER_LIGHT = (15, 118, 110, 38)  # sutil contorno #0F766E ~15%
WHITE = (255, 255, 255, 255)
GOLD = "#D4AF37"
GOLD_BG = (28, 25, 23, 255)
GOLD_BORDER = (212, 175, 55, 180)


def find_browser() -> str:
    candidates = [
        shutil.which("google-chrome"),
        shutil.which("chrome"),
        shutil.which("chromium"),
        shutil.which("msedge"),
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ]
    for path in candidates:
        if path and os.path.exists(path):
            return path
    raise RuntimeError("Nenhum navegador Chromium (Chrome/Edge) encontrado para rasterizar o SVG.")


def make_resolved_svg(color: str, paper_fill: str = "#FFFFFF", bg_rect: str = "", monochrome: bool = False) -> str:
    if monochrome:
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="1024" height="1024">
  <defs>
    <mask id="cut">
      <rect width="512" height="512" fill="white" />
      <circle cx="352" cy="272" r="10" fill="black" />
      <rect x="168" y="314" width="176" height="114" rx="12" fill="black" />
      <g stroke="white" stroke-linecap="round" stroke-width="10">
        <line x1="202" y1="350" x2="310" y2="350" />
        <line x1="202" y1="378" x2="292" y2="378" />
        <line x1="202" y1="406" x2="262" y2="406" />
      </g>
    </mask>
  </defs>
  <g fill="none" stroke="{color}" stroke-linecap="round">
    <path d="M188 128 A92 92 0 0 1 324 128" stroke-width="16" />
    <path d="M214 156 A56 56 0 0 1 298 156" stroke-width="16" />
    <circle cx="256" cy="176" r="10" fill="{color}" stroke="none" />
  </g>
  <g fill="{color}" mask="url(#cut)">
    <rect x="172" y="198" width="168" height="56" rx="10" />
    <rect x="116" y="236" width="280" height="128" rx="28" />
  </g>
  <g fill="none" stroke="{color}" stroke-linecap="round" stroke-width="10">
    <line x1="202" y1="350" x2="310" y2="350" />
    <line x1="202" y1="378" x2="292" y2="378" />
    <line x1="202" y1="406" x2="262" y2="406" />
  </g>
  <rect x="168" y="314" width="176" height="114" rx="12" fill="none" stroke="{color}" stroke-width="8" />
</svg>"""

    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="1024" height="1024" style="color: {color};">
  {bg_rect}
  <g fill="none" stroke="currentColor" stroke-linecap="round">
    <path d="M188 128 A92 92 0 0 1 324 128" stroke-width="16" opacity="0.55" />
    <path d="M214 156 A56 56 0 0 1 298 156" stroke-width="16" opacity="0.85" />
    <circle cx="256" cy="176" r="10" fill="currentColor" stroke="none" />
  </g>
  <g fill="currentColor">
    <rect x="172" y="198" width="168" height="56" rx="10" opacity="0.88" />
    <rect x="116" y="236" width="280" height="128" rx="28" />
    <circle cx="352" cy="272" r="10" fill="#000000" fill-opacity="0.35" />
    <rect x="168" y="314" width="176" height="114" rx="12" fill="{paper_fill}" />
    <g stroke="currentColor" stroke-linecap="round" stroke-width="10">
      <line x1="202" y1="350" x2="310" y2="350" opacity="0.85" />
      <line x1="202" y1="378" x2="292" y2="378" opacity="0.7" />
      <line x1="202" y1="406" x2="262" y2="406" opacity="0.45" />
    </g>
  </g>
</svg>"""


def render_svg_to_png(browser: str, svg_text: str, out_path: Path, size: int = 1024) -> Image.Image:
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        html_path = tmp_path / "icon.html"
        png_path = tmp_path / "icon.png"
        profile_dir = tmp_path / "profile"
        profile_dir.mkdir(exist_ok=True)

        html = f"""<!doctype html>
<html>
<head>
<meta charset="utf-8">
<style>
  html, body {{
    margin: 0; padding: 0;
    width: {size}px; height: {size}px;
    overflow: hidden;
    background: transparent;
  }}
  svg {{
    display: block;
    width: {size}px; height: {size}px;
  }}
</style>
</head>
<body>{svg_text}</body>
</html>"""
        html_path.write_text(html, encoding="utf-8")

        cmd = [
            browser,
            "--headless=new",
            "--disable-gpu",
            "--no-first-run",
            "--no-default-browser-check",
            "--hide-scrollbars",
            f"--user-data-dir={profile_dir}",
            "--default-background-color=00000000",
            f"--window-size={size},{size}",
            f"--screenshot={png_path}",
            html_path.as_uri(),
        ]
        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode != 0 or not png_path.exists():
            raise RuntimeError(f"Falha ao rasterizar SVG:\n{res.stderr}\n{res.stdout}")

        im = Image.open(png_path).convert("RGBA")
        # Crop/pad to exact size in case window chrome altered dimensions
        if im.size != (size, size):
            im = im.crop((0, 0, min(im.width, size), min(im.height, size)))
            if im.size != (size, size):
                canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
                canvas.paste(im, (0, 0))
                im = canvas
        im.save(out_path, "PNG")
        return im


def place_glyph(
    glyph: Image.Image,
    canvas_size: int,
    scale: float,
    bg_color: tuple[int, int, int, int] | None = None,
    rounded_radius_ratio: float | None = None,
    margin_ratio: float = 0.0,
    border_color: tuple[int, int, int, int] | None = None,
    border_width_ratio: float = 0.012,
    y_offset_ratio: float = 0.0,
) -> Image.Image:
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))

    if bg_color is not None:
        # Render shape at 2x for super smooth anti-aliased rounded corners
        ss = 2
        s = canvas_size * ss
        bg = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        draw = ImageDraw.Draw(bg)
        m = int(round(s * margin_ratio))
        box = [m, m, s - m - 1, s - m - 1]
        if rounded_radius_ratio is not None:
            r = int(round((s - 2 * m) * rounded_radius_ratio))
            bw = max(1, int(round(s * border_width_ratio))) if border_color else 0
            draw.rounded_rectangle(
                box,
                radius=r,
                fill=bg_color,
                outline=border_color,
                width=bw,
            )
        else:
            draw.rectangle(box, fill=bg_color)
        bg = bg.resize((canvas_size, canvas_size), Image.Resampling.LANCZOS)
        canvas = Image.alpha_composite(canvas, bg)

    # Crop transparent outer space of glyph? NO - keep viewBox center exact so optical centering matches SVG!
    target = int(round(canvas_size * scale))
    resized = glyph.resize((target, target), Image.Resampling.LANCZOS)
    x = (canvas_size - target) // 2
    y = (canvas_size - target) // 2 + int(round(canvas_size * y_offset_ratio))
    canvas.alpha_composite(resized, (x, y))
    return canvas


def generate_android_gold_icons(browser: str) -> None:
    gold_svg = make_resolved_svg(GOLD, paper_fill="#FFF8DC")
    (ICONS_DIR / "app_icon_gold.svg").write_text(gold_svg, encoding="utf-8")
    glyph_gold = render_svg_to_png(
        browser,
        gold_svg,
        ICONS_DIR / "_glyph_gold_1024.png",
        1024,
    )

    android_res = FLUTTER_ROOT / "android" / "app" / "src" / "main" / "res"
    legacy_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    adaptive_sizes = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }
    legacy_icon = place_glyph(
        glyph_gold,
        1024,
        scale=0.80,
        bg_color=GOLD_BG,
        rounded_radius_ratio=0.5,
        margin_ratio=0.04,
        border_color=GOLD_BORDER,
    )
    adaptive_foreground = place_glyph(
        glyph_gold,
        1024,
        scale=0.68,
        y_offset_ratio=-0.01,
    )

    for folder, pixels in legacy_sizes.items():
        output = android_res / folder
        output.mkdir(parents=True, exist_ok=True)
        legacy_icon.resize(
            (pixels, pixels),
            Image.Resampling.LANCZOS,
        ).save(output / "ic_launcher_gold.png", "PNG")
        legacy_icon.resize(
            (pixels, pixels),
            Image.Resampling.LANCZOS,
        ).save(output / "ic_launcher_round_gold.png", "PNG")

    for folder, pixels in adaptive_sizes.items():
        output = android_res / folder
        output.mkdir(parents=True, exist_ok=True)
        adaptive_foreground.resize(
            (pixels, pixels),
            Image.Resampling.LANCZOS,
        ).save(output / "ic_launcher_gold_foreground.png", "PNG")

    anydpi_dir = android_res / "mipmap-anydpi-v26"
    anydpi_dir.mkdir(parents=True, exist_ok=True)
    adaptive_icon = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_gold_background" />
    <foreground android:drawable="@mipmap/ic_launcher_gold_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""
    (anydpi_dir / "ic_launcher_gold.xml").write_text(
        adaptive_icon,
        encoding="utf-8",
    )
    (anydpi_dir / "ic_launcher_round_gold.xml").write_text(
        adaptive_icon,
        encoding="utf-8",
    )

    values_dir = android_res / "values"
    values_dir.mkdir(parents=True, exist_ok=True)
    gold_background = """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_gold_background">#1C1917</color>
</resources>
"""
    (values_dir / "ic_launcher_gold_background.xml").write_text(
        gold_background,
        encoding="utf-8",
    )
    (ICONS_DIR / "_glyph_gold_1024.png").unlink()


def main() -> None:
    if "--gold-only" in sys.argv:
        generate_android_gold_icons(find_browser())
        print("Ícones dourados do Android gerados com sucesso!")
        return

    if not SVG_SOURCE.exists():
        raise FileNotFoundError(f"SVG fonte não encontrado: {SVG_SOURCE}")

    browser = find_browser()
    print(f"Usando navegador: {browser}")

    ICONS_DIR.mkdir(parents=True, exist_ok=True)

    # Salvar SVGs resolvidos (claro/escuro) para referência e ferramentas estáticas
    light_svg = make_resolved_svg(TEAL_LIGHT)
    dark_svg = make_resolved_svg(TEAL_DARK)
    mono_svg = make_resolved_svg("#000000", monochrome=True)
    (ICONS_DIR / "app_icon_light.svg").write_text(light_svg, encoding="utf-8")
    (ICONS_DIR / "app_icon_dark.svg").write_text(dark_svg, encoding="utf-8")

    # Rasterizar mestres em 1024x1024 transparente
    glyph_light = render_svg_to_png(browser, light_svg, ICONS_DIR / "_glyph_light_1024.png", 1024)
    glyph_dark = render_svg_to_png(browser, dark_svg, ICONS_DIR / "_glyph_dark_1024.png", 1024)
    glyph_mono = render_svg_to_png(browser, mono_svg, ICONS_DIR / "_glyph_mono_1024.png", 1024)

    # Salvar versões mestras úteis
    # 1) Full-bleed opaco (1024x1024) - iOS / maskable / base
    master_opaque = place_glyph(glyph_light, 1024, scale=0.92, bg_color=TILE_BG_LIGHT)
    master_opaque.convert("RGB").save(ICONS_DIR / "app_icon_1024.png", "PNG")

    # 2) Tile arredondado para UI / desktop
    master_rounded = place_glyph(
        glyph_light,
        1024,
        scale=0.88,
        bg_color=TILE_BG_LIGHT,
        rounded_radius_ratio=0.22,
        margin_ratio=0.04,
        border_color=TILE_BORDER_LIGHT,
    )
    master_rounded.save(ICONS_DIR / "app_icon_rounded_1024.png", "PNG")
    master_rounded.resize((256, 256), Image.Resampling.LANCZOS).save(ICONS_DIR / "app_icon_256.png", "PNG")

    # 3) Foreground transparente (safe zone Android Adaptive Icon: ~66dp de 108dp)
    fg_1024 = place_glyph(glyph_light, 1024, scale=0.68, y_offset_ratio=-0.01)
    fg_1024.save(ICONS_DIR / "app_icon_foreground.png", "PNG")

    mono_1024 = place_glyph(glyph_mono, 1024, scale=0.68, y_offset_ratio=-0.01)
    mono_1024.save(ICONS_DIR / "app_icon_monochrome.png", "PNG")

    # Salvar prévia em modo escuro (não usada pelos runners, apenas referência)
    dark_preview = place_glyph(
        glyph_dark, 512, scale=0.88, bg_color=(15, 23, 42, 255), rounded_radius_ratio=0.22, margin_ratio=0.04
    )
    dark_preview.save(ICONS_DIR / "app_icon_dark_preview.png", "PNG")

    # --- 1. ANDROID ---
    android_res = FLUTTER_ROOT / "android" / "app" / "src" / "main" / "res"
    android_legacy_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    android_adaptive_sizes = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }
    legacy_circle = place_glyph(
        glyph_light,
        1024,
        scale=0.80,
        bg_color=TILE_BG_LIGHT,
        rounded_radius_ratio=0.5,
        margin_ratio=0.04,
        border_color=TILE_BORDER_LIGHT,
    )
    for folder, px in android_legacy_sizes.items():
        out_dir = android_res / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        master_rounded.resize((px, px), Image.Resampling.LANCZOS).save(out_dir / "ic_launcher.png", "PNG")
        legacy_circle.resize((px, px), Image.Resampling.LANCZOS).save(out_dir / "ic_launcher_round.png", "PNG")

    for folder, px in android_adaptive_sizes.items():
        out_dir = android_res / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        fg_1024.resize((px, px), Image.Resampling.LANCZOS).save(out_dir / "ic_launcher_foreground.png", "PNG")
        mono_1024.resize((px, px), Image.Resampling.LANCZOS).save(out_dir / "ic_launcher_monochrome.png", "PNG")

    anydpi_dir = android_res / "mipmap-anydpi-v26"
    anydpi_dir.mkdir(parents=True, exist_ok=True)
    adaptive_xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""
    (anydpi_dir / "ic_launcher.xml").write_text(adaptive_xml, encoding="utf-8")
    (anydpi_dir / "ic_launcher_round.xml").write_text(adaptive_xml, encoding="utf-8")
    generate_android_gold_icons(browser)

    values_dir = android_res / "values"
    values_dir.mkdir(parents=True, exist_ok=True)
    (values_dir / "ic_launcher_background.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#F0FDFA</color>
</resources>
""",
        encoding="utf-8",
    )

    # --- 2. WINDOWS ---
    win_ico = FLUTTER_ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    win_ico.parent.mkdir(parents=True, exist_ok=True)
    win_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    win_base = place_glyph(
        glyph_light,
        512,
        scale=0.92,
        bg_color=TILE_BG_LIGHT,
        rounded_radius_ratio=0.22,
        margin_ratio=0.02,
        border_color=TILE_BORDER_LIGHT,
        border_width_ratio=0.015,
    )
    win_base.save(win_ico, format="ICO", sizes=win_sizes)

    # --- 3. macOS ---
    macos_set = FLUTTER_ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    macos_set.mkdir(parents=True, exist_ok=True)
    mac_icon = place_glyph(
        glyph_light,
        1024,
        scale=0.76,
        bg_color=TILE_BG_LIGHT,
        rounded_radius_ratio=0.2237,
        margin_ratio=0.097,  # Apple HIG macOS grid (~824/1024)
        border_color=TILE_BORDER_LIGHT,
    )
    for px in [16, 32, 64, 128, 256, 512, 1024]:
        mac_icon.resize((px, px), Image.Resampling.LANCZOS).save(macos_set / f"app_icon_{px}.png", "PNG")

    # --- 4. LINUX ---
    linux_res = FLUTTER_ROOT / "linux" / "runner" / "resources"
    linux_res.mkdir(parents=True, exist_ok=True)
    master_rounded.resize((512, 512), Image.Resampling.LANCZOS).save(linux_res / "app_icon.png", "PNG")
    master_rounded.resize((256, 256), Image.Resampling.LANCZOS).save(linux_res / "app_icon_256.png", "PNG")
    (linux_res / "impressione.desktop").write_text(
        """[Desktop Entry]
Name=Impressione
Comment=Servidor e cliente de impressao em rede local (LocalSend v2)
Exec=impressione %U
Icon=impressione
Terminal=false
Type=Application
Categories=Utility;Office;Printing;
StartupWMClass=com.impressione.app
""",
        encoding="utf-8",
    )

    # --- 5. iOS (pronto para uso caso o runner ios/ seja criado) ---
    ios_target = FLUTTER_ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    if not (FLUTTER_ROOT / "ios").exists():
        ios_target = ICONS_DIR / "ios_AppIcon.appiconset"
    ios_target.mkdir(parents=True, exist_ok=True)
    ios_specs = [
        ("20x20", "iphone", "2x", 40),
        ("20x20", "iphone", "3x", 60),
        ("29x29", "iphone", "1x", 29),
        ("29x29", "iphone", "2x", 58),
        ("29x29", "iphone", "3x", 87),
        ("40x40", "iphone", "2x", 80),
        ("40x40", "iphone", "3x", 120),
        ("60x60", "iphone", "2x", 120),
        ("60x60", "iphone", "3x", 180),
        ("20x20", "ipad", "1x", 20),
        ("20x20", "ipad", "2x", 40),
        ("29x29", "ipad", "1x", 29),
        ("29x29", "ipad", "2x", 58),
        ("40x40", "ipad", "1x", 40),
        ("40x40", "ipad", "2x", 80),
        ("76x76", "ipad", "1x", 76),
        ("76x76", "ipad", "2x", 152),
        ("83.5x83.5", "ipad", "2x", 167),
        ("1024x1024", "ios-marketing", "1x", 1024),
    ]
    ios_contents_images = []
    saved_px: dict[int, str] = {}
    for size_str, idiom, scale_str, px in ios_specs:
        filename = f"Icon-App-{size_str}@{scale_str}.png"
        if px not in saved_px:
            # Apple exige iOS AppIcon SEM canal alfa (RGB opaco)
            master_opaque.resize((px, px), Image.Resampling.LANCZOS).convert("RGB").save(
                ios_target / filename, "PNG"
            )
            saved_px[px] = filename
        else:
            # Copia com o nome esperado no Contents.json quando o filename diferir
            if saved_px[px] != filename:
                shutil.copy2(ios_target / saved_px[px], ios_target / filename)
        ios_contents_images.append(
            {
                "size": size_str,
                "idiom": idiom,
                "filename": filename,
                "scale": scale_str,
            }
        )
    (ios_target / "Contents.json").write_text(
        json.dumps({"images": ios_contents_images, "info": {"version": 1, "author": "xcode"}}, indent=2) + "\n",
        encoding="utf-8",
    )

    # --- 6. WEB (pronto para uso caso o runner web/ seja criado) ---
    web_icons_dir = (FLUTTER_ROOT / "web" / "icons") if (FLUTTER_ROOT / "web").exists() else (ICONS_DIR / "web")
    web_icons_dir.mkdir(parents=True, exist_ok=True)
    master_rounded.resize((192, 192), Image.Resampling.LANCZOS).save(web_icons_dir / "Icon-192.png", "PNG")
    master_rounded.resize((512, 512), Image.Resampling.LANCZOS).save(web_icons_dir / "Icon-512.png", "PNG")
    maskable = place_glyph(glyph_light, 1024, scale=0.72, bg_color=TILE_BG_LIGHT)
    maskable.resize((192, 192), Image.Resampling.LANCZOS).save(web_icons_dir / "Icon-maskable-192.png", "PNG")
    maskable.resize((512, 512), Image.Resampling.LANCZOS).save(web_icons_dir / "Icon-maskable-512.png", "PNG")
    master_rounded.resize((64, 64), Image.Resampling.LANCZOS).save(web_icons_dir / "favicon.png", "PNG")

    # Limpar temporários intermediários
    for tmp_name in ("_glyph_light_1024.png", "_glyph_dark_1024.png", "_glyph_mono_1024.png"):
        p = ICONS_DIR / tmp_name
        if p.exists():
            p.unlink()

    print("Icones gerados com sucesso!")


if __name__ == "__main__":
    main()
