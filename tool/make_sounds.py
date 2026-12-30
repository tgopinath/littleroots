"""Synthesises every sound in LittleRoots (original, no samples): python3 tool/make_sounds.py. Needs numpy and macOS afconvert for the long loops."""
import os, subprocess, wave
import numpy as np
R = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets/audio'); os.makedirs(R, exist_ok=True)
SR = 22050; rng = np.random.default_rng(7); T = lambda s: np.arange(int(SR * s)) / SR
def save(n, x, peak=.5, loop=False):
    x = x / max(1e-9, np.abs(x).max()) * peak; p = os.path.join(R, n + '.wav')
    if not loop: k = 60; x[:k] *= np.linspace(0, 1, k); x[-400:] *= np.linspace(1, 0, 400)
    with wave.open(p, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
    if loop: subprocess.run(['afconvert', '-f', 'm4af', '-d', 'aac', '-b', '64000', p, p[:-3] + 'm4a'], check=True); os.remove(p)
def noise(s, lo, hi):
    n = int(SR * s); f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / SR); f *= np.exp(-(np.log((q + 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 2) ** 2); x = np.fft.irfft(f, n); return x / np.abs(x).max()
modes = lambda f, t, m: sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in m)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
wood = lambda f, s=.22: modes(f, T(s), [(1, 1, 38), (2.7, .5, 60), (5.1, .25, 90)]) + noise(s, 800, 4000) * np.exp(-T(s) * 160) * .5
bell = lambda f, s=1.4: modes(f, T(s), [(1, 1, 3), (2.76, .5, 5), (5.4, .25, 9), (8.9, .1, 14)])
def drum(f, s=.5): t = T(s); return np.sin(2 * np.pi * (f * t + 9 * (1 - np.exp(-t * 30)) / 2)) * np.exp(-t * 11) + noise(s, 300, 3000) * np.exp(-t * 70) * .35
save('place', wood(420), .35); save('tap', wood(760, .12), .22); save('paper', noise(.35, 2500, 9000) * np.interp(T(.35), [0, .05, .15, .2, .35], [0, 1, .3, .7, 0]), .16)
save('wood', np.concatenate([wood(520), wood(520), wood(520)])); save('bell', bell(1318)); save('drum', np.concatenate([drum(95, .3), drum(95)]))
sh = noise(.9, 4000, 10000); save('shaker', sh * (np.sin(2 * np.pi * 4.4 * T(.9)) ** 2) ** 3, .4)
save('drum_loud', drum(90), .85); save('drum_soft', drum(90), .1); save('bell_loud', bell(1046), .8); save('bell_soft', bell(1046), .08)
save('tabla_hi', modes(330, T(.5), [(1, 1, 12), (2, .6, 14), (3, .4, 16)]) + noise(.5, 1500, 6000) * np.exp(-T(.5) * 120) * .4); save('tabla_lo', drum(75, .7), .7)
for i, m in enumerate((72, 74, 76, 77, 79, 81, 83, 84)): save('x%d' % i, modes(hz(m), T(1.0), [(1, 1, 5), (3.93, .35, 14), (9.2, .1, 30)]) + noise(1.0, 1500, 5000) * np.exp(-T(1.0) * 200) * .15, .5)
for i in range(13):
    f = hz(60 + i); t = T(1.4); save('p%d' % i, sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0004 * k * k) * t) * np.exp(-t * (2.2 + k * .9)) / k ** 1.5 for k in range(1, 9)) * np.minimum(1, t * 300), .5)
def looped(x, k): y = x[k:].copy(); w = np.linspace(0, 1, k); y[-k:] = y[-k:] * np.sqrt(1 - w) + x[:k] * np.sqrt(w); return y
s = 14.; t = T(s); K = SR * 2
r = noise(s, 700, 9000) * .5 + noise(s, 200, 900) * .25
for _ in range(420): p = rng.integers(0, len(r) - 900); r[p:p + 900] += np.sin(2 * np.pi * rng.uniform(1800, 4200) * T(1)[:900]) * np.exp(-T(1)[:900] * 170) * rng.uniform(.05, .3)
save('rain', looped(r, K), .3, True)
sw = .5 - .5 * np.cos(2 * np.pi * t / 6.); save('ocean', looped(noise(s, 250, 3500) * (.12 + sw ** 2.2) + noise(s, 60, 300) * .3 * (.3 + sw), K), .35, True)
b = noise(s, 200, 1200) * .02
for st in (.8, 2.9, 4.1, 6.6, 8.2, 9.9, 11.8):
    f0 = rng.uniform(2300, 3900); n = rng.integers(2, 6)
    for j in range(n):
        d = rng.uniform(.07, .16); u = T(d); p = int((st + j * .2) * SR); f = f0 * (1 + .18 * np.sin(np.pi * u / d) * (1 if j % 2 else -1)); c = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * u / d) ** 2 * rng.uniform(.3, .8); b[p:p + len(c)] += c[:len(b) - p]
save('birds', looped(b, K), .22, True)
po = noise(4., 350, 2600) * .5; tt = T(4.)
for _ in range(160): p = rng.integers(0, len(po) - 1600); u = T(1)[:1600]; po[p:p + 1600] += np.sin(2 * np.pi * (rng.uniform(350, 900) * u + 900 * u * u)) * np.exp(-u * 60) * rng.uniform(.1, .5)
save('pour', looped(po, SR // 2), .28, True)
print(len(os.listdir(R)))
