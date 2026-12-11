# Generate calm night wallpaper: indigo sky, stars, aurora, mountains, lake reflection.
import random, math, sys
from PIL import Image, ImageDraw, ImageFilter
W, H = 2560, 1440
HZ = int(H * 0.68)  # horizon / lake line
random.seed(7)
def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
sky = Image.new("RGB", (W, H))
d = ImageDraw.Draw(sky)
for y in range(HZ):
    t = y / HZ
    d.line([(0, y), (W, y)], fill=lerp((11, 10, 28), (40, 32, 74), t ** 1.4))
# stars
for _ in range(900):
    x, y = random.randrange(W), random.randrange(int(HZ * 0.8))
    b = random.randint(70, 200)
    r = 1 if random.random() < 0.93 else 2
    d.ellipse([x, y, x + r, y + r], fill=(b, b, min(255, b + 30)))
# aurora: soft violet/sapphire ribbons
aur = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ad = ImageDraw.Draw(aur)
for band, (col, amp, base, ph) in enumerate([((203, 166, 247), 90, 0.30, 0.0), ((116, 199, 236), 70, 0.38, 1.7), ((180, 150, 245), 55, 0.24, 3.1)]):
    for x in range(0, W, 3):
        yc = H * base + amp * math.sin(x / 420 + ph) + 30 * math.sin(x / 130 + ph * 2)
        for k in range(160):
            a = int(80 * (1 - k / 160) ** 2)
            ad.line([(x, yc - k), (x + 3, yc - k)], fill=col + (a,))
aur = aur.filter(ImageFilter.GaussianBlur(28))
sky = Image.alpha_composite(sky.convert("RGBA"), aur)
# mountains: three misty layers
def ridge(seed, base, rough, col, alpha):
    random.seed(seed)
    pts, y = [], base
    for x in range(0, W + 40, 40):
        y += random.uniform(-rough, rough); y = max(base - 220, min(base + 40, y))
        pts.append((x, y))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(pts + [(W, HZ), (0, HZ)], fill=col + (alpha,))
    return layer
for seed, base, rough, col, alpha in [(1, HZ - 300, 55, (52, 44, 92), 200), (2, HZ - 190, 45, (33, 29, 62), 235), (3, HZ - 90, 30, (20, 18, 40), 255)]:
    sky = Image.alpha_composite(sky, ridge(seed, base, rough, col, alpha))
# mist on top of ridges
mist = Image.new("RGBA", (W, H), (0, 0, 0, 0))
md = ImageDraw.Draw(mist)
for y in range(HZ - 200, HZ):
    md.line([(0, y), (W, y)], fill=(120, 110, 170, int(40 * (y - (HZ - 200)) / 200)))
sky = Image.alpha_composite(sky, mist.filter(ImageFilter.GaussianBlur(20)))
# lake: mirror, darken, blur, ripple lines
top = sky.crop((0, 0, W, HZ))
refl = top.transpose(Image.FLIP_TOP_BOTTOM).crop((0, 0, W, H - HZ)).filter(ImageFilter.GaussianBlur(6))
dark = Image.new("RGBA", refl.size, (10, 9, 24, 120))
refl = Image.alpha_composite(refl, dark)
rd = ImageDraw.Draw(refl)
for _ in range(35):
    y = random.randrange(refl.height); x = random.randrange(W); l = random.randint(60, 300)
    rd.line([(x, y), (x + l, y)], fill=(160, 150, 220, 6))
sky.paste(refl, (0, HZ))
sky.convert("RGB").save(sys.argv[1], quality=95)
