# -*- coding: utf-8 -*-
"""Generates grayscale foliage atlas (tinted per-tree via vertex/multimesh colour).
Layout 4 cols x 3 rows of 256 px cells:
  0 broadleaf, 1 broadleaf dark, 2 blossom cluster, 3 fine acacia leaves
  4 palm frond, 5 fan frond, 6 cypress spray, 7 banana leaf
  8 grass blades, 9 paddy clump, 10 wildflower, 11 bush/hedge leaves
Output: assets/world/foliage_atlas.png (RGBA)
"""
import random, math
from PIL import Image, ImageDraw, ImageFilter

S = 256
rnd = random.Random(4417)

def new_cell():
    return Image.new('RGBA', (S, S), (255, 255, 255, 0))

def leaf_poly(cx, cy, length, width, ang):
    # pointed oval polygon around (cx,cy), rotated by ang
    pts = []
    n = 8
    for i in range(n + 1):
        t = i / n
        x = (t - 0.5) * length
        w = width * math.sin(math.pi * t) ** 0.8
        pts.append((x, w))
    for i in range(n, -1, -1):
        t = i / n
        x = (t - 0.5) * length
        w = -width * math.sin(math.pi * t) ** 0.8
        pts.append((x, w))
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]

def draw_leaf(d, cx, cy, length, width, ang, shade, alpha=255):
    col = (int(shade), int(shade), int(shade * 0.98), alpha)
    d.polygon(leaf_poly(cx, cy, length, width, ang), fill=col)
    # midrib
    ca, sa = math.cos(ang), math.sin(ang)
    d.line([(cx - ca * length * 0.42, cy - sa * length * 0.42), (cx + ca * length * 0.42, cy + sa * length * 0.42)],
           fill=(int(shade * 0.72), int(shade * 0.74), int(shade * 0.7), alpha), width=max(1, int(width * 0.12)))

def cluster(img, n, area, size_rng, width_rng, twig=True, dark_bias=0.0, blur=False):
    d = ImageDraw.Draw(img)
    cx0, cy0, rad = area
    if twig:
        for k in range(7):
            a = rnd.random() * math.tau
            r0 = rad * rnd.uniform(0.05, 0.3)
            r1 = rad * rnd.uniform(0.6, 0.95)
            d.line([(cx0 + math.cos(a) * r0, cy0 + math.sin(a) * r0), (cx0 + math.cos(a) * r1, cy0 + math.sin(a) * r1)],
                   fill=(90, 88, 82, 255), width=rnd.randint(3, 6))
    for i in range(n):
        a = rnd.random() * math.tau
        r = rad * (rnd.random() ** 0.62) * 0.95
        cx = cx0 + math.cos(a) * r
        cy = cy0 + math.sin(a) * r * 0.9
        ang = rnd.random() * math.tau
        ln = rnd.uniform(*size_rng)
        wd = rnd.uniform(*width_rng)
        # brighter toward top-left (light from above)
        light = 0.72 + 0.32 * max(0.0, -(cy - cy0) / rad * 0.5 - (cx - cx0) / rad * 0.25) + rnd.uniform(-0.16, 0.18) - dark_bias
        shade = max(0.25, min(1.0, light)) * 255
        draw_leaf(d, cx, cy, ln, wd, ang, shade)

# 0 broadleaf
c = new_cell(); cluster(c, 240, (128, 128, 112), (34, 56), (11, 18)); 
# 1 broadleaf dark/dense
c = new_cell(); cluster(c, 330, (128, 128, 116), (28, 46), (9, 15), dark_bias=0.16)

# 2 blossom cluster: many small round 5-petal flowers + small leaves
c = new_cell(); d = ImageDraw.Draw(c)
for i in range(60):
    a = rnd.random() * math.tau; r = 112 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r
    draw_leaf(d, cx, cy, rnd.uniform(22, 34), rnd.uniform(7, 11), rnd.random() * math.tau, rnd.uniform(0.42, 0.62))
