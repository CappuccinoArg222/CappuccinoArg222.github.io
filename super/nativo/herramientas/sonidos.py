"""Sonidos nuevos del modo aventura, sintetizados. Los de siempre vienen de la versión web (sonidos.dat)."""
import json, os, struct
import numpy as np, zstandard
from scipy.signal import butter, sosfilt
R = 24000; g = np.random.default_rng(3); T = lambda s: np.arange(int(R * s)) / R; ru = lambda s: g.standard_normal(int(R * s))
def f(x, a, b=None): return sosfilt(butter(2, a if b is None else [a, b], 'low' if b is None else 'band', fs=R, output='sos'), x)
def env(t, d, a=.003): return np.minimum(t / a, 1) * np.exp(-t / d)
def barre(t, a, b, d): return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-t / d)) / R)
def junta(*p):
    n = max(int(o * R) + len(x) for o, x in p); y = np.zeros(n)
    for o, x in p: y[int(o * R):int(o * R) + len(x)] += x
    return y
def tiro(): t = T(.7); return np.tanh(2.6 * (f(ru(.7), 5200) * env(t, .035, .0005) * 1.6 + f(ru(.7), 700) * env(t, .16) * 1.8 + barre(t, 150, 38, .06) * env(t, .13)))
def recarga(): return junta(*[(o, f(ru(.05), 1400, 5200) * env(T(.05), .008) * v) for o, v in ((0, .9), (.13, .6), (.34, .8), (.42, 1.1))])
def tajo(): t = T(.34); return f(ru(.34), 1800, 7000) * np.exp(-((t - .08) / .05) ** 2) * .9 + junta((.09, f(ru(.2), 900) * env(T(.2), .05) * 1.4 + barre(T(.2), 190, 70, .03) * env(T(.2), .05) * .5), (0, t * 0))
def carne(): t = T(.28); return f(ru(.28), 300, 1500) * env(t, .045) * 1.5 * (1 + .7 * np.sin(2 * np.pi * 31 * t)) + barre(t, 170, 55, .03) * env(t, .06) * .7
def ladra(): return junta(*[(o, np.tanh(3 * (np.sign(np.sin(p := 2 * np.pi * np.cumsum(330 + 260 * np.sin(np.pi * (T(.13) / .13) ** .7)) / R)) * .35 + np.sin(p * 1.5) * .3 + f(ru(.13), 600, 2600) * .5)) * np.sin(np.pi * T(.13) / .13) ** .6 * .5) for o in (0, .21)])
def gruñe(): t = T(.8); p = 2 * np.pi * np.cumsum(78 + 18 * np.sin(t * 9) - 22 * t) / R; return np.tanh(2.2 * f(np.sign(np.sin(p)) * .6 + ru(.8) * .35, 180, 1100)) * np.sin(np.pi * np.minimum(t / .8, 1)) ** .7 * .8
def golpe(): return junta(*[(o, f(ru(.4), 420) * env(T(.4), .07) * 2.2 * v + sum(np.sin(2 * np.pi * q * T(.4)) * env(T(.4), .1) * .16 for q in (233, 391, 587, 911)) * v) for o, v in ((0, 1), (.27, .8), (.52, 1.1))])
def chispa(): t = T(.45); return np.tanh(2 * f(ru(.45), 900, 8000) * (g.random(len(t) // 160 + 1) > .45).repeat(160)[:len(t)] * env(t, .16)) + np.sign(np.sin(2 * np.pi * 100 * t)) * env(t, .12) * .2
def fuego(): t = T(1.); return f(ru(1.), 120, 1300) * np.minimum(t / .12, 1) * np.exp(-t / .35) * 1.5 + f(ru(1.), 2500, 7000) * (g.random(len(t) // 90 + 1) > .93).repeat(90)[:len(t)] * np.exp(-t / .5) * .8
def gota(): return junta(*[(o, barre(T(.12), q * .6, q, .02) * env(T(.12), .025) * v) for o, q, v in ((0, 900, .6), (.09, 1300, .4), (.16, 1050, .25))])
def motor(): t = T(.3); return np.tanh(2 * (np.sin(2 * np.pi * np.cumsum(38 + 46 * np.sin(np.pi * t / .3)) / R) + f(ru(.3), 900) * .8)) * np.sin(np.pi * t / .3) * .6
def apaga(): t = T(1.1); return (np.sign(np.sin(2 * np.pi * np.cumsum(100 * np.exp(-t / .5)) / R)) * .25 + np.sin(2 * np.pi * np.cumsum(200 * np.exp(-t / .45)) / R) * .4) * np.exp(-t / .5) + f(ru(1.1), 2200) * env(t, .02) * .8
cab, dat, off = {}, [], 0
for n in (tiro, recarga, tajo, carne, ladra, gruñe, golpe, chispa, fuego, gota, motor, apaga): x = n(); x = x / abs(x).max() * .72; b = (x * 32767).astype('<i2').tobytes(); cab[n.__name__] = [off, len(b)]; dat.append(b); off += len(b)
h = json.dumps(cab, ensure_ascii=False).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(dat); z = zstandard.ZstdCompressor(level=19).compress(raw); open(os.path.dirname(os.path.abspath(__file__)) + '/../datos/sonidos2.dat', 'wb').write(struct.pack('<I', len(raw)) + z); print(len(z) // 1024, 'KB', list(cab))
