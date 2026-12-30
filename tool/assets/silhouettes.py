"""Filled silhouettes for the wooden figures: python3 silhouettes.py FONT.ttf OUT.json (glyphs.json is the list)."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from fontTools.ttLib import TTFont
FONT, OUT = sys.argv[1:3]
N, M = 640, 120
f = ImageFont.truetype(FONT, N); tt = TTFont(FONT); upm = tt['head'].unitsPerEm; cmap = tt.getBestCmap(); hmtx = tt['hmtx']
def trace(m):
    """Boundary loops of a binary mask as pixel-corner polygons."""
    m = np.pad(m, 1); E = {}
    for y, x in zip(*np.nonzero(m)):
        for cond, a, b in ((m[y - 1, x], (x, y), (x + 1, y)), (m[y, x + 1], (x + 1, y), (x + 1, y + 1)), (m[y + 1, x], (x + 1, y + 1), (x, y + 1)), (m[y, x - 1], (x, y + 1), (x, y))):
            if not cond: E.setdefault(a, []).append(b)
    loops = []
    while E:
        s = next(iter(E)); p = s; L = []
        while p in E:
            L.append(p); q = E[p].pop()
            if not E[p]: del E[p]
            p = q
        loops.append(np.array(L, float) - 1)
    return loops
out = {}
for name, (code, _) in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'glyphs.json'))).items():
    if int(code, 16) not in cmap: print('missing', name, code); continue
    S = int(N * 1.6) + 2 * M; im = Image.new('L', (S, S)); ImageDraw.Draw(im).text((M, M + N), chr(int(code, 16)), 255, font=f, anchor='ls')
    im = im.point(lambda v: 255 * (v > 127)).resize((S // 2, S // 2), Image.NEAREST)
    for k in (3, 7, 13, 21, 31):   # smallest gap closing that produces a solid figure
        d = im.filter(ImageFilter.MaxFilter(k)); ImageDraw.floodfill(d, (0, 0), 128); a = np.array(d) != 128
        e = Image.fromarray((a * 255).astype('uint8')).filter(ImageFilter.MinFilter(max(1, k - 2))); a = np.array(e) > 127
        ink = (np.array(im) > 127).sum()
        if a.sum() > ink * 1.45: break
    loops = []
    for L in trace(a):
        ar = abs(np.sum(L[:, 0] * np.roll(L[:, 1], 1) - np.roll(L[:, 0], 1) * L[:, 1])) / 2
        if ar < 60: continue
        w = 7; P = np.concatenate([L[-w:], L, L[:w]]); s = np.stack([np.convolve(P[:, i], np.ones(w) / w, 'same')[w:-w] for i in (0, 1)], 1)[::4]
        adv = hmtx[cmap[int(code, 16)]][0] / upm
        loops.append([[round((x * 2 - M) / N - adv / 2, 4), round((M + N - y * 2) / N, 4)] for x, y in s])
    out[name] = loops; 
json.dump(out, open(OUT, 'w'), separators=(',', ':')); print(len(out))