for i in range(170):
    a = rnd.random() * math.tau; r = 110 * (rnd.random() ** 0.58)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r
    rr = rnd.uniform(5.5, 9.5); shade = rnd.uniform(0.78, 1.0) * 255
    for p in range(5):
        pa = p * math.tau / 5 + i * 0.7
        px = cx + math.cos(pa) * rr * 0.8; py = cy + math.sin(pa) * rr * 0.8
        d.ellipse([px - rr * 0.62, py - rr * 0.62, px + rr * 0.62, py + rr * 0.62], fill=(int(shade), int(shade * 0.96), int(shade * 0.98), 255))
    d.ellipse([cx - rr * 0.3, cy - rr * 0.3, cx + rr * 0.3, cy + rr * 0.3], fill=(int(shade * 0.7), int(shade * 0.7), int(shade * 0.7), 255))

# 3 fine acacia / gulmohar feathery leaves + small flower dots
c = new_cell(); cluster(c, 520, (128, 126, 112), (12, 24), (4, 8), twig=False)
d = ImageDraw.Draw(c)
for i in range(50):
    a = rnd.random() * math.tau; r = 108 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r
    rr = rnd.uniform(4, 7)
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(255, 210, 190, 255))

# 4 palm frond: diagonal rib from bottom-left to top-right with narrow leaflets
def palm_frond():
    c = new_cell(); d = ImageDraw.Draw(c)
    x0, y0 = 22, 232; x1, y1 = 236, 22
    steps = 40
    for i in range(steps + 1):
        t = i / steps
        cx = x0 + (x1 - x0) * t; cy = y0 + (y1 - y0) * t
        # rib bends slightly
        cy += math.sin(t * math.pi) * 18
        ll = 66 * math.sin(math.pi * (0.08 + 0.88 * t)) + 12
        for s in (-1, 1):
            ang = math.atan2(y1 - y0, x1 - x0) + s * (1.02 - 0.25 * t)
            shade = rnd.uniform(0.62, 0.95) * 255 * (1.0 - 0.12 * s)
            d.line([(cx, cy), (cx + math.cos(ang) * ll, cy + math.sin(ang) * ll)], fill=(int(shade), int(shade), int(shade), 255), width=5)
    d.line([(x0, y0), (x1 + 4, y1)], fill=(120, 120, 112, 255), width=5)
    return c
c = palm_frond()

# 5 fan palm frond: fan of pointed segments radiating upward from bottom centre
c = new_cell(); d = ImageDraw.Draw(c)
for i in range(34):
    ang = -math.pi / 2 + (i / 33 - 0.5) * 2.35 + rnd.uniform(-0.03, 0.03)
    ln = rnd.uniform(105, 188) * (1.0 - 0.25 * abs(i / 33 - 0.5) * 1.4)
    bx, by = 128 + rnd.uniform(-8, 8), 246
    ex, ey = bx + math.cos(ang) * ln, by + math.sin(ang) * ln
    shade = rnd.uniform(0.62, 0.96) * 255
    # narrow pointed segment polygon
    nx, ny = -math.sin(ang), math.cos(ang)
    w = rnd.uniform(7, 11)
    pts = [(bx + nx * 2, by + ny * 2), (ex + nx * w * 0.35, ey + ny * w * 0.35), (ex, ey), (ex - nx * w * 0.35, ey - ny * w * 0.35), (bx - nx * 2, by - ny * 2)]
    d.polygon(pts, fill=(int(shade), int(shade), int(shade), 255))
d.line([(128, 250), (128, 190)], fill=(110, 110, 104, 255), width=6)

# 6 cypress / columnar spray: vertical dense small leaves
c = new_cell()
d = ImageDraw.Draw(c)
for k in range(5):
    x = 48 + k * 40
    for i in range(90):
        t = rnd.random()
        cx = x + rnd.uniform(-22, 22) * (1.0 - abs(t - 0.5) * 0.8)
        cy = 12 + t * 232
        ang = -math.pi / 2 + rnd.uniform(-0.9, 0.9)
        shade = (0.58 + 0.4 * (1 - t) + rnd.uniform(-0.12, 0.12)) * 255
        draw_leaf(d, cx, cy, rnd.uniform(18, 34), rnd.uniform(7, 12), ang, max(60, min(255, shade)))

