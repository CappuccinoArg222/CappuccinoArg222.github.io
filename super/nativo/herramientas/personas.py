"""Personas, pálidos, perro, robot, bicho y todo lo que llevan puesto. Las medidas son en metros, de pie en el origen y mirando a +z."""
from malla import *
ABD = .5 # brazos abiertos al modelar; el esqueleto los baja
ART = {0: (0, .885, 0), 2: (-.08, .865, 0), 3: (.08, .865, 0), 4: (-.08, .445, 0), 5: (.08, .445, 0), 6: (0, .945, 0), 7: (0, 1.465, .01), 8: (0, 1.435, 0), 9: (-.185, 1.36, 0), 10: (.185, 1.36, 0)}
def brazo(e, d, x=0, z=0): # punto a distancia d del hombro, corrido x hacia afuera y z hacia adelante
    s, c = np.sin(ABD), np.cos(ABD); return (e * (.185 + d * s + x * c), 1.36 - d * c + x * s, z)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(((x - a) / (b - a)).clip(0, 1))
def pesos(P, parte): # dos huesos por punto y cuánto pesa el segundo
    n = len(P); a = np.zeros(n); b = np.zeros(n); w = np.zeros(n); der = P[:, 0] > 0
    if parte == 'piernas': mus = np.where(der, 3, 2); bajo = P[:, 1] < .62; a = np.where(bajo, mus, 0); b = np.where(bajo, mus + 2, mus); w = np.where(bajo, 1 - sm(.385, .505, P[:, 1]), 1 - sm(.79, .93, P[:, 1]))
    elif parte == 'cabeza': a[:] = 6; b[:] = 7; w = sm(1.41, 1.5, P[:, 1])
    elif parte == 'cadera': pass
    else:
        s, c = np.sin(ABD), np.cos(ABD); d = (abs(P[:, 0]) - .185) * s + (1.36 - P[:, 1]) * c; h = (abs(P[:, 0]) - .185) * c - (1.36 - P[:, 1]) * s; lejos = d > .14; br = np.where(der, 10, 9); esbrazo = (h > -.085 - .1 * (d < .05)) & (abs(P[:, 0]) > .13); a = np.where(esbrazo & lejos, br, 6); b = np.where(esbrazo & lejos, br + 2, br); w = np.where(esbrazo, np.where(lejos, sm(.215, .325, d), sm(-.035, .065, d)), 0)
        baja = ~esbrazo & (P[:, 1] < 1.05); a = np.where(baja, 0, a); b = np.where(baja, 6, b); w = np.where(baja, sm(.87, 1.02, P[:, 1]), w)
        if parte == 'mano': a = br; b = br + 2; w[:] = 1
    return np.stack([a + 16 * b, w], 1)
