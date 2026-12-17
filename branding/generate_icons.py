#!/usr/bin/env python3
"""Generates the Ledgerly logo, app icons and Play Store graphics.

Concept: the "L" of Ledgerly doubles as a chart's axes; rising bars inside it
stand for tracking, and the gold coin at the top for saving.

Run from the project root:  python3 branding/generate_icons.py
Needs only Pillow. Writes masters to branding/out/ and replaces the Android
and iOS launcher icons in place.
"""
import json
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "branding", "out")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
IOS = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
FONTS = os.path.join(ROOT, "assets", "fonts")

# Brand colours (match lib/app/theme/app_theme.dart).
INDIGO = (79, 70, 229)
VIOLET = (124, 58, 237)
SKY = (14, 165, 233)
DEEP = (30, 27, 95)
GOLD_LIGHT = (253, 224, 120)
GOLD = (245, 165, 36)
GOLD_DARK = (217, 119, 6)
WHITE = (255, 255, 255)

SS = 2048  # supersampled master size


def _corner_gradient(w, h, tl, tr, bl, br):
    small = Image.new("RGB", (2, 2))
    small.putdata([tl, tr, bl, br])
    # Resize from a 2x2 seed gives a smooth bilinear blend across the canvas.
    return small.resize((w, h), Image.BILINEAR)


def _glow(w, h, color, cx, cy, radius, alpha):
    """Soft radial blob as an RGBA layer."""
    g = Image.radial_gradient("L").resize((int(radius * 2), int(radius * 2)), Image.BICUBIC)
    # radial_gradient is distance from centre (128 at the edge midpoints):
    # normalise to 0..1 and ease out so the blob fades fully before its border.
    mask = g.point(lambda v: int(255 * alpha * max(0.0, 1 - v / 128) ** 2))
    layer = Image.new("RGBA", (w, h), color + (0,))
    a = Image.new("L", (w, h), 0)
    a.paste(mask, (int(cx - radius), int(cy - radius)))
    layer.putalpha(a)
    return layer


def background(w, h):
    mid = tuple((a + b) // 2 for a, b in zip(INDIGO, VIOLET))
    img = _corner_gradient(w, h, INDIGO, mid, mid, VIOLET).convert("RGBA")
    s = min(w, h)
    img.alpha_composite(_glow(w, h, SKY, w * 0.05, h * 1.0, s * 0.85, 0.75))
    img.alpha_composite(_glow(w, h, WHITE, w * 0.15, h * 0.0, s * 0.7, 0.22))
    img.alpha_composite(_glow(w, h, (236, 72, 153), w * 1.0, h * 0.0, s * 0.55, 0.22))
    return img


def mark(w, h, cx, cy, box, mono=False, shadow=True):
    """The logo mark centred at (cx, cy), fitting a box x box square."""
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, y0 = cx - box / 2, cy - box / 2

    def R(u0, v0, u1, v1, r, fill):
        d.rounded_rectangle(
            [x0 + u0 * box, y0 + v0 * box, x0 + u1 * box, y0 + v1 * box],
            radius=r * box, fill=fill)

    R(0.00, 0.00, 0.17, 1.00, 0.085, WHITE)   # L stem (y axis)
    R(0.00, 0.83, 1.00, 1.00, 0.085, WHITE)   # L foot (x axis)
    R(0.29, 0.55, 0.46, 0.75, 0.05, WHITE)    # bar 1
    R(0.56, 0.33, 0.73, 0.75, 0.05, WHITE)    # bar 2

    # Coin: the savings goal at the top of the climb.
    ccx, ccy, cr = x0 + 0.865 * box, y0 + 0.17 * box, 0.135 * box
    bbox = [ccx - cr, ccy - cr, ccx + cr, ccy + cr]
    if mono:
        d.ellipse(bbox, fill=WHITE)
    else:
        size = int(cr * 2)
        grad = _corner_gradient(size, size, GOLD_LIGHT, GOLD_LIGHT, GOLD, GOLD_DARK).convert("RGBA")
        m = Image.new("L", (size, size), 0)
        ImageDraw.Draw(m).ellipse([0, 0, size - 1, size - 1], fill=255)
        grad.putalpha(m)
        layer.alpha_composite(grad, (int(ccx - cr), int(ccy - cr)))
        ir = cr * 0.62
        d.ellipse([ccx - ir, ccy - ir, ccx + ir, ccy + ir],
                  outline=GOLD_DARK + (150,), width=max(1, int(cr * 0.11)))

    if not shadow:
        return layer
    sh = Image.new("RGBA", (w, h), DEEP + (0,))
    sh.putalpha(layer.getchannel("A").point(lambda v: int(v * 0.35)))
    sh = sh.filter(ImageFilter.GaussianBlur(box * 0.035))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(sh, (0, int(box * 0.03)))
    out.alpha_composite(layer)
    return out


def full_icon(size=SS, mark_ratio=0.56):
    img = background(size, size)
    img.alpha_composite(mark(size, size, size / 2, size / 2, size * mark_ratio))
    return img


def rounded(img, radius_ratio):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.width - 1, img.height - 1],
                                        radius=img.width * radius_ratio, fill=255)
    out = img.copy()
    out.putalpha(m)
    return out