# 7 banana leaf: big paddle
c = new_cell(); d = ImageDraw.Draw(c)
def banana_leaf(cx, cy, length, width, ang, shade):
    ca, sa = math.cos(ang), math.sin(ang)
    pts_l, pts_r = [], []
    n = 16
    for i in range(n + 1):
        t = i / n
        w = width * (math.sin(math.pi * (0.06 + 0.92 * t)) ** 0.55)
        # slight tear notches
        if 2 < i < n - 1 and i % 4 == 0:
            w *= 0.72
        pts_l.append((t * length, w)); pts_r.append((t * length, -w * 0.96))
    poly = pts_l + pts_r[::-1]
    col = (int(shade), int(shade), int(shade), 255)
    d.polygon([(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in poly], fill=col)
    d.line([(cx, cy), (cx + ca * length, cy + sa * length)], fill=(int(shade * 0.72), int(shade * 0.74), int(shade * 0.68), 255), width=4)
for (ang, ln, wd, sh, ox, oy) in [(-2.5, 215, 52, 0.92, 96, 242), (-1.9, 190, 46, 0.8, 118, 246), (-1.15, 200, 48, 0.88, 140, 246), (-0.55, 190, 44, 0.76, 160, 242), (-2.9, 160, 36, 0.7, 78, 240)]:
    banana_leaf(ox, oy, ln, wd, ang, sh * 255)

# 8 grass blades (tuft, bottom rooted)
c = new_cell(); d = ImageDraw.Draw(c)
for i in range(68):
    bx = rnd.uniform(40, 216); ang = -math.pi / 2 + rnd.uniform(-0.55, 0.55)
    ln = rnd.uniform(110, 236)
    col = int(rnd.uniform(0.55, 1.0) * 255)
    pts = [(bx - 3, 256)]
    for k in range(1, 7):
        t = k / 6
        bend = t * t * rnd.uniform(-1, 1) * 26
        pts.append((bx + math.cos(ang) * ln * t + bend, 256 + math.sin(ang) * ln * t))
        pts.append((bx + math.cos(ang) * ln * t + bend + 3 * (1 - t * 0.7), 256 + math.sin(ang) * ln * t))
    pts.append((bx + 3, 256))
    d.polygon(pts, fill=(col, col, int(col * 0.95), 255))

# 9 paddy clump: slender upright blades, slightly drooping tips
c = new_cell(); d = ImageDraw.Draw(c)
for i in range(90):
    bx = rnd.uniform(60, 196); ang = -math.pi / 2 + rnd.uniform(-0.3, 0.3)
    ln = rnd.uniform(150, 240)
    col = int(rnd.uniform(0.6, 1.0) * 255)
    dx = math.cos(ang) * ln; dy = math.sin(ang) * ln
    droop = rnd.uniform(18, 48)
    pts = [(bx - 3, 256), (bx + dx * 0.55 - 3, 256 + dy * 0.6), (bx + dx + droop - 1, 256 + dy * 0.94), (bx + dx + droop + 2, 256 + dy * 0.98), (bx + dx * 0.55 + 3, 256 + dy * 0.6), (bx + 3, 256)]
    d.polygon(pts, fill=(col, col, int(col * 0.92), 255))

# 10 wildflower patch
c = new_cell(); cluster(c, 130, (128, 132, 108), (16, 30), (5, 9))
d = ImageDraw.Draw(c)
for i in range(36):
    a = rnd.random() * math.tau; r = 110 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r; rr = rnd.uniform(5, 10)
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(255, 250, 235, 255))
    d.ellipse([cx - rr * 0.35, cy - rr * 0.35, cx + rr * 0.35, cy + rr * 0.35], fill=(255, 200, 90, 255))

# 11 bush / hedge leaves (dense rounded)
c = new_cell(); cluster(c, 300, (128, 136, 106), (22, 38), (9, 15), twig=False, dark_bias=0.05)

# compose 4x3 atlas
atlas = Image.new('RGBA', (S * 4, S * 3), (255, 255, 255, 0))
for i, cell_img in enumerate([c0 for c0 in []]):
    pass
# regenerate references in order (cells were reassigned); rebuild list explicitly
cells = []
# cell 0
im = new_cell(); cluster(im, 240, (128, 128, 112), (34, 56), (11, 18)); cells.append(im)
im = new_cell(); cluster(im, 330, (128, 128, 116), (28, 46), (9, 15), dark_bias=0.16); cells.append(im)
im = new_cell(); d = ImageDraw.Draw(im)
for i in range(60):
    a = rnd.random() * math.tau; r = 112 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r
    draw_leaf(d, cx, cy, rnd.uniform(22, 34), rnd.uniform(7, 11), rnd.random() * math.tau, rnd.uniform(0.42, 0.62))