M.CAL = .6
class Cuerpo(M):
    def parte(s, f, color, mat, region, huesos, lo, hi, paso, tris): # region: 0 piel 1 ropa 2 pantalón 3 botas 4 pelo 7 color propio
        p, n, i = superficie(f, lo, hi, paso * (1.8 if s.lejos else 1), tris // 6 if s.lejos else int(tris * (.85 if huesos == 'cabeza' else .58)), s.lejos); return s.pon(p, n, i, color, region * 16 + MAT[mat], uv=pesos(p, huesos))
    def pega(s, region, huesos, fn): # piezas duras sobre la ropa
        m = M(s.lejos); fn(m)
        if m.n: P, N, C, K, U, I = m.junta(); s.pon(P, N, I, C, region * 16 + K, uv=pesos(P, huesos))
        return s
def cabeza(b, g): # g: 0 hombre, 1 mujer, 2 corpulento, 3 pálido
    an = [1, .94, 1.1, .93][g]; q = [.057, .047, .072, .05][g]; L = [(-.1, 1.4, -.13), (.1, 1.73, .14)]
    f = une(.03, elipse((0, 1.607, -.012), (.079 * an, .104, .097)), elipse((0, 1.532, .026), (q, .058, .062)), elipse((-.04 * an, 1.565, .05), (.026, .026, .032)), elipse((.04 * an, 1.565, .05), (.026, .026, .032)))
    f = une(.014, f, capsula((-.036, 1.619, .079), (.036, 1.619, .079), [.0115, .008, .013, .015][g])); f = une(.012, f, elipse((0, 1.502, .072), ([.022, .015, .028, .014][g], .014, .016)))
    for e in (-1, 1): f = resta(.012, f, elipse((e * .032, 1.594, .108), (.0185, .013 if g < 3 else .017, .021))); f = une(.004, f, elipse((e * .032, 1.592, .0775), (.0165, .0165, .0165)))
    f = une(.01, f, capsula((0, 1.604, .09), (0, 1.566, .113 if g != 3 else .1), .0075, [.0125, .0095, .015, .007][g]), elipse((-.0095, 1.561, .1), (.0075, .006, .009)), elipse((.0095, 1.561, .1), (.0075, .006, .009)))
    f = une(.006, f, capsula((-.016, 1.5405, .088), (.016, 1.5405, .088), .0055), capsula((-.013, 1.5325, .087), (.013, 1.5325, .087), .0062 if g != 1 else .0072))
    for e in (-1, 1): f = une(.008, f, resta(.006, elipse((e * .081 * an, 1.587, -.008), (.011, .03, .018)), elipse((e * .09 * an, 1.59, -.002), (.007, .02, .011))))
    f = une(.03, f, capsula((0, 1.38, -.018), (0, 1.5, -.008), [.054, .045, .066, .038][g], [.05, .042, .062, .036][g], (1, 1, .95)))
    return b.parte(f, '#ffffff', 'piel', 0, 'cabeza', *L, .0055, 2600)
def manos(b, k=1.):
    for e in (-1, 1):
        q = lambda d, x, z: brazo(e, d, x, z); W = .535; f = une(.018, capsula(q(W - .03, 0, 0), q(W + .01, 0, 0), .026 * k, .026 * k), une(.02, capsula(q(W + .03, 0, -.016), q(W + .075, 0, -.022), .021 * k), capsula(q(W + .03, 0, .016), q(W + .075, 0, .022), .021 * k)))
        for i in range(4): z = .031 - i * .0195; L = [.062, .07, .065, .05][i]; f = une(.007, f, capsula(q(W + .085, 0, z), q(W + .085 + L * .55, -.006, z), .0098 * k), capsula(q(W + .085 + L * .55, -.006, z), q(W + .085 + L, -.03, z), .0095 * k, .0078 * k))
        f = une(.01, f, capsula(q(W + .025, 0, .028), q(W + .06, -.012, .053), .0125 * k, .0105 * k), capsula(q(W + .06, -.012, .053), q(W + .092, -.024, .058), .0105 * k, .0085 * k)); c = np.array(q(W + .06, 0, 0)); b.parte(f, '#ffffff', 'piel', 0, 'mano', c - .12, c + .12, .0055, 620)
def persona(g, lejos):
    b = Cuerpo(lejos); an = [1, .9, 1.17, .82][g]; cabeza(b, g); manos(b, [1, .88, 1.12, 1.05][g]); pz = [1, .95, 1.22, .72][g]
    pecho = elipse((0, 1.27, 0), (.158 * an, .165, .102 * pz)); pan = elipse((0, 1.08, .004 + (.035 if g == 2 else 0)), ([.132, .114, .182, .1][g], .17, [.1, .086, .15, .066][g])); hom = capsula((-.125 * an, 1.385, -.012), (.125 * an, 1.385, -.012), .05 * [1, .88, 1.14, .8][g]); f = une(.055, pecho, pan, hom)
    if g == 1: f = une(.035, f, elipse((-.062, 1.262, .075), (.058, .055, .046)), elipse((.062, 1.262, .075), (.058, .055, .046)))
    r = [.052, .043, .066, .036][g]
    if g < 3: # campera o camisa: puño, ruedo y arrugas
        for e in (-1, 1): f = une(.045, f, capsula(brazo(e, 0), brazo(e, .27), r, r * .86)); f = une(.02, f, capsula(brazo(e, .27), brazo(e, .5), r * .86, r * .72)); f = une(.008, f, capsula(brazo(e, .485), brazo(e, .52), r * .76))
        rue = une(.03, elipse((0, .955, 0), ([.15, .143, .192][g], .1, [.107, .102, .15][g]))); f = une(.04, f, corta(rue, lambda p: .885 - p[:, 1])); f = une(.012, f, corta(infla(rue, .006), lambda p: abs(p[:, 1] - .905) - .014)); cue = capsula((0, 1.43, -.016), (0, 1.462, -.004), .074 * [1, .9, 1.16][g], .078 * [1, .9, 1.16][g]); f = une(.015, f, cue); f = resta(.006, f, capsula((0, 1.45, -.004), (0, 1.6, .012), .06 * [1, .92, 1.18][g], .08))
        f = onda(f, .0042, (31, 38, 27)); f = onda(f, .0022, (67, 71, 59)); f = resta(.012, f, capsula((0, .9, [.118, .114, .175][g]), (0, 1.36, .118 * pz), .0035)); b.parte(f, '#ffffff', 'tela', 1, 'torso', (-.52, .86, -.2), (.52, 1.5, .24), .0095, 3400)
        def det(m):
            zf = lambda y: superz(f, 0, y); m.tubo('#c9b27a', [(0, y, zf(y) + .003) for y in np.linspace(.93, 1.36, 9)], .0035, 5)
            for e in (-1, 1): z = superz(f, e * .08 * an, 1.27); m.caja('#ffffff', .072, .078, .012, e * .08 * an, 1.255, z - .001, .006, 'tela', tono=lambda q: q[:, 0] * 0 + .8); m.caja('#ffffff', .078, .024, .014, e * .08 * an, 1.292, z + .001, .006, 'tela', tono=lambda q: q[:, 0] * 0 + .66); m.bola('#c9b27a', .005, 7, x=e * .08 * an, y=1.29, z=z + .009)
        if not lejos: b.pega(1, 'torso', det)
    else: # pálido: piel sobre hueso
        for e in (-1, 1): f = une(.035, f, capsula(brazo(e, 0), brazo(e, .27), .036, .027)); f = une(.012, f, elipse(brazo(e, .27), (.031, .031, .031)), capsula(brazo(e, .27), brazo(e, .53), .029, .021))
        for i in range(6):
            for e in (-1, 1): y = 1.34 - i * .034; f = une(.012, f, capsula((e * .02, y - .016, .079 - i * .003), (e * .118, y + .008, .02), .0065))
        f = resta(.03, f, elipse((0, 1.08, .085), (.075, .07, .035))); f = une(.02, f, *[elipse((0, 1.02 + i * .045, -.072 - .02 * np.sin(i / 8 * 3.1)), (.011, .013, .012)) for i in range(9)]); f = une(.02, f, elipse((0, .955, 0), (.118, .075, .078))); b.parte(f, '#ffffff', 'piel', 0, 'torso', (-.5, .87, -.2), (.5, 1.5, .2), .0085, 3800)
    ca = [1, 1.08, 1.2, .84][g]; q = elipse((0, .9, -.004), (.142 * ca, .095, .105 * [1, 1.06, 1.35, .8][g]))
    for e in (-1, 1): k = [1, .98, 1.22, .62][g]; q = une(.03, q, capsula((e * .078 * ca, .86, 0), (e * .082, .45, .004), .083 * k, .057 * k)); q = une(.02, q, capsula((e * .082, .45, .004), (e * .082, .12, -.008), .057 * k, .047 * k))
    if g < 3: q = onda(q, .0045, (29, 33, 31)); q = onda(q, .002, (70, 83, 61))
    corte = [.13, .13, .13, .62][g]; b.parte(corta(q, lambda p: corte + .02 * np.sin(p[:, 0] * 90) * (g == 3) - p[:, 1]), '#ffffff', 'tela', 2, 'piernas', (-.24, .1, -.2), (.24, 1.0, .2), .0095, 2300)
    if g < 3:
        def cinto(m):
            m.torno('#5a4230', [(1.0, -.02), (1.03, -.018), (1.03, .018), (1.0, .02)], 24, 'cuero', y=.915, sx=.15 * ca, sz=.112 * [1, 1.04, 1.4][g]); z = .118 * [1, 1.03, 1.38][g]; m.caja('#b08a3a', .05, .042, .012, 0, .915, z, .005)
            for x in (-.1, .098): m.caja('#6b5238', .066, .085, .042, x * ca, .89, z * .72, .012, 'cuero'); m.caja('#5a4430', .07, .03, .046, x * ca, .922, z * .72, .01, 'cuero'); m.bola('#c9b27a', .005, 7, x=x * ca, y=.912, z=z * .72 + .024)
            m.cil('#6b7146', .026, .026, .1, 12, x=-.152 * ca, y=.88, z=-.01); m.cil('#c9b27a', .012, .012, .02, 8, x=-.152 * ca, y=.94, z=-.01)
        b.pega(7, 'cadera', cinto)
        for e in (-1, 1): # borcegos con suela, puntera y cordones
            k = [1, .9, 1.12][g]; x = e * .082; f = une(.03, capsula((x, .26, -.012), (x, .1, -.012), .058 * k, .054 * k), elipse((x, .055, .055), (.047 * k, .046, .1 * k)), elipse((x, .05, -.02), (.045 * k, .05, .055))); f = corta(f, lambda p: .022 - p[:, 1]); f = une(.006, f, capsula((x, .262, -.012), (x, .272, -.012), .063 * k)); f = resta(.01, f, capsula((x, .28, -.012), (x, .34, -.012), .05 * k)); b.parte(f, '#ffffff', 'cuero', 3, 'piernas', (x - .09, 0, -.12), (x + .09, .32, .2), .0075, 620)
            su = lambda p, x=x, k=k: np.maximum(une(.03, elipse((x, .015, .055), (.052 * k, .06, .108 * k)), elipse((x, .015, -.025), (.049 * k, .06, .06)))(p), abs(p[:, 1] - .013) - .013); b.parte(su, '#ffffff', 'plastico', 3, 'piernas', (x - .09, -.01, -.12), (x + .09, .05, .2), .0075, 240); b.C[-1] *= .35
            b.pega(7, 'piernas', lambda m: [m.tubo('#c9b27a', [(x - .024, y, z - .004), (x, y + .004, z + .004), (x + .024, y, z - .004)], .003, 5) for y, z in ((.115, .066), (.145, .052), (.175, .046), (.205, .045))] if not lejos else 0); b.pega(7, 'piernas', lambda m: m.caja('#5a4632', .095, .1, .03, x, .455, .062, .014, 'cuero') if g != 1 else 0)
    else:
        for e in (-1, 1): x = e * .082; f = une(.025, capsula((x, .62, 0), (x, .45, .004), .042, .036), elipse((x, .45, .012), (.038, .04, .038)), capsula((x, .45, 0), (x, .1, -.012), .034, .025), elipse((x, .03, .045), (.035, .028, .09)), *[capsula((x + (i - 1.5) * .017, .02, .11), (x + (i - 1.5) * .019, .014, .145), .009) for i in range(4)]); b.parte(corta(f, lambda p: .004 - p[:, 1]), '#ffffff', 'piel', 0, 'piernas', (x - .08, 0, -.1), (x + .08, .66, .18), .008, 1500)
    P, N, C, K, U, I = b.junta(); C = C * (sombra(P, N, I, False, .8)[:, None] if not lejos else .92); return [P, N, C, K, U, I]
def superz(f, x, y): # z de la superficie del frente
    z = np.linspace(.3, 0, 301); v = f(np.stack([z * 0 + x, z * 0 + y, z], 1)); return z[np.argmax(v < 0)]

# ---------- lo que va en la cabeza y el cuerpo ----------
CAB = lambda y0=1.4, y1=1.8, r=.19: ((-r, y0, -r), (r, y1, r))
craneo = lambda d=0, an=1.: infla(elipse((0, 1.607, -.012), (.079 * an, .104, .097)), d)
def peinado(k):
    fr = lambda y=1.628, i=.5: (lambda p: (y + i * (p[:, 2] - .02).clip(-.03, .1) - p[:, 1])) # línea del pelo
    def me(p, a=.004): return a * np.sin(p[:, 0] * 160 + p[:, 2] * 40) * np.cos(p[:, 2] * 95) # mechones
    if k == 0: f = corta(craneo(.017), fr(1.622, .42)); f = une(.02, f, elipse((-.012, 1.7, .048), (.055, .024, .05)), elipse((.02, 1.695, .055), (.045, .02, .04))) # corto con jopo
    elif k == 1: f = corta(craneo(.019), fr(1.625, .4)); f = une(.03, f, capsula((-.05, 1.6, -.062), (-.045, 1.42, -.07), .045, .03), capsula((.05, 1.6, -.062), (.045, 1.42, -.07), .045, .03), capsula((0, 1.62, -.08), (0, 1.4, -.085), .05, .03), capsula((-.08, 1.62, .015), (-.088, 1.47, .02), .017, .012), capsula((.08, 1.62, .015), (.088, 1.47, .02), .017, .012)) # largo
    elif k == 2: f = une(.02, corta(craneo(.009), fr(1.63, .42)), corta(elipse((0, 1.518, .03), (.066, .07, .074)), lambda p: np.maximum(p[:, 1] - 1.565 + abs(p[:, 0]) * -.5, .03 - p[:, 2] - abs(p[:, 0]) * .4)), capsula((-.03, 1.548, .093), (.03, 1.548, .093), .0075)) # rapado y barba
    elif k == 3: f = une(.012, corta(craneo(.005), fr(1.635, .4)), *[capsula((0, 1.68 + .02 * np.sin(i / 7 * 3.1), .07 - i * .028), (0, 1.76 + .03 * np.sin(i / 7 * 3.1), .08 - i * .035), .018, .008) for i in range(8)]) # cresta
    elif k == 4: f = une(.02, corta(craneo(.016), fr(1.626, .4)), elipse((0, 1.69, -.095), (.045, .042, .042)), capsula((-.077, 1.61, .03), (-.08, 1.53, .03), .009, .006), capsula((.077, 1.61, .03), (.08, 1.53, .03), .009, .006)) # rodete
    else: f = une(.022, corta(craneo(.022), fr(1.628, .36)), *[elipse((np.cos(i * 2.4) * .075 * np.sin(i * .36 + .4), 1.6 + .09 * np.cos(i * .36 + .4), -.015 + np.sin(i * 2.4) * .085 * np.sin(i * .36 + .4)), (.034, .034, .034)) for i in range(3, 9)]) # rulos
    return lambda p: f(p) + me(p) * (1 if k != 5 else 1.8)
def acc(lejos=False):
    A = {}; J = {'c': ART[7], 't': ART[6], 'b': ART[8], 'h': ART[10]}
    def nuevo(n, j, fn, ao=True): m = M(lejos); fn(m); P, N, C, K, U, I = m.junta(); C = C * (sombra(P, N, I, False, .75)[:, None] if ao and not lejos else 1); A[n] = [P - (np.array(J[j]) if j in J else 0), N, C, K, U, I]
    for k in range(6): nuevo('pelo%d' % k, 'c', lambda m: m.sdf(peinado(k), '#ffffff', 'pelo', *CAB(1.36), .007, 2200))
    def capucha(m): f = resta(.01, une(.03, craneo(.036), elipse((0, 1.49, -.035), (.095, .09, .095))), une(.02, craneo(.022), elipse((0, 1.57, .1), (.068, .098, .1)), capsula((0, 1.3, .02), (0, 1.5, .02), .075))); m.sdf(onda(f, .003, (45, 40, 50)), '#ffffff', 'tela', *CAB(1.38, 1.78, .16), .007, 2600)
    nuevo('capucha', 'c', capucha)
    def mascara(m):
        f = une(.02, corta(craneo(.012), lambda p: .035 - p[:, 2]), elipse((0, 1.545, .075), (.055, .055, .05))); f = corta(f, lambda p: p[:, 1] - 1.655); f = resta(.008, f, elipse((-.034, 1.597, .125), (.027, .024, .035)), ); f = resta(.008, f, elipse((.034, 1.597, .125), (.027, .024, .035))); m.sdf(f, '#3a3d34', 'plastico', *CAB(1.46, 1.7, .16), .006, 2200)
        for e in (-1, 1): m.torno('#8b8f86', [(.024, 0), (.03, .002), (.03, .014), (.024, .018)], 20, x=e * .034, y=1.597, z=.094, rx=1.57, ry=e * .25); m.cupula('#d9983a', .024, 16, 'plastico', x=e * .034, y=1.597, z=.1, rx=1.57, sy=.45)
        m.cil('#26231f', .03, .034, .05, 18, y=1.525, z=.135, rx=1.25); m.cil('#8b8f86', .036, .036, .014, 18, y=1.518, z=.162, rx=1.25); [m.cil('#1a1815', .004, .004, .01, 6, x=np.cos(i) * .02, y=1.516 + np.sin(i) * .02, z=.17, rx=1.25) for i in np.arange(6) * 1.047]
        for y in (1.6, 1.55): m.aro('#4a3a2a', 1, .05, 28, m=6, y=y, sx=.093, sy=.112, rx=1.57, sz=.12, z=-.01)
    nuevo('mascara', 'c', mascara)
    def antiparras(m):
        m.aro('#5a4230', 1, .09, 30, m=6, y=1.655, sx=.09, sy=.108, rx=1.5, sz=.13, z=-.012)
        for e in (-1, 1): m.torno('#b08a3a', [(.022, 0), (.03, .003), (.031, .02), (.025, .025)], 20, x=e * .034, y=1.658, z=.08, rx=1.25); m.cupula('#3f8a84', .024, 16, 'plastico', x=e * .034, y=1.661, z=.095, rx=1.25, sy=.5)
        m.caja('#b08a3a', .02, .01, .012, 0, 1.662, .1, .004)
    nuevo('antiparras', 'c', antiparras)
    def sombrero(m): f = une(.015, elipse((0, 1.725, -.012), (.082, .062, .098))); f = resta(.02, f, capsula((0, 1.79, -.09), (0, 1.79, .07), .012)); m.sdf(f, '#ffffff', 'tela', (-.12, 1.655, -.14), (.12, 1.8, .12), .007, 1100); q = lambda p: abs(p[:, 1] - 1.668 - .9 * abs(p[:, 0]) ** 2.2 - .25 * p[:, 2]) - .004; m.sdf(lambda p: np.maximum(np.sqrt((p[:, 0] / .175) ** 2 + ((p[:, 2] + .01) / .19) ** 2) * .175 - .175, q(p)), '#ffffff', 'tela', (-.2, 1.6, -.22), (.2, 1.76, .2), .0065, 1700); m.torno('#4a3524', [(1, -.012), (1.03, -.01), (1.03, .01), (1, .012)], 26, 'cuero', y=1.69, z=-.012, sx=.084, sz=.1, rx=-.2)
    nuevo('sombrero', 'c', sombrero)
    def gorra(m): f = corta(craneo(.016), lambda p: 1.64 + .1 * (p[:, 2]).clip(-1, 0) - p[:, 1]); m.sdf(f, '#ffffff', 'tela', *CAB(1.6, 1.76, .14), .007, 1000); v = lambda p: np.maximum(np.sqrt((p[:, 0] / .075) ** 2 + ((p[:, 2] - .06) / .105) ** 2) * .075 - .075, np.maximum(abs(p[:, 1] - 1.655 + 1.1 * p[:, 0] ** 2 * 6 + .18 * (p[:, 2] - .08)) - .0045, .05 - p[:, 2])); m.sdf(v, '#ffffff', 'tela', (-.1, 1.56, .03), (.1, 1.7, .19), .006, 700); m.bola('#ffffff', .009, 9, 'tela', y=1.727, z=-.012); m.caja('#f0d99a', .05, .026, .006, 0, 1.692, .085, .003, 'cuero', rx=-.45)
    nuevo('gorra', 'c', gorra)
    def casco(m): f = corta(resta(.004, infla(craneo(.0), .034), craneo(.022)), lambda p: 1.622 + .12 * (p[:, 2]).clip(-1, 0) - p[:, 1]); m.sdf(f, '#ffffff', 'metal', *CAB(1.58, 1.78, .16), .0065, 1900); m.aro('#8b8f86', 1, .035, 30, m=6, y=1.622, rx=1.57, sx=.118, sy=.135, sz=.15, z=-.012); m.cil('#8b8f86', .024, .028, .04, 16, y=1.668, z=.118, rx=1.35); m.cupula('#ffe9a8', .021, 14, 16 * 0 + MAT['brillo'], y=1.671, z=.136, rx=1.35, sy=.4); [m.tornillo(e * .1, 1.64, .04, 'x' if e > 0 else '-x') for e in (-1, 1)]
    nuevo('casco', 'c', casco)
    def bufanda(m): m.sdf(onda(une(.02, lambda p: (lambda q: np.sqrt(q ** 2 + ((p[:, 1] - 1.442 - .25 * p[:, 2]) * .8) ** 2) - .03)(np.sqrt((p[:, 0] / 1.05) ** 2 + (p[:, 2] + .004) ** 2) - .078), capsula((.045, 1.43, .1), (.062, 1.25, .128), .024, .03, (1, 1, .55))), .004, (60, 70, 50)), '#ffffff', 'tela', (-.15, 1.2, -.15), (.15, 1.53, .19), .0075, 2000)
    nuevo('bufanda', 'b', bufanda)
    def hombrera(m): m.sdf(corta(resta(.004, elipse((.2, 1.355, 0), (.093, .085, .09)), elipse((.195, 1.345, 0), (.082, .078, .08))), lambda p: 1.33 - p[:, 1] + .35 * (.2 - p[:, 0])), '#ffffff', 'metal', (.08, 1.28, -.11), (.32, 1.47, .11), .007, 1000); m.aro('#26231f', 1, .06, 22, m=6, x=.2, y=1.335, rx=1.57, ry=0, sx=.09, sy=.086, sz=.12); [m.bola('#d9c08a', .008, 8, x=.2 + np.cos(a) * .075, y=1.365, z=np.sin(a) * .07) for a in np.arange(6) * 1.05]
    nuevo('hombrera', 'h', hombrera)
    def puas(m): hombrera(m); [m.torno('#c9c4b0', [(.016, 0), (.012, .03), (.0, .11)], 9, x=.2 + x, y=1.42, z=z, rz=-x * 7, rx=z * 7) for x, z in ((0, 0), (.055, .035), (-.045, -.04), (.05, -.045))]
    nuevo('puas', 'h', puas)
    def mochila(m):
        m.sdf(onda(une(.03, bloque((0, 1.2, -.185), (.125, .16, .062), .045), elipse((0, 1.36, -.18), (.12, .045, .075)), bloque((0, 1.1, -.262), (.09, .07, .03), .025)), .003, (50, 40, 60)), '#6b6a44', 'tela', (-.2, .98, -.33), (.2, 1.44, -.08), .01, 1900); m.torno('#8a5a3a', [(0, -.15), (.05, -.148), (.055, -.13), (.055, .13), (.05, .148), (0, .15)], 18, 'tela', y=1.43, z=-.18, rz=1.57)
        for x in (-.09, .09): m.tubo('#4a3524', [(x, 1.08, -.13), (x * 1.3, 1.03, .02), (x, 1.18, .118), (x, 1.33, .112), (x, 1.42, .02), (x, 1.38, -.12)], .011, 6, 'cuero', sz=1); m.caja('#b08a3a', .024, .02, .01, x, 1.22, .128, .003); m.caja('#4a3524', .016, .1, .006, x * .6, 1.12, -.294, .002, 'cuero'); m.aro('#4a3524', .058, .006, 18, x=x, y=1.43, z=-.18, ry=1.57)
        m.cil('#8b8f86', .034, .034, .1, 14, x=.165, y=1.12, z=-.17); m.cil('#26231f', .02, .024, .02, 10, x=.165, y=1.18, z=-.17)
    nuevo('mochila', 't', mochila)
    def delantal(m): f = lambda p: np.maximum(abs(elipse((0, 1.1, .0), (.17, .42, .135))(p)) - .005, np.maximum(np.maximum(.72 - p[:, 1], p[:, 1] - 1.36), np.maximum(.055 - p[:, 2] + .0, abs(p[:, 0]) - np.where(p[:, 1] > 1.12, .095, .15)))); m.sdf(f, '#ffffff', 'tela', (-.19, .7, 0), (.19, 1.4, .17), .0085, 1500); m.caja('#ffffff', .15, .1, .01, 0, .92, .13, .005, 'tela', tono=lambda q: q[:, 0] * 0 + .75); m.caja('#f0d99a', .07, .03, .006, .03, 1.27, .125, .003, 'plastico', rx=-.1); [m.tubo('#5a4230', [(x, 1.35, .11), (x * .9, 1.44, .06), (x * .5, 1.46, -.05)], .008, 5, 'cuero') for x in (-.08, .08)]
    nuevo('delantal', 't', delantal)
    def craneom(m): # máscara de saqueador
        f = une(.018, corta(craneo(.014), lambda p: .01 - p[:, 2]), elipse((0, 1.535, .06), (.05, .05, .05))); f = corta(f, lambda p: np.maximum(p[:, 1] - 1.7, 1.5 - p[:, 1]))
        for e in (-1, 1): f = resta(.01, f, elipse((e * .034, 1.596, .125), (.025, .022, .045)))
        f = resta(.008, f, elipse((0, 1.558, .13), (.011, .018, .03))); f = resta(.004, f, *[(lambda f: f)(capsula((-.035, 1.528, .13), (.035, 1.528, .13), .006))]); m.sdf(f, '#b3ab92', 'metal', *CAB(1.47, 1.73, .16), .0055, 2600); [m.caja('#d9d2b8', .009, .022, .012, -.03 + i * .012, 1.528, .108 - abs(i - 2.5) * .003, .003, 'plastico') for i in range(6)]
        for e in (-1, 1): m.bola('#ff5a2a', .0095, 9, 'brillo', x=e * .034, y=1.596, z=.09)
        for i in range(6): m.torno('#8a2f1e', [(.017, 0), (.014, .04), (0, .15)], 8, 'pelo', y=1.7 - abs(i - 1.5) * .008, z=.06 - i * .035, rx=.5 - i * .32)
        m.tubo('#4a3a2a', [(-.09, 1.6, .02), (-.095, 1.61, -.05), (0, 1.62, -.118), (.095, 1.61, -.05), (.09, 1.6, .02)], .009, 6, 'cuero')
    nuevo('craneo', 'c', craneom)
    def metalica(m): # jefa y jefes: yelmo soldado
        f = resta(.004, une(.03, craneo(.034), elipse((0, 1.53, .03), (.085, .075, .085))), craneo(.02)); f = resta(.004, f, bloque((0, 1.598, .14), (.056, .0085, .06), .004)); f = corta(f, lambda p: 1.475 - p[:, 1]); m.sdf(f, '#7d7468', 'metal', *CAB(1.46, 1.78, .16), .0065, 2600); m.caja('#ff7a2a', .1, .014, .01, 0, 1.598, .09, .003, 'brillo'); [m.cil('#26231f', .004, .004, .012, 6, x=x, y=1.525 - abs(x) * .3, z=.122 - abs(x) * .4, rx=1.57) for x in (-.03, -.015, 0, .015, .03)]; m.caja('#5a4a3a', .02, .012, .2, 0, 1.752, -.01, .005)
        for e in (-1, 1): m.tubo('#c9c4b0', [(e * .1, 1.66, .0), (e * .17, 1.7, .01), (e * .2, 1.79, .04)], [.024, .018, .004], 9)
    nuevo('yelmo', 'c', metalica)
    # en la mano: origen en el codo, con el antebrazo hacia abajo (la mano queda en y=-.29)
    def cano(m): m.tubo('#7f8378', [(0, -.29, -.1), (0, -.27, .15), (0, -.2, .52)], .018, 12); m.torno('#8a4526', [(.02, 0), (.04, .02), (.04, .1), (.02, .12)], 12, y=-.215, z=.44, rx=1.38); [m.torno('#c9c4b0', [(.01, 0), (0, .07)], 6, y=-.2 + np.sin(a) * .035, x=np.cos(a) * .035, z=.5, rz=a - 1.57) for a in np.arange(5) * 1.257]; m.cil('#4a3524', .021, .021, .14, 10, y=-.285, z=-.02, rx=1.52, mat='cuero')
    nuevo('cano', '', cano)
    def rifle(m): m.sdf(une(.015, capsula((0, -.255, -.09), (0, -.235, .06), .022, .024), capsula((0, -.275, -.16), (0, -.25, -.06), .032, .018)), '#6b4a30', 'madera', (-.06, -.33, -.22), (.06, -.18, .1), .008, 700); m.caja('#5a5f40', .044, .07, .24, 0, -.238, .16, .012); m.caja('#3a3d34', .03, .05, .07, 0, -.29, .1, .008); m.cil('#7f8378', .014, .014, .3, 12, y=-.23, z=.42, rx=1.57); [m.aro('#d9a02c', .026, .006, 16, m=6, y=-.23, z=z) for z in (.34, .4, .46, .52)]; m.bola('#a6f02c', .017, 10, 'brillo', y=-.23, z=.57); m.cil('#26231f', .013, .013, .1, 10, y=-.19, z=.16, rx=1.57)
    nuevo('rifle', '', rifle)
    def canasto(m):
        for y, s in ((-.51, .86), (-.42, .95), (-.335, 1.05)): m.tubo('#5a4230', [(x * s, y, z * s) for x, z in ((-.15, -.1), (.15, -.1), (.15, .1), (-.15, .1), (-.15, -.1), (.15, -.1))], .007, 6, 'madera')
        for i in range(9): t = i / 8 * 2 - 1; [m.tubo('#8a5a34', [(t * .14 * .86, -.51, e * .1 * .86), (t * .15 * 1.05, -.335, e * .1 * 1.05)], .009, 5, 'madera') for e in (-1, 1)]
        for i in range(5): t = i / 4 * 2 - 1; [m.tubo('#8a5a34', [(e * .15 * .86, -.51, t * .08 * .86), (e * .15 * 1.05, -.335, t * .09 * 1.05)], .009, 5, 'madera') for e in (-1, 1)]
        m.caja('#6b4a30', .27, .012, .175, 0, -.512, 0, .004, 'madera'); m.aro('#3a2a1c', .13, .008, 18, np.pi, y=-.335); [m.caja(c, .075, .15, .065, -.09 + i * .06, -.4, (.035 if i % 2 else -.035), .012, 'plastico', ry=i) for i, c in enumerate(['#c08a2c', '#3f7f86', '#6b7146', '#b8a77c'])]
    nuevo('canasto', '', canasto)
    def bolsa(m): m.sdf(onda(corta(bloque((0, -.46, 0), (.115, .145, .06), .03), lambda p: p[:, 1] + .325 + .01 * np.sin(p[:, 0] * 60)), .004, (45, 40, 70)), '#b59a66', 'tela', (-.14, -.63, -.09), (.14, -.3, .09), .009, 900); [m.aro('#6b4a30', .045, .006, 14, np.pi, y=-.33, z=z, m=6) for z in (-.03, .03)]; m.caja('#8a4526', .1, .1, .006, 0, -.46, .061, .004, 'tela', rz=.1)
    nuevo('bolsa', '', bolsa)
    def caldera(m): # espalda del jefe: caldera con fuego
        m.caja('#4a4540', .42, .46, .24, 0, 1.24, -.27, .05); m.caja('#ff7a2a', .24, .12, .012, 0, 1.15, -.392, .006, 'brillo'); [m.caja('#2a2622', .012, .13, .02, x, 1.15, -.4, .004) for x in (-.09, -.03, .03, .09)]; m.torno('#8b8f86', [(.0, 0), (.05, .002), (.05, .02), (0, .024)], 18, x=.12, y=1.36, z=-.39, rx=-1.57)
        for x in (-.12, .12): m.tubo('#8a4526', [(x, 1.44, -.27), (x, 1.62, -.29), (x * 1.3, 1.82, -.33)], .042, 14); m.torno('#26231f', [(.045, 0), (.056, .004), (.056, .035), (.045, .04)], 14, x=x * 1.3, y=1.81, z=-.33)
        for x in (-.15, 0, .15): [m.tornillo(x, y, -.392, '-z', r=.013) for y in (1.05, 1.42)]
        m.sdf(corta(infla(une(.05, elipse((0, 1.27, 0), (.19, .17, .125)), elipse((0, 1.09, .03), (.2, .17, .15))), .012), lambda p: .03 - p[:, 2]), '#7d6b4c', 'metal', (-.26, .9, 0), (.26, 1.48, .24), .01, 1600); [m.tornillo(x, y, .16 - abs(x) * .25, r=.012) for x in (-.14, .14) for y in (1.1, 1.3)]
    nuevo('caldera', 't', caldera)
    def martillo(m): m.cil('#6b4a30', .02, .022, .95, 12, y=-.27, z=.3, rx=1.4, mat='madera'); m.caja('#6e6a60', .16, .17, .3, 0, -.19, .78, .02, rx=0, ry=1.57); [m.aro('#8a4526', .1, .012, 4, m=6, y=-.19, z=.78, ry=1.57, x=x, rz=0) for x in (-.09, .09)]; m.tubo('#c9c4b0', [(0, -.1, .78), (0, .02, .79)], [.03, .002], 9)
    nuevo('martillo', '', martillo)
    def botella(m): m.torno('#4f6b3a', [(0, 0), (.034, .002), (.036, .1), (.014, .15), (.013, .19), (0, .19)], 14, 'plastico', y=-.36); m.sdf(onda(elipse((0, -.16, 0), (.018, .03, .018)), .003, (90, 80, 90)), '#d8c596', 'tela', (-.04, -.2, -.04), (.04, -.12, .04), .006, 200); m.torno('#ffb040', [(.016, 0), (.022, .02), (0, .08)], 9, 'brillo', y=-.145)
    nuevo('molotov', '', botella)
    def escudo(m): m.chapa('#7d7468', .7, 1.15, 7, .014, x=0, y=-.25, z=.2); [m.caja('#8a4526', .74, .06, .03, 0, y, .22, .008) for y in (.24, -.25, -.74)]; [m.tornillo(x, y, .237, r=.013) for x in (-.3, -.1, .1, .3) for y in (.24, -.25, -.74)]; m.torno('#d9a02c', [(0, 0), (.12, .003), (.11, .03), (0, .06)], 18, y=0, z=.215, rx=1.57)
    nuevo('escudo', '', escudo)
    # sangre y restos (solo enemigos, con opción de apagarlo)
    def munon(m): m.torno('#6e0d0a', [(0, .02), (.028, .018), (.043, .006), (.047, -.012)][::-1], 14, 'piel'); m.cil('#d9cdb0', .013, .012, .05, 9, y=.02, mat='plastico'); [m.bola('#8f1610', .011, 7, 'piel', x=np.cos(i * 1.3) * .027, z=np.sin(i * 1.3) * .027, y=.016) for i in range(5)]
    nuevo('munon', '', munon, False)
    def tripa(m): m.sdf(onda(une(.01, elipse((0, 0, 0), (.035, .02, .028)), elipse((.02, .006, .01), (.02, .014, .018))), .004, (90, 80, 70)), '#7a1410', 'piel', (-.07, -.05, -.06), (.07, .05, .06), .009, 160)
    nuevo('resto', '', tripa, False)
    return A
def robot(lejos):
    A = {}
    def nuevo(n, fn): m = M(lejos); fn(m); P, N, C, K, U, I = m.junta(); A[n] = [P, N, C * (sombra(P, N, I, False, .7)[:, None] if not lejos else 1), K, U, I]
    def cab(m): m.torno('#ffffff', [(.0, 0), (.13, .004), (.14, .02), (.138, .1), (.13, .108)], 28); m.cupula('#dcd8c8', .13, 28, y=.108); m.sdf(bloque((0, .085, .118), (.1, .03, .03), .022), '#1d1f1c', 'plastico', (-.13, .03, .07), (.13, .14, .17), .009, 500); m.cil('#8b8f86', .006, .006, .16, 7, x=.08, y=.26); m.bola('#ff5038', .017, 12, 'brillo', x=.08, y=.35); m.cil('#26231f', .05, .055, .08, 16, y=-.02); [m.torno('#8b8f86', [(.0, 0), (.035, .002), (.035, .03), (.02, .036), (0, .036)], 16, x=e * .13, y=.06, rz=-e * 1.57) for e in (-1, 1)]; [m.tornillo(np.sin(a) * .131, .11, np.cos(a) * .131, r=.006) for a in np.arange(8) * .785]
    nuevo('rcabeza', cab); nuevo('rojo', lambda m: (m.bola('#ffffff', .026, 16, 'brillo', y=.085, z=.138), m.aro('#8b8f86', .032, .005, 18, y=.085, z=.146)))
    def cue(m): m.torno('#ffffff', [(0, 0), (.15, .002), (.17, .02), (.213, .1), (.214, .28), (.2, .42), (.17, .47), (.11, .5), (0, .5)], 32); [m.torno('#26231f', [(.212, 0), (.22, .003), (.22, .022), (.212, .025)], 32, y=y) for y in (.1, .28)]; m.torno('#d9a02c', [(0, 0), (.07, .002), (.07, .016), (.055, .02), (0, .02)], 24, y=.37, z=.185, rx=1.42); m.torno('#26231f', [(0, 0), (.045, .001), (0, .004)], 20, y=.372, z=.206, rx=1.42); [m.cil(c, .013, .013, .02, 12, x=x, y=.19, z=.208, rx=1.57, mat='brillo') for x, c in ((-.06, '#ff5038'), (0, '#8fe04a'), (.06, '#ffb040'))]; [m.torno('#8b8f86', [(0, 0), (.055, .003), (.055, .06), (.03, .08), (0, .08)], 18, x=e * .19, y=.42, rz=-e * 1.57) for e in (-1, 1)]; [m.caja('#1a1815', .09, .008, .01, 0, .13 + i * .016, .213, .003) for i in range(3)]
    nuevo('rtorso', cue)
    def fal(m): m.torno('#ffffff', [(0, .08), (.24, .082), (.25, .1), (.235, .2), (.19, .36), (.15, .48), (.1, .52)], 32); [m.torno('#26231f', [(r, 0), (r + .012, .003), (r + .008, .02), (r - .006, .024)], 32, y=y) for y, r in ((.15, .243), (.3, .206))]; [(m.torno('#26231f', [(0, -.026), (.068, -.026), (.076, -.018), (.076, .018), (.068, .026), (0, .026)], 20, 'plastico', x=np.cos(a) * .16, z=np.sin(a) * .16, y=.076, rx=1.57), m.cil('#8b8f86', .03, .03, .06, 12, x=np.cos(a) * .16, z=np.sin(a) * .16, y=.076, rx=1.57)) for a in np.arange(3) * 2.09 + .5]
    nuevo('rfalda', fal); nuevo('rbrazo', lambda m: (m.cil('#8b8f86', .02, .02, .27, 12, y=-.13), [m.aro('#26231f', .025, .009, 16, y=-.03 - i * .03, rx=1.57, m=7) for i in range(8)]))
    nuevo('rgarra', lambda m: (m.torno('#ffffff', [(0, 0), (.03, -.004), (.036, -.18), (.03, -.2), (0, -.2)][::-1], 16), m.torno('#26231f', [(0, -.235), (.045, -.232), (.047, -.2), (0, -.195)], 16), [m.tubo('#8b8f86', [(np.sin(a) * .028, -.23, np.cos(a) * .028), (np.sin(a) * .055, -.27, np.cos(a) * .055), (np.sin(a) * .03, -.32, np.cos(a) * .03)], [.011, .01, .006], 8) for a in np.arange(3) * 2.09]))
    return A
def bicho(lejos):
    m = M(lejos); f = une(.02, elipse((0, .16, -.03), (.135, .085, .2)), elipse((0, .15, .2), (.09, .065, .07))); f = resta(.006, f, capsula((0, .25, -.25), (0, .25, .1), .006)); m.sdf(f, '#5a3218', 'plastico', (-.2, .03, -.28), (.2, .3, .32), .011, 1300, tono=lambda q: .6 + q[:, 1] * 2.2 + .15 * np.sin(q[:, 2] * 75))
    for e in (-1, 1): m.bola('#c6e84a', .021, 10, 'brillo', x=e * .055, y=.18, z=.25); m.tubo('#3a1f0e', [(e * .03, .19, .27), (e * .08, .28, .38), (e * .16, .27, .52)], [.006, .004, .002], 5); m.tubo('#3a1f0e', [(e * .03, .12, .26), (e * .04, .09, .31), (e * .01, .085, .33)], [.01, .007, .003], 6)
    q = M(lejos); q.tubo('#3a1f0e', [(0, 0, 0), (.08, .06, 0), (.15, .05, .01), (.21, -.06, .02), (.25, -.095, .03)], [.014, .011, .009, .006, .003], 7); [q.torno('#3a1f0e', [(.004, 0), (0, .03)], 4, x=x, y=y, rz=-.9) for x, y in ((.17, .03), (.19, -.01), (.21, -.04))]
    return {'bicho': m, 'bpata': q}
def perro(lejos): # mascota: perro mestizo; cada parte con su articulación, como piezas suaves
    A = {}
    def nuevo(n, fn, tr=900, paso=.008, lo=(-.2, -.45, -.4), hi=(.2, .3, .45), c='#ffffff'): m = M(lejos); m.sdf(fn, c, 'pelo', lo, hi, paso, tr); A[n] = m; return m
    nuevo('ptorso', onda(une(.05, elipse((0, 0, .13), (.088, .105, .13)), elipse((0, .012, -.08), (.072, .082, .15)), capsula((0, .05, .17), (0, .15, .24), .06, .048)), .003, (60, 50, 70)), 1700)
    m = nuevo('pcabeza', une(.018, elipse((0, .03, .02), (.06, .056, .07)), capsula((0, .01, .07), (0, -.002, .145), .034, .025), elipse((0, -.022, .1), (.022, .012, .05)), capsula((0, -.02, -.02), (0, -.06, -.05), .046)), 1500, .006, (-.12, -.13, -.12), (.12, .17, .2)); m.bola('#1a1512', .0135, 10, 'plastico', y=.012, z=.166)
    for e in (-1, 1): m.bola('#2a1a10', .0105, 10, 'plastico', x=e * .034, y=.045, z=.068); m.bola('#ffffff', .003, 6, 'brillo', x=e * .032, y=.05, z=.0775); m.sdf(lambda p, e=e: np.maximum(elipse((e * .055, .075, -.012), (.02, .05, .034))(p), -elipse((e * .052, .08, .012), (.013, .04, .018))(p)), '#c9b0a0', 'pelo', (-.1, 0, -.07), (.1, .15, .05), .006, 260)
    m.sdf(elipse((0, -.031, .12), (.013, .004, .035)), '#c9706a', 'piel', (-.03, -.05, .06), (.03, -.01, .17), .005, 120)
    nuevo('pmuslo', une(.02, capsula((0, 0, 0), (0, -.15, -.01), .045, .024), capsula((0, -.15, -.01), (0, -.17, 0), .024)), 500, .007, (-.08, -.25, -.1), (.08, .08, .1)); nuevo('ppata', une(.012, capsula((0, 0, 0), (0, -.15, 0), .021, .0155), elipse((0, -.165, .015), (.021, .016, .032))), 450, .006, (-.06, -.21, -.06), (.06, .05, .08)); nuevo('pcola', onda(capsula((0, 0, 0), (0, .19, -.09), .02, .013), .003, (80, 60, 80)), 300, .007, (-.06, -.05, -.17), (.06, .25, .06))
    col = M(lejos); col.aro('#a83a26', .062, .009, 22, rx=.7); col.torno('#d9a02c', [(0, 0), (.016, .001), (.016, .005), (0, .006)], 12, y=-.055, z=.052, rx=1.2); A['pcollar'] = col
    return A
def chispa(lejos): # mascota: robotito esférico que flota
    m = M(lejos); m.bola('#ffffff', .13, 28); m.torno('#26231f', [(.128, -.012), (.136, -.01), (.136, .01), (.128, .012)], 30); m.torno('#8b8f86', [(.0, 0), (.062, .002), (.066, .012), (.052, .024), (.045, .024)], 24, z=.112, rx=1.57); m.cupula('#6fe0ff', .045, 18, 'brillo', z=.13, rx=1.57, sy=.45); m.tubo('#8b8f86', [(0, .12, 0), (.01, .19, -.02), (.0, .24, -.05)], .005, 6); m.bola('#ffb040', .013, 10, 'brillo', y=.245, z=-.05)
    for e in (-1, 1): m.torno('#d9a02c', [(0, 0), (.045, .003), (.05, .02), (.03, .035), (0, .035)], 18, x=e * .12, rz=-e * 1.57); m.caja('#ffffff', .012, .09, .05, e * .17, .02, -.01, .006, rz=-e * .3)
    m.torno('#ff8a3c', [(0, -.02), (.03, 0), (.045, .03)], 16, 'brillo', y=-.15); return {'chispa': m}
def todo():
    out = {}
    for lj in (False, True):
        s = '.l' if lj else ''; [out.__setitem__('cuerpo.%s%s' % (n, s), persona(g, lj)) for g, n in enumerate(('hombre', 'mujer', 'grande', 'palido'))]
        for d in (acc(lj), robot(lj), bicho(lj), perro(lj), chispa(lj)): [out.__setitem__('acc.%s%s' % (k, s), v) for k, v in d.items()]
    return out
if __name__ == '__main__':
    import os, time; t = time.time(); o = todo(); kb = guarda(os.path.dirname(os.path.abspath(__file__)) + '/../datos/personas.dat', o) // 1024
    n = lambda m: m.n if isinstance(m, M) else len(m[0]); print({k: n(v) for k, v in o.items() if not k.endswith('.l')}); print({k: n(v) for k, v in o.items() if k.endswith('.l')}); print(kb, 'KB', round(time.time() - t), 's')
