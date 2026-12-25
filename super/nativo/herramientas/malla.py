"""Modelado por código: cajas redondeadas, torneados, tubos y volúmenes suaves (SDF), con sombra de rincón cocinada y versión lejana."""
import json, struct
import numpy as np, zstandard, fast_simplification
from scipy import ndimage
from skimage import measure
MAT = dict(tela=0, cuero=1, metal=2, madera=3, piel=4, pelo=5, cemento=6, plastico=7, brillo=9)  # capa de relieve; brillo = se ve encendido

def lin(h):
    c = np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def rot(rx=0, ry=0, rz=0): # mismo orden que three.js y Godot: X·Y·Z
    a, b, c = np.cos([rx, ry, rz]); d, e, f = np.sin([rx, ry, rz])
    return np.array([[1, 0, 0], [0, a, -d], [0, d, a]]) @ np.array([[b, 0, e], [0, 1, 0], [-e, 0, b]]) @ np.array([[c, -f, 0], [f, c, 0], [0, 0, 1]])

class M:
    """Junta piezas. lejos=True arma la misma cosa con muchos menos polígonos."""
    CAL = 1.  # cuántos triángulos usa de cerca
    def __init__(s, lejos=False): s.P, s.N, s.C, s.K, s.U, s.I, s.n, s.lejos = [], [], [], [], [], [], 0, lejos
    def pon(s, p, n, i, color, mat='metal', x=0, y=0, z=0, rx=0, ry=0, rz=0, sx=1, sy=1, sz=1, uv=None, tono=None):
        R = rot(rx, ry, rz); e = np.array([sx, sy, sz]); q = p * e @ R.T + [x, y, z]; m = n / e @ R.T; m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9
        i = np.asarray(i).reshape(-1, 3); i = i[:, ::-1] if sx * sy * sz < 0 else i; c = np.tile(lin(color), (len(p), 1)) if isinstance(color, str) else color
        if tono: c = c * np.asarray(tono(q)).reshape(-1, 1)
        s.P.append(q); s.N.append(m); s.C.append(c); s.K.append(np.full(len(p), MAT[mat] if isinstance(mat, str) else mat)); s.U.append(uv if uv is not None else np.zeros((len(p), 2))); s.I.append(i + s.n); s.n += len(p); return s
    def caja(s, color, w, h, d, x=0, y=0, z=0, b=.012, mat='metal', fino=False, **k): # caja con cantos redondos de verdad
        if s.lejos and max(w, h, d) < .07: return s
        t = np.array([w, h, d]) / 2; b = min(b, *(t * .95)); m = 0 if s.lejos or b < .004 or fino else (1 if b < .02 else 2); b = b if m else 1e-5; P, N, I = [], [], []; o = 0
        for a in range(3): # cada cara lleva su medio canto; las normales son las de la esfera de la esquina
            u, v = (a + 1) % 3, (a + 2) % 3
            def eje(q):
                L = 2 * (t[q] - b); c = 1 if s.lejos or fino else max(1, int(np.ceil(L / .45 - .2))); r = np.linspace(-1, 1, c + 1) * (t[q] - b); g = np.sin(np.linspace(np.pi / 4, 0, m + 1)[:-1]) / np.sin(np.pi / 4)
                return np.concatenate([np.full(m, r[0]), r, np.full(m, r[-1])]), np.concatenate([-g, np.zeros(len(r)), g[::-1]])
            (ru, gu), (rv, gv) = eje(u), eje(v)
            for e in (-1, 1):
                A, B = np.meshgrid(np.arange(len(ru)), np.arange(len(rv)), indexing='ij'); n = np.zeros(A.shape + (3,)); n[..., a] = e; n[..., u] = gu[A]; n[..., v] = gv[B]; n /= np.linalg.norm(n, axis=-1, keepdims=True); p = np.zeros_like(n); p[..., a] = e * (t[a] - b); p[..., u] = ru[A]; p[..., v] = rv[B]; p = p + n * b
                k0 = (A * len(rv) + B)[:-1, :-1].ravel() + o; f = np.stack([k0, k0 + len(rv), k0 + len(rv) + 1, k0, k0 + len(rv) + 1, k0 + 1], 1).reshape(-1, 3); I.append(f if e > 0 else f[:, ::-1]); P.append(p.reshape(-1, 3)); N.append(n.reshape(-1, 3)); o += A.size
        return s.pon(np.concatenate(P), np.concatenate(N), np.concatenate(I), color, mat, x, y, z, **k)
    def torno(s, color, pts, n=20, mat='metal', arco=2 * np.pi, a0=0, **k): # perfil [(radio, altura)…] de abajo hacia arriba
        n = max(6, n // 3) if s.lejos else n; q = np.array(pts, float); d = np.diff(q, axis=0); P, N, I = [], [], []; o = 0; a = a0 + np.linspace(0, arco, n + 1); C, S = np.cos(a), np.sin(a)
        fn = np.stack([d[:, 1], -d[:, 0]], 1); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-9
        for j in range(len(d)): # suaviza el giro entre tramos si es leve
            na = fn[j] + (fn[j - 1] if j and fn[j] @ fn[j - 1] > .6 else 0); nb = fn[j] + (fn[j + 1] if j + 1 < len(d) and fn[j] @ fn[j + 1] > .6 else 0)
            for (r, y), m in ((q[j], na), (q[j + 1], nb)): P.append(np.stack([C * r, np.full(n + 1, y), S * r], 1)); N.append(np.stack([C * m[0], np.full(n + 1, m[1]), S * m[0]], 1))
            k0 = np.arange(n) + o; t = n + 1; I.append(np.stack([k0, k0 + t, k0 + 1, k0 + 1, k0 + t, k0 + t + 1], 1).reshape(-1, 3)); o += 2 * t
        return s.pon(np.concatenate(P), np.concatenate(N), np.concatenate(I), color, mat, **k)
    def cil(s, color, r0, r1, h, n=18, b=None, **k): # cilindro de radio r0 abajo, r1 arriba, centrado, con cantos
        if s.lejos and max(r0, r1) < .02 and h < .1: return s
        b = min(.006 if b is None else b, r0 * .5 + 1e-4, r1 * .5 + 1e-4, h * .4); g = h / 2
        return s.torno(color, [(0, -g), (max(r0 - b, 0), -g), (r0, -g + b), (r1, g - b), (max(r1 - b, 0), g), (0, g)], n, **k)
    def bola(s, color, r, n=16, mat='metal', corte=np.pi, **k): m = 5 if s.lejos else max(5, n // 2); f = np.linspace(np.pi, np.pi - corte, m + 1); return s.torno(color, [(r * np.sin(a), r * np.cos(a)) for a in f], n, mat, **k)
    def cupula(s, color, r, n=18, mat='metal', **k): return s.torno(color, [(r * np.cos(a), r * np.sin(a)) for a in np.linspace(0, np.pi / 2, 4 if s.lejos else 9)], n, mat, **k)
    def tubo(s, color, pts, r=.02, n=9, mat='metal', cerrado=False, **k): # caño que sigue una línea de puntos
        n = 4 if s.lejos else n; q = np.array(pts, float); T = np.gradient(q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.array([0, 0, 1.]) if abs(T[0][2]) < .9 else np.array([1., 0, 0]); P, N = [], []; a = np.linspace(0, 2 * np.pi, n + 1); r = np.broadcast_to(r, len(q))
        for p, t, rr in zip(q, T, r): u = u - t * (u @ t); u /= np.linalg.norm(u); v = np.cross(t, u); m = np.outer(np.cos(a), u) + np.outer(np.sin(a), v); P.append(p + m * rr); N.append(m)
        k0 = (np.arange(len(q) - 1)[:, None] * (n + 1) + np.arange(n)).ravel(); t = n + 1; I = np.stack([k0, k0 + 1, k0 + t, k0 + 1, k0 + t + 1, k0 + t], 1)
        if not cerrado:
            b = len(q) * t; P += [q[:1], q[-1:]]; N += [-T[:1], T[-1:]]; I = np.concatenate([I.reshape(-1, 3), [[b, j + 1, j] for j in range(n)], [[b + 1, b - t + j, b - t + j + 1] for j in range(n)]])
        return s.pon(np.concatenate(P), np.concatenate(N), I, color, mat, **k)
    def aro(s, color, R, r, n=24, arco=2 * np.pi, a0=0, m=8, **k): n = max(6, n // 3) if s.lejos else n; a = a0 + np.linspace(0, arco, n + 1); return s.tubo(color, np.stack([np.cos(a) * R, np.sin(a) * R, a * 0], 1), r, m, cerrado=arco > 6.28, **k)
    def tornillo(s, x, y, z, eje='z', c='#8d8a80', r=.009): return s if s.lejos else s.torno(c, [(r, 0), (r * .9, r * .45), (0, r * .6)], 7, 'metal', x=x, y=y, z=z, **({'rx': np.pi / 2} if eje == 'z' else {'rx': -np.pi / 2} if eje == '-z' else {'rz': -np.pi / 2} if eje == 'x' else {'rz': np.pi / 2} if eje == '-x' else {}))
    def chapa(s, color, w, h, ondas=8, amp=.012, mat='metal', **k): # chapa ondulada, de frente a +z
        n = ondas * (2 if s.lejos else 8); x = np.linspace(-w / 2, w / 2, n + 1); f = x / w * ondas * 2 * np.pi; z = np.sin(f) * amp; dz = np.cos(f) * amp * ondas * 2 * np.pi / w; m = max(1, 1 if s.lejos else int(h / .3)); y = np.linspace(-h / 2, h / 2, m + 1); X, Y = np.meshgrid(x, y); P = np.stack([X, Y, np.broadcast_to(z, X.shape)], -1).reshape(-1, 3); N = np.stack([np.broadcast_to(-dz, X.shape), X * 0, X * 0 + 1], -1).reshape(-1, 3); N /= np.linalg.norm(N, axis=1, keepdims=True); k0 = (np.arange(m)[:, None] * (n + 1) + np.arange(n)).ravel(); t = n + 1; I = np.stack([k0, k0 + 1, k0 + t + 1, k0, k0 + t + 1, k0 + t], 1).reshape(-1, 3); s.pon(P, N, I, color, mat, **k); return s.pon(P - [0, 0, .003], -N, I[:, ::-1], color, mat, **k)
    def sdf(s, f, color, mat, lo, hi, paso, tris, **k): # volumen suave: superficie de f=0, simplificada y con normales exactas
        p, n, i = superficie(f, lo, hi, paso * ((1.05 if s.CAL < 1 else 1.7) if s.lejos else 1), tris // (4 if s.CAL < 1 else 8) if s.lejos else int(tris * s.CAL), s.lejos); return s.pon(p, n, i, color, mat, **k)
    def junta(s): return [np.concatenate(a) for a in (s.P, s.N, s.C, s.K, s.U, s.I)]

def grad(f, p, e=.002): return np.stack([f(p + d) - f(p - d) for d in np.eye(3) * e], 1) / (2 * e)
def superficie(f, lo, hi, paso, tris, lejos=False):
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / paso).astype(int) + 1; ej = [lo[a] + np.arange(n[a]) * paso for a in range(3)]; g = np.stack(np.meshgrid(*ej, indexing='ij'), -1).reshape(-1, 3); v = np.concatenate([f(q) for q in np.array_split(g, max(1, len(g) // 200000))]).reshape(n)
    p, i, _, _ = measure.marching_cubes(v, 0); p = p * paso + lo
    if len(i) > tris: p, i = fast_simplification.simplify(p.astype(np.float32), i.astype(np.int32), target_count=tris, agg=8 if lejos else 3)
    p = p.astype(float)
    for _ in range(3): g = grad(f, p); p = p - g * (f(p) / ((g * g).sum(1) + 1e-6))[:, None].clip(-paso, paso)
    n = grad(f, p); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; c = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]); i = i if (c * n[i[:, 0]]).sum() > 0 else i[:, ::-1]; return p, n, i
# ---- volúmenes ----
def capsula(a, b, ra, rb=None, e=(1, 1, 1)): # e achata cada eje
    e = np.array(e, float); a, b = np.array(a) / e, np.array(b) / e; rb = ra if rb is None else rb; d = b - a; L = d @ d + 1e-9
    def f(p): q = p / e; t = ((q - a) @ d / L).clip(0, 1); return (np.linalg.norm(q - a - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)) * e.min()
    return f
def elipse(c, r): c, r = np.array(c, float), np.array(r, float); return lambda p: (lambda k: k * (k - 1) / (np.linalg.norm((p - c) / r ** 2, axis=1) + 1e-9))(np.linalg.norm((p - c) / r, axis=1) + 1e-9)
def bloque(c, t, r=.01, R=None): c, t = np.array(c, float), np.array(t, float) - r; return lambda p: (lambda q: np.linalg.norm(q.clip(0), axis=1) + q.max(1).clip(None, 0) - r)(abs((p - c) if R is None else (p - c) @ R) - t)
def une(k, *fs): # unión suave de radio k
    def f(p):
        v = fs[0](p)
        for g in fs[1:]: w = g(p); h = (.5 + .5 * (w - v) / k).clip(0, 1); v = w * (1 - h) + v * h - k * h * (1 - h)
        return v
    return f
def resta(k, a, b): return lambda p: (lambda v, w: (lambda h: v * (1 - h) - w * h + k * h * (1 - h))((.5 - .5 * (w + v) / k).clip(0, 1)))(a(p), b(p))
def corta(a, b): return lambda p: np.maximum(a(p), b(p))
def infla(f, d): return lambda p: f(p) - d
def onda(f, a, k): return lambda p: f(p) + a * np.sin(p[:, 0] * k[0] + 1) * np.sin(p[:, 1] * k[1]) * np.sin(p[:, 2] * k[2] + 2)

def sombra(P, N, I, piso=True, fuerza=1.): # sombra de rincón: cuánto espacio libre hay adelante de cada punto
    paso = max(.012, float(np.ptp(P, axis=0).max()) / 150); T = P[I]; ar = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2; g = np.random.default_rng(1); lo = P.min(0) - .15; n = np.ceil((P.max(0) + .15 - lo) / paso).astype(int) + 1; V = np.ones(n, bool)
    k = np.repeat(np.arange(len(I)), np.ceil(ar / paso ** 2 * 3).astype(int) + 1); u = np.sort(g.random((len(k), 2)), 1); q = T[k, 0] * u[:, :1] + T[k, 1] * (u[:, 1:] - u[:, :1]) + T[k, 2] * (1 - u[:, 1:]); V[tuple(((q - lo) / paso).round().astype(int).T)] = False
    if piso: V[:, :max(0, int((0 - lo[1]) / paso)) + 1] = False
    D = ndimage.distance_transform_edt(V) * paso; o = np.zeros(len(P)); w = 0
    for e in (.04, .08, .16, .3): d = ndimage.map_coordinates(D, ((P + N * e - lo) / paso).T, order=1, mode='nearest'); o += (d / e).clip(0, 1); w += 1
    return 1 - fuerza * (1 - (o / w * 1.15).clip(.28, 1))
def guarda(ruta, cosas, extra=None): # {nombre: M o [P,N,C,K,U,I]}  ->  .dat que lee mundo.gd
    cab, dat, off = dict(extra or {}), [], 0
    for k, m in cosas.items():
        P, N, C, K, U, I = m.junta() if isinstance(m, M) else m; q = np.round(255 * (C / 2).clip(0, 1) ** (1 / 2.2)); u = np.round(N * 127) + 127; j = lambda x: x[:, 0] * 65536 + x[:, 1] * 256 + x[:, 2]; e = {'n': len(P), 'i': I.size}
        for c, d in (('pos', P), ('col', np.stack([j(q), j(u), K], 1)), ('idx', I[:, ::-1]), ('uv', U if np.any(U) else np.zeros(0))): b = d.astype(np.int32 if c == 'idx' else np.float32).tobytes(); e[c] = [off, len(b)]; dat.append(b); off += len(b)
        cab[k] = e
    h = json.dumps(cab, ensure_ascii=False).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(dat); z = zstandard.ZstdCompressor(level=19).compress(raw); open(ruta, 'wb').write(struct.pack('<I', len(raw)) + z); return len(z)