for i in range(170):
    a = rnd.random() * math.tau; r = 110 * (rnd.random() ** 0.58)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r
    rr = rnd.uniform(5.5, 9.5); shade = rnd.uniform(0.78, 1.0) * 255
    for p in range(5):
        pa = p * math.tau / 5 + i * 0.7
        px = cx + math.cos(pa) * rr * 0.8; py = cy + math.sin(pa) * rr * 0.8
        d.ellipse([px - rr * 0.62, py - rr * 0.62, px + rr * 0.62, py + rr * 0.62], fill=(int(shade), int(shade * 0.96), int(shade * 0.98), 255))
    d.ellipse([cx - rr * 0.3, cy - rr * 0.3, cx + rr * 0.3, cy + rr * 0.3], fill=(int(shade * 0.7), int(shade * 0.7), int(shade * 0.7), 255))
cells.append(im)
im = new_cell(); cluster(im, 520, (128, 126, 112), (12, 24), (4, 8), twig=False); d = ImageDraw.Draw(im)
for i in range(50):
    a = rnd.random() * math.tau; r = 108 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r; rr = rnd.uniform(4, 7)
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(255, 210, 190, 255))
cells.append(im)
# 4 palm
im = new_cell(); d = ImageDraw.Draw(im)
x0, y0 = 22, 232; x1, y1 = 236, 22
for i in range(41):
    t = i / 40; cx = x0 + (x1 - x0) * t; cy = y0 + (y1 - y0) * t + math.sin(t * math.pi) * 18
    ll = 66 * math.sin(math.pi * (0.08 + 0.88 * t)) + 12
    for s in (-1, 1):
        ang = math.atan2(y1 - y0, x1 - x0) + s * (1.02 - 0.25 * t)
        shade = int(rnd.uniform(0.62, 0.95) * 255 * (1.0 - 0.12 * s))
        d.line([(cx, cy), (cx + math.cos(ang) * ll, cy + math.sin(ang) * ll)], fill=(shade, shade, shade, 255), width=5)
d.line([(x0, y0), (x1 + 4, y1)], fill=(120, 120, 112, 255), width=5)
cells.append(im)
# 5 fan
im = new_cell(); d = ImageDraw.Draw(im)
for i in range(34):
    ang = -math.pi / 2 + (i / 33 - 0.5) * 2.35 + rnd.uniform(-0.03, 0.03)
    ln = rnd.uniform(105, 188) * (1.0 - 0.25 * abs(i / 33 - 0.5) * 1.4)
    bx, by = 128 + rnd.uniform(-8, 8), 246
    ex, ey = bx + math.cos(ang) * ln, by + math.sin(ang) * ln
    shade = int(rnd.uniform(0.62, 0.96) * 255)
    nx, ny = -math.sin(ang), math.cos(ang); w = rnd.uniform(7, 11)
    d.polygon([(bx + nx * 2, by + ny * 2), (ex + nx * w * 0.35, ey + ny * w * 0.35), (ex, ey), (ex - nx * w * 0.35, ey - ny * w * 0.35), (bx - nx * 2, by - ny * 2)], fill=(shade, shade, shade, 255))
cells.append(im)
# 6 cypress
im = new_cell(); d = ImageDraw.Draw(im)
for k in range(5):
    x = 48 + k * 40
    for i in range(90):
        t = rnd.random(); cx = x + rnd.uniform(-22, 22) * (1.0 - abs(t - 0.5) * 0.8); cy = 12 + t * 232
        ang = -math.pi / 2 + rnd.uniform(-0.9, 0.9); shade = (0.58 + 0.4 * (1 - t) + rnd.uniform(-0.12, 0.12)) * 255
        draw_leaf(d, cx, cy, rnd.uniform(18, 34), rnd.uniform(7, 12), ang, max(60, min(255, shade)))
