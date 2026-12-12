# Generate the wallpapers for the colour schemes (themes/*.colors).
#   python3 make-themes.py            all four
#   python3 make-themes.py rosepine   one
# To use your own image instead, point `wallpaper =` in themes/<name>.colors at it.
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 2560, 1440
OUT = sys.path[0]


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def vgrad(stops):
    """Vertical gradient. stops: [(pos 0..1, '#hex'), ...] -> float array HxWx3."""
    ys = np.linspace(0, 1, H)
    pos = [p for p, _ in stops]
    cols = np.array([hexrgb(c) for _, c in stops], float)
    col = np.stack([np.interp(ys, pos, cols[:, i]) for i in range(3)], 1)
    return np.repeat(col[:, None, :], W, 1)


def over(img, layer, color, alpha=1.0):
    """Paint `color` onto img (float HxWx3) through mask `layer` (L image or array 0..255)."""
    m = (np.asarray(layer, float) / 255.0 * alpha)[..., None]
    img[:] = img * (1 - m) + np.array(hexrgb(color), float) * m


def ridge_mask(base, amps, seed, blur=0):
    """Mask of everything below a smooth wavy line at height `base` (0..1)."""
    rnd = random.Random(seed)
    xs = np.arange(W)
    y = np.full(W, base * H)
    for amp, period in amps:
        y += amp * np.sin(xs / period * 2 * math.pi + rnd.uniform(0, 6.3))
    m = (np.arange(H)[:, None] >= y[None, :]).astype(np.uint8) * 255
    im = Image.fromarray(m, "L")
    return im.filter(ImageFilter.GaussianBlur(blur)) if blur else im


def glow(cx, cy, r, blur):
    im = Image.new("L", (W, H), 0)
    ImageDraw.Draw(im).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    return im.filter(ImageFilter.GaussianBlur(blur))


def haze(top, bottom, strength):
    """Horizontal band mask fading in from y=top to y=bottom (0..1)."""
    ys = np.clip((np.arange(H) / H - top) / max(bottom - top, 1e-3), 0, 1)
    return np.repeat((ys * 255 * strength)[:, None], W, 1)


def grain(img, amount, seed=1):
    rng = np.random.default_rng(seed)
    img += rng.normal(0, amount, (H, W, 1))


def save(img, name):
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").save(f"{OUT}/{name}.jpg", quality=92)
    print("wrote", name + ".jpg")


def rosepine():
    img = vgrad([(0, "#1d1b2c"), (0.12, "#232136"), (0.55, "#393552"), (0.72, "#5b4a6b"), (1, "#232136")])
    over(img, glow(int(W * 0.68), int(H * 0.42), 520, 160), "#c4a7e7", 0.35)      # moon halo
    over(img, glow(int(W * 0.68), int(H * 0.42), 190, 4), "#f1e4f0", 0.95)        # moon
    over(img, glow(int(W * 0.68) - 60, int(H * 0.42) - 40, 60, 40), "#e0def4", 0.25)
    layers = [(0.60, [(40, 900), (18, 380)], "#6e5f86", 0.9), (0.67, [(55, 1100), (20, 300)], "#4f4468", 1),
              (0.75, [(45, 800), (25, 420)], "#3a3352", 1), (0.84, [(60, 1300), (15, 260)], "#2a263f", 1),
              (0.93, [(40, 1000), (12, 200)], "#1f1d2e", 1)]
    for i, (base, amps, col, a) in enumerate(layers):
        over(img, ridge_mask(base, amps, i + 3, 2), col, a)
        over(img, haze(base - 0.08, base + 0.02, 0.18), "#ea9a97", 1)              # dusty-rose mist between hills
    grain(img, 5)
    save(img, "rosepine")


