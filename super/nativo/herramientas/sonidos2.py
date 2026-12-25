"""Efectos de la segunda tanda (sonidos3.dat) y tres temas originales para la radio del súper (musica.dat)."""
import json, os, struct, subprocess
import numpy as np, zstandard
from scipy.signal import butter, sosfilt
R = 24000; g = np.random.default_rng(5); T = lambda s: np.arange(int(R * s)) / R; ru = lambda s: g.standard_normal(int(R * s)); AQUI = os.path.dirname(os.path.abspath(__file__)) + '/../datos/'
def f(x, a, b=None): return sosfilt(butter(2, a if b is None else [a, b], 'low' if b is None else 'band', fs=R, output='sos'), x)
def env(t, d, a=.003): return np.minimum(t / a, 1) * np.exp(-t / d)
def barre(t, a, b, d): return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-t / d)) / R)
def junta(*p):
    y = np.zeros(max(int(o * R) + len(x) for o, x in p))
    for o, x in p: y[int(o * R):int(o * R) + len(x)] += x
    return y
def camp(fr, d, s): t = T(s); return sum(np.sin(2 * np.pi * q * t) * env(t, d * k, .001) * v for q, k, v in ((fr, 1, 1), (fr * 2.76, .6, .5), (fr * 5.4, .35, .3), (fr * 8.9, .2, .15)))
def vidrio(): return junta((0, f(ru(.3), 2500, 9000) * env(T(.3), .03, .0005) * 2), *[(g.random() * .35, camp(1800 + g.random() * 4200, .05, .25) * (.2 + g.random() * .5)) for _ in range(16)])
def destapa(): return junta((0, f(ru(.06), 1500, 6000) * env(T(.06), .01) * 1.5), (.05, barre(T(.12), 300, 900, .03) * env(T(.12), .03)), (.09, f(ru(.6), 4000, 10000) * env(T(.6), .2, .02) * .5))
def traga(): return junta(*[(o, barre(T(.16), 180, 420, .05) * np.sin(np.pi * T(.16) / .16) + f(ru(.16), 300, 1200) * .15) for o in (0, .3, .62)])
def come(): return junta(*[(o, f(ru(.1), 900, 5000) * (g.random(20) > .4).repeat(120)[:2400] * env(T(.1), .05) * v) for o, v in ((0, 1.2), (.17, .9), (.36, 1), (.55, .7))])
def silbido(): t = T(.55); return np.sin(2 * np.pi * np.cumsum(1500 + 900 * np.where(t < .25, np.sin(np.pi * t / .25), 1.1 * (t - .25) / .3)) / R) * np.sin(np.pi * t / .55) ** .5 * .6 + f(ru(.55), 1500, 4000) * .06
def palma(): return f(ru(.25), 700, 4500) * env(T(.25), .025, .0005) * 2 + f(ru(.25), 900) * env(T(.25), .04) * 1.2
def lento(): t = T(1.3); return barre(t, 420, 48, .22) * np.exp(-t / .5) + f(ru(1.3), 700) * np.exp(-t / .3) * .5 + np.sin(2 * np.pi * 52 * t) * np.exp(-((t - .5) / .12) ** 2) + np.sin(2 * np.pi * 52 * t) * np.exp(-((t - .95) / .12) ** 2) * .8
def lata(): return camp(740 + g.random() * 60, .09, .4) + f(ru(.4), 1500, 7000) * env(T(.4), .015, .0005) * 1.2
def bip(): t = T(.09); return np.sign(np.sin(2 * np.pi * np.cumsum(1300 - 7000 * t) / R)) * env(t, .04) * .35
def foto(): return junta((0, f(ru(.05), 2000, 8000) * env(T(.05), .008) * 1.6), (.07, f(ru(.05), 1200, 6000) * env(T(.05), .012) * 1.3), (.16, np.sin(2 * np.pi * np.cumsum(500 + 1500 * T(.7)) / R) * .06 * np.sin(np.pi * T(.7) / .7) + f(ru(.7), 900, 3000) * .12 * np.sin(np.pi * T(.7) / .7)))
def rodillo(): t = T(.3); return f(ru(.3), 300, 2200) * np.sin(np.pi * t / .3) * (.7 + .3 * np.sin(2 * np.pi * 24 * t))
def madera(): return junta(*[(o, f(ru(.18), 350, 2400) * env(T(.18), .03) * v + barre(T(.18), 420, 240, .04) * env(T(.18), .05) * v * .6) for o, v in ((0, 1), (.06, .5))])
def muta(): t = T(1.8); return np.tanh(2 * np.sin(2 * np.pi * np.cumsum(90 + 60 * np.sin(2 * np.pi * 5 * t) + 160 * t) / R + 3 * np.sin(2 * np.pi * 41 * t))) * np.sin(np.pi * t / 1.8) + f(ru(1.8), 200, 900) * .6 * np.sin(np.pi * t / 1.8)
def fantasma(): t = T(1.6); return sum(np.sin(2 * np.pi * np.cumsum(q * (1 + .03 * np.sin(2 * np.pi * (4 + i) * t)) * (1 - .25 * t / 1.6)) / R) for i, q in enumerate((311, 370, 466, 554))) * np.sin(np.pi * t / 1.6) ** 1.5 * .3 + f(ru(1.6), 500, 2500) * np.sin(np.pi * t / 1.6) ** 2 * .7
def telefono(): return junta(*[(o + i * .045, camp(q, .12, .3) * .5) for o in (0, 1.2) for i in range(16) for q in (1050 if i % 2 else 1240,)])
def bestia(): t = T(2.8); p = 2 * np.pi * np.cumsum(44 + 10 * np.sin(2 * np.pi * 1.1 * t) + 26 * np.exp(-((t - .8) / .5) ** 2)) / R; return np.tanh(2.5 * (f(np.sign(np.sin(p)) + .5 * np.sin(p * 2.02), 60, 620) + f(ru(2.8), 90, 420) * .8)) * np.minimum(t / .25, 1) * np.minimum((2.8 - t) / 1.1, 1) + barre(t, 70, 30, .5) * np.exp(-t / .9) * .8
def empaca(nom, d):
    cab, dat, off = {}, [], 0
    for k, b in d.items(): cab[k] = [off, len(b)]; dat.append(b); off += len(b)
    h = json.dumps(cab, ensure_ascii=False).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(dat); z = zstandard.ZstdCompressor(level=19).compress(raw); open(AQUI + nom + '.dat', 'wb').write(struct.pack('<I', len(raw)) + z); print(nom, len(z) // 1024, 'KB', list(cab))
o = {}
for n in (vidrio, destapa, traga, come, silbido, palma, lento, lata, bip, foto, rodillo, madera, muta, fantasma, telefono, bestia): x = n(); o[n.__name__] = (x / abs(x).max() * .72 * 32767).astype('<i2').tobytes()
empaca('sonidos3', o)

# ---------- música: melodías propias, tocadas por instrumentos sintetizados ----------
H = lambda m: 440 * 2 ** ((m - 69) / 12)
def fuelle(m, d, v=1.): t = T(d); q = H(m); w = sum(sum(np.sin(2 * np.pi * q * k * (1 + dt) * t + k) / k ** 1.15 for k in range(1, 9)) for dt in (-.0018, .0022)); return f(w, 3200) * np.minimum(t / .025, 1) * np.minimum((d - t) / .04, 1) * (1 + .1 * np.sin(2 * np.pi * 5.5 * t)) * v * .3
def piano(m, d, v=1.): t = T(d); q = H(m); return sum(np.sin(2 * np.pi * q * k * (1 + .0004 * k * k) * t) * np.exp(-t * (1.6 + k * 1.1)) / k ** 1.3 for k in range(1, 8)) * np.minimum(t / .002, 1) * np.minimum((d - t) / .02, 1) * v * .6
def contra(m, d, v=1.): t = T(d); q = H(m); return (np.sin(2 * np.pi * q * t) + .4 * np.sin(4 * np.pi * q * t)) * env(t, .28, .006) * np.minimum((d - t) / .02, 1) * v
def guitarra(m, d, v=1., trem=0): # cuerda pulsada con púa
    n = int(R / H(m)); b = f(ru(n / R + .001), 5200)[:n]; y = np.zeros(int(R * d)); b = b - b.mean()
    for i in range(len(y)): y[i] = b[i % n]; b[i % n] = .4985 * (b[i % n] + b[(i + 1) % n])
    t = T(d); y = y[:len(t)]; return y * np.minimum((d - t) / .02, 1) * (1 - .45 * (np.sin(2 * np.pi * 11 * t) > 0) * trem) * v * 1.3
def bronce(m, d, v=1.): t = T(d); q = H(m); a = np.minimum(t / .04, 1) * np.minimum((d - t) / .05, 1); return f(sum(np.sin(2 * np.pi * q * k * t + .02 * np.sin(2 * np.pi * 5 * t) * k) / k for k in range(1, 11)), 2600) * a * v * .5
def redo(v=1., d=.16): t = T(d); return (f(ru(d), 1200, 8000) * env(t, .05, .001) + np.sin(2 * np.pi * 190 * t) * env(t, .03) * .6) * v
def bombo(v=1.): t = T(.25); return barre(t, 130, 48, .03) * env(t, .09) * 1.6 * v
def plato(v=1., d=.08): return f(ru(d), 6000, 11000) * env(T(d), d * .4, .001) * v
def tema(bpm, compases, notas, golpes, eco=.0):
    b = 60 / bpm; L = int(R * b * 4 * compases); y = np.zeros(L + R * 3)
    for ins, t0, m, d, v in notas: x = ins(m, max(.06, d * b), v); a = int(t0 * b * R); y[a:a + len(x)] += x
    for ins, t0, v in golpes: x = ins(v); a = int(t0 * b * R); y[a:a + len(x)] += x
    if eco:
        for d, v in ((.031, .5), (.047, .42), (.073, .3), (.11, .22), (.16, .14)): k = int(d * R); y[k:] += y[:-k].copy() * v * eco
    y[:len(y) - L] += y[L:]; y = f(y[:L], 170, 5200); return y / abs(y).max() * .8 # la cola vuelve al principio: el bucle no se nota
def tango():
    ac = [(57, (60, 64, 69)), (52, (59, 62, 68)), (57, (60, 64, 69)), (50, (57, 62, 65)), (50, (57, 62, 65)), (57, (60, 64, 69)), (52, (56, 62, 68)), (57, (60, 64, 69)), (53, (57, 60, 65)), (48, (55, 60, 64)), (52, (56, 59, 64)), (57, (60, 64, 69)), (50, (57, 62, 65)), (57, (60, 64, 69)), (52, (56, 62, 68)), (45, (57, 60, 64))]
    me = [(0, 76, .5), (.5, 75, .5), (1, 76, 1), (2, 72, .5), (2.5, 69, 1.5), (4, 71, .5), (4.5, 72, .5), (5, 74, .75), (5.75, 72, .25), (6, 71, 2), (8, 72, .5), (8.5, 71, .5), (9, 69, 1), (10, 64, .5), (10.5, 69, 1.5), (12, 77, 1.5), (13.5, 76, .5), (14, 74, 2), (16, 77, .5), (16.5, 76, .5), (17, 77, 1), (18, 81, 1), (19, 77, 1), (20, 76, 1.5), (21.5, 75, .25), (21.75, 76, .25), (22, 72, 2), (24, 74, .5), (24.5, 72, .5), (25, 71, .5), (25.5, 69, .5), (26, 68, 1), (27, 71, 1), (28, 69, 3)]
    n = [(fuelle, t, m, d, .9) for t, m, d in me] + [(fuelle, 32 + t, m - (0 if t < 16 else 0) + (3 if t < 4 else 0) * 0 + 0, d, .8) for t, m, d in me]; n += [(piano, 32 + t, m - 12, d, .5) for t, m, d in me if d >= .5]
    for i, (b, c) in enumerate(ac): n += [(contra, i * 4 + k, b - 12 + (7 if k == 2 else 0), .8, .9 if k % 2 == 0 else .6) for k in range(4)] + [(piano, i * 4 + k, q, .35, .42 if k else .55) for k in range(4) for q in c] + ([(fuelle, i * 4 + 3.5, q, .4, .3) for q in c] if i % 2 else [])
    return tema(118, 16, n, [])
def surf():
    r = [(0, 64), (.5, 64), (1, 65), (1.5, 68), (2, 69), (2.5, 68), (3, 65), (3.5, 64)]; r2 = [(0, 71), (.5, 72), (1, 71), (1.5, 69), (2, 68), (2.5, 69), (3, 68), (3.5, 65)]; r3 = [(0, 69), (.5, 69), (1, 72), (1.5, 76), (2, 75), (2.5, 76), (3, 72), (3.5, 69)]; r4 = [(0, 68), (.5, 65), (1, 64), (1.5, 62), (2, 64), (2.5, 64), (3, 64), (3.5, 71)]
    n, gp = [], []; orden = [r, r, r2, r4, r, r, r2, r4, r3, r3, r, r, r3, r2, r4, r]; baj = [40, 40, 41, 40, 40, 40, 41, 40, 45, 45, 40, 40, 45, 41, 40, 40]
    for c, (fr, b) in enumerate(zip(orden, baj)):
        for t, m in fr: n += [(guitarra, c * 4 + t + k * .25, m, .3, .75 - k * .2) for k in range(2)]
        n += [(contra, c * 4 + k * .5, b + (7 if k in (3, 7) else 0), .45, .8) for k in range(8)]; n += [(lambda m, d, v: guitarra(m, d, v, 1), c * 4, q, 3.6, .3) for q in (b + 12, b + 19, b + 24)]
        gp += [(bombo, c * 4 + t, 1) for t in (0, 1.5, 2)] + [(redo, c * 4 + t, .5) for t in (1, 2.5 + .5, 3.5)[:2]] + [(plato, c * 4 + k * .5, .3) for k in range(8)] + ([(redo, c * 4 + 3 + k * .25, .35 + k * .08) for k in range(4)] if c % 4 == 3 else [])
    return tema(164, 16, n, gp, .8)
def marcha():
    me = [(0, 67, 1), (1, 72, 1.5), (2.5, 74, .5), (3, 76, 1), (4, 74, .75), (4.75, 72, .25), (5, 71, 1), (6, 67, 2), (8, 69, 1), (9, 74, 1.5), (10.5, 76, .5), (11, 77, 1), (12, 76, .75), (12.75, 74, .25), (13, 72, 1), (14, 74, 2), (16, 76, 1), (17, 79, 1.5), (18.5, 77, .5), (19, 76, 1), (20, 77, .75), (20.75, 76, .25), (21, 74, 1), (22, 69, 2), (24, 71, .75), (24.75, 72, .25), (25, 74, 1), (26, 77, 1), (27, 71, 1), (28, 72, 3)]; ac = [(48, (64, 67, 72)), (43, (62, 67, 71)), (50, (62, 65, 69)), (43, (62, 65, 71)), (48, (64, 67, 72)), (53, (60, 65, 69)), (43, (62, 65, 71)), (48, (64, 67, 72))] * 2
    n = [(bronce, t, m, d, .8) for t, m, d in me] + [(bronce, 32 + t, m, d, .75) for t, m, d in me] + [(bronce, 32 + t, m - 5 if m % 12 in (0, 5, 7) else m - 4, d, .35) for t, m, d in me]; gp = []
    for c, (b, q) in enumerate(ac): n += [(contra, c * 4 + k, b - 12 + (7 if k == 2 else 0), .7, 1) for k in (0, 2)] + [(bronce, c * 4 + k, m, .3, .22) for k in (1, 3) for m in q]; gp += [(bombo, c * 4 + k, 1) for k in (0, 2)] + [(redo, c * 4 + k, v) for k, v in ((.5, .3), (1, .6), (1.5, .3), (1.75, .3), (2.5, .3), (3, .6), (3.25, .3), (3.5, .4), (3.75, .4))] + ([(lambda v: plato(v, .5), c * 4, .4)] if c % 4 == 0 else [])
    return tema(112, 16, n, gp, .25)
o = {}
for n in (tango, surf, marcha): x = (n() * 32767).astype('<i2').tobytes(); o[n.__name__] = subprocess.run(['ffmpeg', '-v', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '2.5', '-f', 'ogg', '-'], input=x, capture_output=True, check=True).stdout; print(n.__name__, len(x) / 2 / R, 's')
empaca('musica', o)
