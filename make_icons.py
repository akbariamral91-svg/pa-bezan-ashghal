#!/usr/bin/env python3
"""آیکون برنامه (فلش‌کارت + شعله‌ی استریک) را در همهٔ اندازه‌های اندروید می‌سازد.
خروجی: tool/icons/res/...  (از قبل ساخته شده و در پروژه موجود است؛ فقط برای تغییر طرح دوباره اجرا کنید)
نیازمند: pip install pillow
"""
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'icons', 'res')
SS = 4  # سوپرسمپلینگ برای لبه‌های نرم


def bez(p0, p1, p2, p3, n=48):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append((
            u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1],
        ))
    return pts


def flame_pts():
    segs = [
        ((0.5, 1.0), (0.22, 1.0), (0.06, 0.82), (0.12, 0.62)),
        ((0.12, 0.62), (0.16, 0.48), (0.30, 0.42), (0.34, 0.30)),
        ((0.34, 0.30), (0.36, 0.20), (0.44, 0.12), (0.50, 0.03)),
        ((0.50, 0.03), (0.55, 0.14), (0.64, 0.24), (0.70, 0.36)),
        ((0.70, 0.36), (0.78, 0.44), (0.90, 0.52), (0.88, 0.64)),
        ((0.88, 0.64), (0.90, 0.84), (0.78, 1.0), (0.5, 1.0)),
    ]
    pts = []
    for s in segs:
        pts += bez(*s)
    return pts


def lin_gradient(size, c1, c2, vertical=False):
    w, h = size
    g = Image.new('RGBA', size)
    px = g.load()
    for y in range(h):
        for x in range(w):
            t = (y / (h - 1)) if vertical else ((x + y) / (w + h - 2))
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)
    return g


def symbol(size, mono=False):
    """نماد مرکزی روی بوم شفاف؛ ۶۰٪ مرکزی بوم را اشغال می‌کند (ناحیهٔ امن آیکون تطبیقی)."""
    S = size * SS
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    cx = cy = S / 2
    cw, ch = S * 0.40, S * 0.50  # ابعاد کارت

    def card(angle, fill, shift=(0, 0)):
        layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        x0, y0 = cx - cw / 2 + shift[0], cy - ch / 2 + shift[1]
        d.rounded_rectangle([x0, y0, x0 + cw, y0 + ch], radius=S * 0.06, fill=fill)
        return layer.rotate(angle, resample=Image.BICUBIC, center=(cx, cy))

    if mono:
        img = Image.alpha_composite(img, card(10, (255, 255, 255, 120), (S * 0.03, -S * 0.01)))
        front = card(-6, (255, 255, 255, 255))
        # شعله به‌صورت سوراخ در کارت
        hole = Image.new('L', (S, S), 0)
        fw, fh = cw * 0.52, ch * 0.62
        fx, fy = cx - fw / 2, cy - fh / 2 + ch * 0.03
        ImageDraw.Draw(hole).polygon([(fx + x * fw, fy + y * fh) for x, y in flame_pts()], fill=255)
        hole = hole.rotate(-6, resample=Image.BICUBIC, center=(cx, cy))
        a = front.split()[3]
        a = Image.composite(Image.new('L', (S, S), 0), a, hole)
        front.putalpha(a)
        img = Image.alpha_composite(img, front)
    else:
        # سایه
        sh = card(-6, (0, 0, 0, 90), (0, S * 0.02)).filter(ImageFilter.GaussianBlur(S * 0.02))
        img = Image.alpha_composite(img, sh)
        img = Image.alpha_composite(img, card(10, (255, 255, 255, 105), (S * 0.035, -S * 0.012)))
        img = Image.alpha_composite(img, card(-6, (255, 255, 255, 255)))
        # شعله روی کارت جلو
        fw, fh = cw * 0.52, ch * 0.62
        fx, fy = cx - fw / 2, cy - fh / 2 + ch * 0.03
        outer = Image.new('L', (S, S), 0)
        ImageDraw.Draw(outer).polygon([(fx + x * fw, fy + y * fh) for x, y in flame_pts()], fill=255)
        grad = lin_gradient((S, S), (255, 154, 60), (255, 70, 60), vertical=True)
        flame = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        flame.paste(grad, (0, 0), outer)
        # شعلهٔ درونی
        k = 0.56
        iw, ih = fw * k, fh * k
        ix, iy = cx - iw / 2, fy + fh - ih - fh * 0.03
        inner = Image.new('L', (S, S), 0)
        ImageDraw.Draw(inner).polygon([(ix + x * iw, iy + y * ih) for x, y in flame_pts()], fill=255)
        ig = lin_gradient((S, S), (255, 214, 102), (255, 190, 80), vertical=True)
        flame.paste(ig, (0, 0), inner)
        flame = flame.rotate(-6, resample=Image.BICUBIC, center=(cx, cy))
        img = Image.alpha_composite(img, flame)
    return img.resize((size, size), Image.LANCZOS)


def background(size):
    g = lin_gradient((size, size), (139, 124, 255), (92, 200, 255))
    # درخشش نرم بالا
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse([-size * 0.2, -size * 0.35, size * 0.8, size * 0.45], fill=(255, 255, 255, 46))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.08))
    return Image.alpha_composite(g, glow)


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


def main():
    # آیکون‌های تطبیقی (۱۰۸dp)
    for name, px in [('mdpi', 108), ('hdpi', 162), ('xhdpi', 216), ('xxhdpi', 324), ('xxxhdpi', 432)]:
        d = os.path.join(OUT, f'mipmap-{name}')
        save(background(px), os.path.join(d, 'ic_launcher_background.png'))
        save(symbol(px), os.path.join(d, 'ic_launcher_foreground.png'))
        save(symbol(px, mono=True), os.path.join(d, 'ic_launcher_monochrome.png'))
    # آیکون‌های قدیمی (۴۸dp) با گوشهٔ گرد
    for name, px in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        big = px * 4
        base = background(big)
        sym = symbol(big)
        # در آیکون قدیمی نماد کمی بزرگ‌تر دیده می‌شود
        sym = sym.resize((int(big * 1.35), int(big * 1.35)), Image.LANCZOS)
        off = (big - sym.width) // 2
        base.alpha_composite(sym, (off, off)) if off >= 0 else base.paste(
            sym.crop((-off, -off, -off + big, -off + big)), (0, 0), sym.crop((-off, -off, -off + big, -off + big)))
        mask = Image.new('L', (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=int(big * 0.22), fill=255)
        base.putalpha(mask)
        save(base.resize((px, px), Image.LANCZOS), os.path.join(OUT, f'mipmap-{name}', 'ic_launcher.png'))
    # پیش‌نمایش بزرگ
    prev = background(512)
    prev.alpha_composite(symbol(512).resize((680, 680), Image.LANCZOS).crop((84, 84, 596, 596)))
    save(prev, os.path.join(os.path.dirname(OUT), 'preview.png'))
    print('icons ->', OUT)


if __name__ == '__main__':
    main()