cells.append(im)
# 7 banana
im = new_cell(); d = ImageDraw.Draw(im)
def banana_leaf2(cx, cy, length, width, ang, shade):
    ca, sa = math.cos(ang), math.sin(ang); n = 16
    pl, pr = [], []
    for i in range(n + 1):
        t = i / n; w = width * (math.sin(math.pi * (0.06 + 0.92 * t)) ** 0.55)
        if 2 < i < n - 1 and i % 4 == 0: w *= 0.72
        pl.append((t * length, w)); pr.append((t * length, -w * 0.96))
    d.polygon([(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pl + pr[::-1]], fill=(int(shade), int(shade), int(shade), 255))
    d.line([(cx, cy), (cx + ca * length, cy + sa * length)], fill=(int(shade * 0.72), int(shade * 0.74), int(shade * 0.68), 255), width=4)
for (ang, ln, wd, sh, ox, oy) in [(-2.5, 215, 52, 0.92, 96, 242), (-1.9, 190, 46, 0.8, 118, 246), (-1.15, 200, 48, 0.88, 140, 246), (-0.55, 190, 44, 0.76, 160, 242), (-2.9, 160, 36, 0.7, 78, 240)]:
    banana_leaf2(ox, oy, ln, wd, ang, sh * 255)
cells.append(im)
# 8 grass
im = new_cell(); d = ImageDraw.Draw(im)
for i in range(68):
    bx = rnd.uniform(40, 216); ang = -math.pi / 2 + rnd.uniform(-0.55, 0.55); ln = rnd.uniform(110, 236)
    col = int(rnd.uniform(0.55, 1.0) * 255)
    pts = [(bx - 3, 256)]
    for k in range(1, 7):
        t = k / 6; bend = t * t * rnd.uniform(-1, 1) * 26
        pts.append((bx + math.cos(ang) * ln * t + bend, 256 + math.sin(ang) * ln * t))
        pts.append((bx + math.cos(ang) * ln * t + bend + 3 * (1 - t * 0.7), 256 + math.sin(ang) * ln * t))
    pts.append((bx + 3, 256))
    d.polygon(pts, fill=(col, col, int(col * 0.95), 255))
cells.append(im)
# 9 paddy
im = new_cell(); d = ImageDraw.Draw(im)
for i in range(90):
    bx = rnd.uniform(60, 196); ang = -math.pi / 2 + rnd.uniform(-0.3, 0.3); ln = rnd.uniform(150, 240)
    col = int(rnd.uniform(0.6, 1.0) * 255)
    dx = math.cos(ang) * ln; dy = math.sin(ang) * ln; droop = rnd.uniform(18, 48)
    pts = [(bx - 3, 256), (bx + dx * 0.55 - 3, 256 + dy * 0.6), (bx + dx + droop - 1, 256 + dy * 0.94), (bx + dx + droop + 2, 256 + dy * 0.98), (bx + dx * 0.55 + 3, 256 + dy * 0.6), (bx + 3, 256)]
    d.polygon(pts, fill=(col, col, int(col * 0.92), 255))
cells.append(im)
# 10 wildflower
im = new_cell(); cluster(im, 130, (128, 132, 108), (16, 30), (5, 9)); d = ImageDraw.Draw(im)
for i in range(36):
    a = rnd.random() * math.tau; r = 110 * (rnd.random() ** 0.6)
    cx = 128 + math.cos(a) * r; cy = 128 + math.sin(a) * r; rr = rnd.uniform(5, 10)
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(255, 250, 235, 255))
    d.ellipse([cx - rr * 0.35, cy - rr * 0.35, cx + rr * 0.35, cy + rr * 0.35], fill=(255, 200, 90, 255))
cells.append(im)
# 11 bush
im = new_cell(); cluster(im, 300, (128, 136, 106), (22, 38), (9, 15), twig=False, dark_bias=0.05); cells.append(im)

atlas = Image.new('RGBA', (S * 4, S * 3), (255, 255, 255, 0))
for i, cimg in enumerate(cells):
    atlas.paste(cimg, ((i % 4) * S, (i // 4) * S))
# bleed opaque-ish edges slightly? alpha scissor atlas fine as is
atlas.save('assets/world/foliage_atlas.png')
prev = Image.new('RGB', atlas.size, (40, 60, 40)); prev.paste(atlas, (0, 0), atlas)
prev.resize((512, 384)).save('.work/world_dl/foliage_preview.jpg', quality=85)
print('foliage_atlas', atlas.size)
