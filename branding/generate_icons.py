#!/usr/bin/env python3
"""Generates the Mezgeb (መዝገብ) logo, app icons and Play Store graphics.

Concept: a geometric, heavy-stroke መ, the first letter of መዝገብ ("ledger").
Its two loops under one top bar double as a ledger's two columns, and the
letter doubles as a money box: a gold coin drops into a slot in the top bar.

Run from the project root:  python3 branding/generate_icons.py
Needs only Pillow. Writes masters to branding/out/ and replaces the Android
and iOS launcher icons in place.
"""
import json
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "branding", "out")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
IOS = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
FONTS = os.path.join(ROOT, "assets", "fonts")
ETHIOPIC = os.path.join(ROOT, "branding", "fonts", "NotoSansEthiopic.ttf")  # OFL


def ethiopic_font(px, weight):
    f = ImageFont.truetype(ETHIOPIC, px)
    f.set_variation_by_axes([weight, 100])  # axes: weight, width
    return f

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
    """The መ mark centred at (cx, cy); `box` is its width (it is wider than tall).

    Proportions follow Noto Sans Ethiopic's መ: a round bowl on the left that
    reaches the baseline, a D-shaped loop on the right that stops short of
    it, both hung from one top bar with an open gap between them.

    Saving: the letter doubles as a money box (ሙዳይ). A slot is cut into the
    top bar right above the gap, and a gold coin is half-way in.
    """
    A = 1.135          # width / height
    t = 0.14           # stroke
    L = 0.516          # right edge of the left bowl
    R0 = 0.671         # left edge of the D
    RB = 0.888         # bottom of the D
    r = 0.30           # outer corner radius
    soft = 0.035       # radius for the D's squared-back corners
    cr_u = 0.175       # coin radius
    coin_cy_u = -0.03  # coin centre, just above the bar
    gh = box / A       # glyph height
    # Centre glyph + coin together: the span runs from the coin's top to the baseline.
    top_u = coin_cy_u - cr_u
    x0 = cx - box / 2
    y0 = cy - gh * (1 + top_u) / 2

    def P(u0, v0, u1, v1):
        return [x0 + u0 * gh, y0 + v0 * gh, x0 + u1 * gh, y0 + v1 * gh]

    sil = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(sil)
    # Left bowl + top bar. Outer and inner are both pills, so the stroke is
    # even all the way round and the counter has one consistent curve.
    rl = L / 2
    sd.rounded_rectangle(P(0, 0, L, 1), radius=rl * gh, fill=255)
    sd.rectangle(P(rl, 0, A - r, t), fill=255)  # starts at the bowl's crown: no nub
    sd.rounded_rectangle(P(t, t, L - t, 1 - t), radius=(rl - t) * gh, fill=0)
    # D: round on the right, softened square back on the left. Its radius
    # must fit half its width, or the back would swallow the round side.
    rd = (A - R0) / 2
    sd.rounded_rectangle(P(R0, 0, A, RB), radius=rd * gh, fill=255,
                         corners=(False, True, True, False))
    sd.rounded_rectangle(P(R0, 0, R0 + rd + 0.01, RB), radius=soft * gh, fill=255,
                         corners=(False, False, False, True))
    sd.rounded_rectangle(P(R0 + t, t, A - t, RB - t), radius=(rd - t) * gh, fill=0,
                         corners=(False, True, True, False))
    sd.rounded_rectangle(P(R0 + t, t, R0 + rd + 0.01, RB - t), radius=soft * gh, fill=0,
                         corners=(True, False, False, True))

    # Coin slot in the top bar, centred over the gap.
    gx = (L + R0) / 2
    slot_half = cr_u + 0.05
    slot_h = 0.05
    slot_y = t * 0.5
    sd.rounded_rectangle(P(gx - slot_half, slot_y - slot_h / 2, gx + slot_half, slot_y + slot_h / 2),
                         radius=slot_h / 2 * gh, fill=0)

    layer = Image.new("RGBA", (w, h), WHITE + (0,))
    layer.putalpha(sil)

    # The coin, clipped at the slot so its lower half is already inside.
    ccx, ccy, cr = x0 + gx * gh, y0 + coin_cy_u * gh, cr_u * gh
    clip_y = y0 + (slot_y - slot_h / 2) * gh
    size = int(cr * 2)
    if mono:
        face = Image.new("RGBA", (size, size), WHITE + (255,))
    else:
        face = _corner_gradient(size, size, GOLD_LIGHT, GOLD_LIGHT, GOLD, GOLD_DARK).convert("RGBA")
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse([0, 0, size - 1, size - 1], fill=255)
    face.putalpha(m)
    coin = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    coin.alpha_composite(face, (int(ccx - cr), int(ccy - cr)))
    ir = cr * 0.64
    ring = GOLD_DARK + (140,) if not mono else (0, 0, 0, 0)
    if not mono:
        ImageDraw.Draw(coin).ellipse([ccx - ir, ccy - ir, ccx + ir, ccy + ir],
                                     outline=ring, width=max(1, int(cr * 0.1)))
    clip = Image.new("L", (w, h), 0)
    ImageDraw.Draw(clip).rectangle([0, 0, w, clip_y], fill=255)
    coin.putalpha(ImageChops.multiply(coin.getchannel("A"), clip))
    layer.alpha_composite(coin)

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
    while d.textlength("Mezgeb", font=title_f) > max_w:
        title_px -= 6
        title_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-ExtraBold.ttf"), title_px)
    am_f = ethiopic_font(96, 700)
    tag_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-SemiBold.ttf"), 64)
    chip_f = ImageFont.truetype(os.path.join(FONTS, "Manrope-Bold.ttf"), 44)

    title_y = 170
    d.text((x - 8, title_y), "Mezgeb", font=title_f, fill=WHITE)
    tb = d.textbbox((x, title_y), "Mezgeb", font=title_f)
    # Amharic name beside the Latin one, sharing its baseline.
    am_x = tb[2] + 36
    if am_x + d.textlength("መዝገብ", font=am_f) <= W - 80:
        d.text((am_x, tb[3]), "መዝገብ", font=am_f, fill=(255, 255, 255, 200), anchor="ls")
        tag_y = tb[3] + 50
    else:
        d.text((x, tb[3] + 30), "መዝገብ", font=am_f, fill=(255, 255, 255, 200))
        tag_y = tb[3] + 170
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
    save(master, os.path.join(OUT, "mezgeb-icon-1024.png"), 1024)
    save(master, os.path.join(OUT, "play-store-icon-512.png"), 512, rgb=False)
    save(feature_graphic(), os.path.join(OUT, "play-feature-graphic-1024x500.png"), (1024, 500), rgb=True)
    save(mark(SS, SS, SS / 2, SS / 2, SS * 0.9, shadow=False), os.path.join(OUT, "mezgeb-mark-transparent.png"), 1024)

    # Android legacy icons (pre-API 26): rounded tile with margin.
    legacy = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    inner = int(SS * 0.92)
    legacy.alpha_composite(rounded(full_icon(inner), 0.22), ((SS - inner) // 2, (SS - inner) // 2))
    dens = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in dens.items():
        save(legacy, os.path.join(RES, f"mipmap-{name}", "ic_launcher.png"), int(48 * f))

    # Android adaptive icon layers (108dp, content inside the 66dp safe zone).
    fg = mark(SS, SS, SS / 2, SS / 2, SS * 0.38)
    mono = mark(SS, SS, SS / 2, SS / 2, SS * 0.38, mono=True, shadow=False)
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