def tokyonight():
    rnd = random.Random(11)
    img = vgrad([(0, "#16161e"), (0.15, "#1f2335"), (0.6, "#2a2f4f"), (0.66, "#3b3f6b"), (1, "#16161e")])
    HZ = int(H * 0.66)
    for x, y, r, col, a in [(0.25, 0.55, 420, "#bb9af7", 0.35), (0.7, 0.58, 520, "#7aa2f7", 0.35), (0.5, 0.62, 300, "#ff9e64", 0.15)]:
        over(img, glow(int(W * x), int(H * y), r, 220), col, a)
    city = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(city)
    for layer, (shade, hmin, hmax, wmin, wmax, lit) in enumerate([("#2b3050", 140, 380, 60, 140, 0.05), ("#1d2136", 200, 560, 80, 180, 0.12), ("#13151f", 120, 420, 100, 220, 0.18)]):
        x = -40
        while x < W:
            w, h = rnd.randint(wmin, wmax), rnd.randint(hmin, hmax)
            d.rectangle([x, HZ - h, x + w, HZ], fill=hexrgb(shade) + (255,))
            if rnd.random() < 0.25:                                                    # antenna
                d.rectangle([x + w // 2 - 2, HZ - h - 50, x + w // 2 + 2, HZ - h], fill=hexrgb(shade) + (255,))
            for wy in range(HZ - h + 14, HZ - 10, 18):
                for wx in range(x + 10, x + w - 10, 16):
                    if rnd.random() < lit:
                        c = rnd.choice(["#7aa2f7", "#bb9af7", "#7dcfff", "#e0af68", "#c0caf5"])
                        d.rectangle([wx, wy, wx + 7, wy + 9], fill=hexrgb(c) + (230,))
            x += w + rnd.randint(-10, 20)
    arr = np.asarray(city, float)
    m = arr[..., 3:] / 255
    img[:] = img * (1 - m) + arr[..., :3] * m
    # wet street: mirrored, blurred, darkened, with streaks
    top = Image.fromarray(np.clip(img[:HZ], 0, 255).astype(np.uint8))
    refl = np.asarray(top.transpose(Image.FLIP_TOP_BOTTOM).crop((0, 0, W, H - HZ)).filter(ImageFilter.GaussianBlur(9)), float)
    refl = refl * np.linspace(0.55, 0.12, H - HZ)[:, None, None]
    img[HZ:] = refl + np.array(hexrgb("#16161e"), float) * 0.4
    rain = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(rain)
    for _ in range(1400):
        x, y, l = rnd.randrange(W), rnd.randrange(int(H * 0.1), H), rnd.randint(20, 60)
        rd.line([(x, y), (x - l * 0.25, y + l)], fill=rnd.randint(30, 90), width=1)
    over(img, rain, "#a9b1d6", 0.5)
    grain(img, 4)
    save(img, "tokyonight")


def kanagawa():
    rnd = random.Random(5)
    img = vgrad([(0, "#0d0c0c"), (0.3, "#181616"), (0.75, "#1d1c19"), (1, "#12120f")])
    over(img, glow(int(W * 0.72), int(H * 0.36), 170, 3), "#c4746e", 0.85)          # red sun
    over(img, glow(int(W * 0.72), int(H * 0.36), 420, 180), "#c4746e", 0.12)
    # Fuji-like mountain with snow cap
    mt = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mt)
    peak, base_y = (int(W * 0.36), int(H * 0.36)), int(H * 0.74)
    md.polygon([(peak[0] - 90, peak[1]), (peak[0] + 90, peak[1]), (peak[0] + 980, base_y), (peak[0] - 980, base_y)], fill=255)
    over(img, mt.filter(ImageFilter.GaussianBlur(3)), "#2d3a44", 0.9)
    snow = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(snow)
    pts = [(peak[0] - 90, peak[1]), (peak[0] + 90, peak[1]), (peak[0] + 300, peak[1] + 220)]
    for i in range(8, -1, -1):
        pts.append((peak[0] + 300 - i * 75, peak[1] + 220 + (40 if i % 2 else 0)))
    pts.append((peak[0] - 300, peak[1] + 220))
    sd.polygon(pts, fill=255)
    over(img, snow.filter(ImageFilter.GaussianBlur(2)), "#c5c9c5", 0.75)
    over(img, haze(0.55, 0.78, 0.6), "#181616", 1)                                  # mist at the foot
    # waves: banded crests with foam lines
    for i, (base, amp, period, col) in enumerate([(0.74, 26, 520, "#223249"), (0.80, 34, 640, "#1f2a3a"), (0.87, 40, 760, "#1a2230"), (0.94, 30, 560, "#14181f")]):
        m = ridge_mask(base, [(amp, period), (amp * 0.4, period / 3)], 20 + i, 1)
        over(img, m, col, 1)
        edge = np.asarray(m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(3)), float)
        over(img, edge, "#8ba4b0", 0.35)
        for k in range(1, 4):                                                        # inner foam lines
            m2 = ridge_mask(base + k * 0.012, [(amp * 0.9, period), (amp * 0.4, period / 3)], 20 + i, 0)
            e2 = np.asarray(m2.filter(ImageFilter.FIND_EDGES), float)
            over(img, e2, "#a6a69c", 0.12)
    # paper texture
    rng = np.random.default_rng(3)
    fibre = Image.fromarray((rng.random((H // 4, W // 4)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    img += (np.asarray(fibre, float)[..., None] - 128) * 0.05
    grain(img, 6)
    save(img, "kanagawa")


def everforest():
    rnd = random.Random(9)
    img = vgrad([(0, "#232a2e"), (0.12, "#2d353b"), (0.45, "#56635f"), (0.62, "#8a9a7f"), (0.8, "#4f5b52"), (1, "#232a2e")])
    over(img, glow(int(W * 0.6), int(H * 0.45), 600, 260), "#dbbc7f", 0.30)         # dawn light
    # light rays
    rays = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(rays)
    for _ in range(9):
        x = rnd.randint(int(W * 0.35), int(W * 0.85))
        wdt = rnd.randint(40, 140)
        rd.polygon([(x, int(H * 0.15)), (x + wdt, int(H * 0.15)), (x + wdt * 3 - 700, H), (x - 700, H)], fill=rnd.randint(30, 70))
    over(img, rays.filter(ImageFilter.GaussianBlur(40)), "#d3c6aa", 0.5)

    def trees(n, ybase, hmin, hmax, col, alpha, blur, seed):
        r = random.Random(seed)
        im = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(im)
        for _ in range(n):
            x, h = r.randint(-60, W + 60), r.randint(hmin, hmax)
            y0 = ybase + r.randint(-20, 30)
            w = h * 0.28
            d.rectangle([x - 3, y0 - h * 0.1, x + 3, y0 + 40], fill=255)
            for t in range(7):                                                       # stacked tiers
                ty = y0 - h + t * h / 7.5
                tw = w * (0.25 + t / 7)
                d.polygon([(x, ty), (x - tw, ty + h / 4), (x + tw, ty + h / 4)], fill=255)
        over(img, im.filter(ImageFilter.GaussianBlur(blur)), col, alpha)

    trees(70, int(H * 0.66), 160, 300, "#6f7f70", 0.55, 3, 1)
    over(img, haze(0.5, 0.7, 0.35), "#d3c6aa", 1)
    trees(45, int(H * 0.76), 260, 460, "#3d4a43", 0.9, 1.5, 2)
    over(img, haze(0.65, 0.85, 0.25), "#a7c080", 1)
    trees(18, int(H * 0.98), 520, 820, "#1e2427", 1, 6, 3)                          # near, out of focus
    grain(img, 4)
    save(img, "everforest")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["rosepine", "tokyonight", "kanagawa", "everforest"]:
        globals()[name]()