def save(img, path, size=None, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if size:
        img = img.resize(size if isinstance(size, tuple) else (size, size), Image.LANCZOS)
    if rgb:
        img = img.convert("RGB")
    img.save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT), img.size)


def feature_graphic():
    W, H = 2048, 1000  # 2x of 1024x500
    img = background(W, H)
    img.alpha_composite(_glow(W, H, SKY, W * 0.95, H * 1.05, 700, 0.35))
    # Faint oversized mark bleeding off the right edge.
    ghost = mark(W, H, W * 0.92, H * 0.58, 1000, mono=True, shadow=False)
    ghost.putalpha(ghost.getchannel("A").point(lambda v: int(v * 0.07)))
    img.alpha_composite(ghost)

    tile = 520
    tx, ty = 200, (H - tile) // 2
    icon = rounded(full_icon(tile * 2).resize((tile, tile), Image.LANCZOS), 0.225)
    sh = Image.new("RGBA", (W, H), DEEP + (0,))
    a = Image.new("L", (W, H), 0)
    ImageDraw.Draw(a).rounded_rectangle([tx, ty + 30, tx + tile, ty + tile + 30],
                                        radius=tile * 0.225, fill=110)
    sh.putalpha(a.filter(ImageFilter.GaussianBlur(40)))
    img.alpha_composite(sh)
    # Thin light rim so the tile separates from the same-coloured backdrop.
    rim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle([tx - 3, ty - 3, tx + tile + 3, ty + tile + 3],
                                          radius=tile * 0.225 + 3, fill=(255, 255, 255, 70))
    img.alpha_composite(rim)
    img.alpha_composite(icon, (tx, ty))

    d = ImageDraw.Draw(img)
    x = tx + tile + 110
    max_w = W - x - 120
    title_px = 230
    title_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-ExtraBold.ttf"), title_px)
    while d.textlength("Ledgerly", font=title_f) > max_w:
        title_px -= 6
        title_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-ExtraBold.ttf"), title_px)
    tag_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-SemiBold.ttf"), 64)
    chip_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-Bold.ttf"), 44)

    title_y = 250
    d.text((x - 8, title_y), "Ledgerly", font=title_f, fill=WHITE)
    tb = d.textbbox((x, title_y), "Ledgerly", font=title_f)
    tag_y = tb[3] + 40
    d.text((x, tag_y), "Every transaction, tracked.", font=tag_f, fill=(255, 255, 255, 225))

    cy = tag_y + 120
    cx = x
    for label in ["Offline-first", "Private", "Automatic"]:
        lw = d.textlength(label, font=chip_f)
        pill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(pill).rounded_rectangle([cx, cy, cx + lw + 64, cy + 84],
                                               radius=42, fill=(255, 255, 255, 46),
                                               outline=(255, 255, 255, 90), width=2)
        img.alpha_composite(pill)
        d = ImageDraw.Draw(img)
        d.text((cx + 32, cy + 42), label, font=chip_f, fill=WHITE, anchor="lm")
        cx += lw + 64 + 22
    return img


def main():
    master = full_icon()

    # Masters / store assets.
    save(master, os.path.join(OUT, "ledgerly-icon-1024.png"), 1024)
    save(master, os.path.join(OUT, "play-store-icon-512.png"), 512, rgb=False)
    save(feature_graphic(), os.path.join(OUT, "play-feature-graphic-1024x500.png"), (1024, 500), rgb=True)
    save(mark(SS, SS, SS / 2, SS / 2, SS * 0.9, shadow=False), os.path.join(OUT, "ledgerly-mark-transparent.png"), 1024)

    # Android legacy icons (pre-API 26): rounded tile with margin.
    legacy = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    inner = int(SS * 0.92)
    legacy.alpha_composite(rounded(full_icon(inner), 0.22), ((SS - inner) // 2, (SS - inner) // 2))
    dens = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in dens.items():
        save(legacy, os.path.join(RES, f"mipmap-{name}", "ic_launcher.png"), int(48 * f))

    # Android adaptive icon layers (108dp, content inside the 66dp safe zone).
    fg = mark(SS, SS, SS / 2, SS / 2, SS * 0.40)
    mono = mark(SS, SS, SS / 2, SS / 2, SS * 0.40, mono=True, shadow=False)
    bg = background(SS, SS)
    for name, f in dens.items():
        px = int(108 * f)
        save(fg, os.path.join(RES, f"mipmap-{name}", "ic_launcher_foreground.png"), px)
        save(mono, os.path.join(RES, f"mipmap-{name}", "ic_launcher_monochrome.png"), px)
        save(bg, os.path.join(RES, f"mipmap-{name}", "ic_launcher_background.png"), px, rgb=True)
    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as fh:
        fh.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
            '</adaptive-icon>\n')
    print("wrote", os.path.relpath(os.path.join(anydpi, "ic_launcher.xml"), ROOT))

    # iOS: full-bleed, no alpha (App Store rejects transparency).
    with open(os.path.join(IOS, "Contents.json")) as fh:
        images = json.load(fh)["images"]
    for im in images:
        fn = im.get("filename")
        if not fn:
            continue
        px = round(float(im["size"].split("x")[0]) * int(im["scale"].rstrip("x")))
        save(master, os.path.join(IOS, fn), px, rgb=True)


if __name__ == "__main__":
    main()
