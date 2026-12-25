"""Relieves de los materiales: ocho capas repetibles de 512. R y G = pendiente, B = tono, A = brillo. Van en el orden de malla.MAT."""
import io, os, numpy as np
from PIL import Image
from scipy import ndimage
from malla import guarda
N = 512; g = np.random.default_rng(4); yy, xx = np.mgrid[0:N, 0:N] / N
def ruido(f, p=1., e=(1, 1)): # ruido repetible con frecuencia central f y caída p
    k = np.sqrt((np.fft.fftfreq(N)[:, None] * N / e[0]) ** 2 + (np.fft.fftfreq(N)[None] * N / e[1]) ** 2) + 1e-6; r = np.real(np.fft.ifft2(np.fft.fft2(g.standard_normal((N, N))) * np.exp(-((np.log(k / f)) ** 2) / (.35 + p)) / k ** (p * .5))); return (r - r.mean()) / r.std()
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(((x - a) / (b - a)).clip(0, 1)); bl = lambda a, s: ndimage.gaussian_filter(a, s, mode='wrap')
def capa(alto, tono, brillo, k): dy, dx = np.gradient(np.pad(alto, 1, mode='wrap')); return np.stack([.5 - dx[1:-1, 1:-1] * k, .5 - dy[1:-1, 1:-1] * k, tono * .5, brillo], -1)
def tela(): h = np.sin(xx * 2 * np.pi * 96 + np.sin(yy * 2 * np.pi * 96) * .6) * .16 + np.sin((xx + yy) * 2 * np.pi * 64) * .16; a = ruido(5, .8) * 1.1 + abs(ruido(9, .7)) * -.7; return capa(h + a * 1.4, 1 + ruido(3, 1.4) * .07 + h * .22 + a * .025 - sm(1.3, 2.6, ruido(4, 1.)) * .22, .06 + h * .02, 1.05)
def cuero(): a = ruido(38, .25); b = -abs(ruido(7, .6)) * 1.3; return capa(a * .5 + b, 1 + b * .13 + a * .03 + sm(.9, 2, ruido(16, .9)) * .3, (.42 + a * .06 - sm(.9, 2, ruido(16, .9)) * .2).clip(0, 1), .95)
def metal(): m = sm(1.62, 1.8, ruido(6, 1.6) + ruido(40, .6) * .22); b = bl(m, 1.2); ab = ruido(3.5, .7) * 2.2; r = sm(2.3, 3.2, ruido(60, .3, (1, 14))) + sm(2.4, 3.2, ruido(60, .3, (14, 1))); ox = ruido(28, .9); return capa(-b * 3 + ab + ox * m * .7 - r * .5, 1 - m * (.36 - ox * .1) + ruido(4, 1.5) * .05 + r * .18 + sm(.55, .75, ruido(6, 1.6)) * 0 + (bl(m, 3) - m).clip(0, 1) * .5, (.55 * (1 - m) + .05 + r * .15 + ruido(5, 1) * .04).clip(0, 1), .7)
def madera(): v = ruido(9, .8, (1, 22)); f = ruido(60, .4, (1, 30)); y = yy * 4; j = abs((y % 1) - .5) * 2; ju = sm(.95, .985, j); a = np.sin((ruido(3, 1.2, (1, 5)) * 1.6 + yy * 34) * 2) * .5; return capa(v * .5 + f * .35 + a * .4 - bl(ju, .8) * 5, 1 + v * .09 + f * .05 + a * .08 - ju * .55 + np.floor(y) % 2 * .06 - .03, (.2 - ju * .15 + v * .03).clip(0, 1), .8)
def piel(): a = ruido(90, .15); return capa(a * .3 + ruido(20, .6) * .35, 1 + ruido(5, 1.2) * .035 + a * .015, (.3 + a * .03 + ruido(6, 1) * .05).clip(0, 1), .55)
def pelo(): h = ruido(52, .5, (1, 12)); q = ruido(16, .5, (1, 9)); return capa(h * .8 + q * 1.1, 1 + h * .14 + q * .13, (.38 + h * .07).clip(0, 1), .85)
def cemento(): c = abs(ruido(4, 1.1)); gr = sm(.05, 0, c + ruido(30, .8) * .02) * sm(-.3, .8, ruido(2.2, 1)); a = ruido(70, .5); p = sm(1.9, 2.4, ruido(34, .5)); return capa(a * .28 + ruido(10, 1) * .9 - bl(gr, .7) * 5 - bl(p, 1) * 2.4, 1 + ruido(4, 1.6) * .08 + a * .03 - gr * .5 - p * .18, (.12 + ruido(5, 1) * .03 - p * .05).clip(0, 1), .75)
def plastico(): r = sm(2.4, 3.2, ruido(70, .3, (1, 10))); return capa(ruido(3, .9) * .7 - r * .4, 1 + ruido(4, 1.6) * .045 + r * .14, (.62 - r * .2 + ruido(4, 1) * .05).clip(0, 1), .6)
def manchas(): # sangre: cuatro salpicaduras en una hoja de 512 (alfa)
    o = np.zeros((N, N)); q = N // 2; Y, X = np.mgrid[0:q, 0:q] - q / 2
    for k in range(4):
        a = np.zeros((q, q)); c = [(0, 0, g.uniform(26, 40))] + [(np.cos(t) * r, np.sin(t) * r, max(1.5, g.uniform(.4, 1) * 900 / (r + 45))) for t, r in zip(g.uniform(0, 6.3, 46), g.uniform(24, 104, 46))]
        for x, y, r in c: d = np.hypot(X - x, Y - y); a = np.maximum(a, sm(r * 1.15, r * .8, d))
        for t in g.uniform(0, 6.3, 9): u = X * np.cos(t) + Y * np.sin(t); v = -X * np.sin(t) + Y * np.cos(t); L = g.uniform(45, 95); a = np.maximum(a, sm(1.15, .6, abs(v) / (5.5 * (1 - u / L * .7).clip(.05, 1))) * (u > 0) * (u < L))
        o[(k // 2) * q:(k // 2 + 1) * q, (k % 2) * q:(k % 2 + 1) * q] = bl(a, .8)
    t = 1 + ruido(14, .8) * .12; return np.stack([.36 * t, .018 * t, .012 * t, o * .95], -1) ** np.array([1 / 2.2, 1 / 2.2, 1 / 2.2, 1])
png = lambda a: (lambda b: (Image.fromarray((a.clip(0, 1) * 255).round().astype(np.uint8), 'RGBA').save(b, 'PNG'), b.getvalue())[1])(io.BytesIO())
if __name__ == '__main__':
    import json, struct, zstandard
    im = {'d%d' % i: png(f()) for i, f in enumerate((tela, cuero, metal, madera, piel, pelo, cemento, plastico))}; im['sangre'] = png(manchas()); cab, off = {}, 0
    for k, v in im.items(): cab[k] = [off, len(v)]; off += len(v)
    h = json.dumps(cab).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(im.values()); open(os.path.dirname(os.path.abspath(__file__)) + '/../datos/relieves.dat', 'wb').write(struct.pack('<I', len(raw)) + zstandard.ZstdCompressor(level=6).compress(raw)); print(len(raw) // 1024, 'KB')
    o = Image.new('RGB', (1536, 1536)); [o.paste(Image.open(io.BytesIO(v)).convert('RGB'), (i % 3 * 512, i // 3 * 512)) for i, v in enumerate(im.values())]; o.resize((900, 900)).save('/tmp/shots/relieves.jpg')
