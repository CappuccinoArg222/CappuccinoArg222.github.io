#!/usr/bin/env python3
"""Cosas de la ciudad con pocos polígonos, al estilo PlayStation 1, y las texturas de 64 × 64 de paredes y pisos.
Uso: python3 ciudad.py  ->  datos/ciudad.dat y datos/texciu.dat"""
import io, json, os, struct
import numpy as np, zstandard
from PIL import Image
from malla import M, guarda
SAL = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../datos')
A = {}
def cosa(f): m = M(); f(m); A[('' if '.' in f.__name__ else 'c_') + f.__name__.strip('_')] = m; return f
def B(m, c, w, h, d, x=0, y=0, z=0, mat='metal', **k): return m.caja(c, w, h, d, x, y + h / 2, z, b=0, mat=mat, fino=True, **k)  # caja apoyada en y
def patas(m, c, w, d, h, g=.04, mat='metal'): [B(m, c, g, h, g, x * (w / 2 - g), 0, z * (d / 2 - g), mat) for x in (-1, 1) for z in (-1, 1)]
def C(m, c, r, h, x=0, y=0, z=0, n=7, r1=None, mat='metal', **k): return m.torno(c, [(0, 0), (r, 0), (r1 if r1 is not None else r, h), (0, h)], n, mat, x=x, y=y, z=z, **k)

# ---- hospital ----
@cosa
def camah(m): patas(m, '#8f968f', .95, 2, .5); B(m, '#c9cfc6', .92, .05, 1.96, 0, .48, 0); B(m, '#9fb0a6', .86, .16, 1.86, 0, .53, 0, 'tela'); B(m, '#d6d8cf', .6, .1, .36, 0, .69, -.72, 'tela'); B(m, '#8f968f', .92, .55, .04, 0, .5, -1.0); B(m, '#8f968f', .92, .36, .04, 0, .5, 1.0); B(m, '#6b2a22', .4, .012, .5, .1, .692, .2, 'tela')
@cosa
def camilla(m): patas(m, '#a9aca6', .62, 1.9, .72, .03); B(m, '#46505a', .6, .09, 1.86, 0, .74, 0, 'cuero'); B(m, '#5a6670', .5, .07, .34, 0, .83, -.72, 'cuero')
@cosa
def suero(m): C(m, '#9aa09a', .18, .04, n=5); C(m, '#a9b0aa', .014, 1.8, n=4); B(m, '#a9b0aa', .3, .02, .02, 0, 1.78); B(m, '#c9d8cf', .1, .18, .03, .13, 1.56)
@cosa
def biombo(m): [B(m, '#8f968f', .03, 1.7, .03, x) for x in (-.8, 0, .8)]; B(m, '#8fa39a', .76, 1.35, .015, -.4, .25, 0, 'tela'); B(m, '#87998f', .76, 1.35, .015, .4, .25, 0, 'tela')
@cosa
def quirofano(m): C(m, '#8b918c', .24, .1); C(m, '#a9b0aa', .09, .75); B(m, '#3c4a4a', .56, .1, 1.9, 0, .84, 0, 'cuero'); B(m, '#7a2018', .4, .012, .6, 0, .945, .1, 'tela'); C(m, '#b9bdb4', .02, 1.0, .5, 1.9, 0, 4); C(m, '#c9cdc4', .34, .12, .5, 1.85, 0, 8, .2)
@cosa
def vitrina(m): B(m, '#8a9690', .9, 1.8, .36, 0, 0, .19); B(m, '#1f2a2a', .8, 1.0, .01, 0, .72, .375, 'plastico'); [B(m, '#a9b5ae', .8, .02, .02, 0, y, .385) for y in (1.05, 1.38)]; B(m, '#c9d0c6', .02, 1.0, .02, 0, .72, .385); B(m, '#8f2f28', .12, .12, .01, .3, 1.76 - .1, .376)
# ---- casa ----
@cosa
def cama(m): patas(m, '#4a3222', 1.4, 2, .3, .07, 'madera'); B(m, '#5a3d28', 1.4, .1, 2, 0, .26, 0, 'madera'); B(m, '#7a6a58', 1.34, .2, 1.92, 0, .36, 0, 'tela'); B(m, '#8a8272', .55, .12, .36, -.33, .56, -.74, 'tela'); B(m, '#8a8272', .55, .12, .36, .33, .56, -.74, 'tela'); B(m, '#5a3d28', 1.4, .62, .06, 0, .3, -1.0, 'madera'); B(m, '#4f3a3a', 1.38, .05, 1.1, 0, .56, .42, 'tela')
@cosa
def mesita(m): B(m, '#5a4028', .46, .5, .4, 0, 0, .22, 'madera'); B(m, '#6b4d32', .4, .18, .02, 0, .28, .43, 'madera'); B(m, '#6b4d32', .4, .18, .02, 0, .06, .43, 'madera'); B(m, '#b0a070', .08, .02, .02, 0, .37, .445)
@cosa
def ropero(m): B(m, '#4f3825', 1.2, 2.0, .56, 0, 0, .3, 'madera'); B(m, '#5f452e', .56, 1.8, .02, -.29, .1, .59, 'madera'); B(m, '#5f452e', .56, 1.8, .02, .29, .1, .59, 'madera'); [B(m, '#b0a070', .02, .12, .02, x, .95, .61) for x in (-.05, .05)]
@cosa
def sofa(m): B(m, '#4a5a4a', 1.9, .36, .8, 0, .08, .42, 'tela'); B(m, '#52634f', 1.9, .5, .22, 0, .4, .13, 'tela'); [B(m, '#435243', .2, .52, .8, x, .08, .42, 'tela') for x in (-.95, .95)]
@cosa
def silla(m): patas(m, '#5f452e', .42, .42, .45, .04, 'madera'); B(m, '#6b4d32', .42, .04, .42, 0, .45, 0, 'madera'); B(m, '#5f452e', .42, .46, .04, 0, .49, -.19, 'madera')
@cosa
def sillat(m): m.caja('#6b4d32', .42, .04, .42, 0, .22, -.2, b=0, mat='madera', fino=True, rx=1.57); m.caja('#5f452e', .42, .04, .46, 0, .06, .05, b=0, mat='madera', fino=True); [m.caja('#5f452e', .04, .04, .45, x, y, -.42, b=0, mat='madera', fino=True) for x in (-.18, .18) for y in (.05, .4)]
@cosa
def mesa(m): patas(m, '#5a4028', 1.4, .85, .72, .07, 'madera'); B(m, '#6b4d32', 1.4, .05, .85, 0, .72, 0, 'madera')
@cosa
def heladera(m): B(m, '#b9b8a8', .68, 1.7, .62, 0, 0, .33); B(m, '#c9c8b8', .66, 1.1, .03, 0, .05, .655); B(m, '#c9c8b8', .66, .48, .03, 0, 1.18, .655); [B(m, '#7a7a70', .03, .26, .04, -.27, y, .685) for y in (.8, 1.25)]; B(m, '#7a4a2a', .3, .4, .005, .1, .2, .672)
@cosa
def cocina(m): B(m, '#a9a89a', .6, .86, .58, 0, 0, .31); B(m, '#26282a', .46, .34, .02, 0, .3, .605, 'plastico'); B(m, '#3a3c3e', .56, .03, .54, 0, .86, .31); [C(m, '#1c1d1e', .08, .02, x, .89, z, 6) for x in (-.14, .14) for z in (.18, .44)]; B(m, '#8a8a7c', .4, .03, .03, 0, .7, .62)
@cosa
def mesada(m): B(m, '#6f7f7a', 1.4, .84, .56, 0, 0, .3, 'madera'); B(m, '#a9aaa4', 1.44, .05, .62, 0, .84, .32, 'cemento'); [B(m, '#7d8d88', .44, .7, .02, x, .07, .59, 'madera') for x in (-.46, 0, .46)]; B(m, '#5a5f5f', .44, .012, .34, .3, .885, .32); C(m, '#a9b0aa', .015, .24, .3, .88, .1, 4)
@cosa
def alacena(m): B(m, '#7d8d88', 1.4, .6, .32, 0, 1.5, .17, 'madera'); [B(m, '#8a9a94', .44, .54, .02, x, 1.53, .34, 'madera') for x in (-.46, 0, .46)]
@cosa
def tele(m): B(m, '#4a3a2a', .9, .45, .42, 0, 0, .24, 'madera'); B(m, '#3a342c', .62, .5, .42, 0, .45, .24, 'plastico'); B(m, '#16201e', .44, .36, .02, -.05, .52, .455, 'plastico'); B(m, '#8a8272', .06, .06, .02, .24, .8, .455)
@cosa
def inodoro(m): B(m, '#b9bcb2', .36, .38, .2, 0, .4, .12, 'plastico'); C(m, '#c4c7bc', .14, .4, 0, 0, .42, 7, .2, 'plastico'); C(m, '#a4a79c', .2, .03, 0, .4, .42, 7, mat='plastico')
@cosa
def lavabo(m): C(m, '#b9bcb2', .08, .72, 0, 0, .24, 6, mat='plastico'); B(m, '#c4c7bc', .54, .16, .42, 0, .72, .22, 'plastico'); B(m, '#7f8a86', .5, .66, .02, 0, 1.15, .02, 'plastico'); B(m, '#8f9a96', .02, .1, .1, 0, .88, .1)
@cosa
def banera(m): B(m, '#b9bcb2', 1.6, .52, .72, 0, 0, .38, 'plastico'); B(m, '#4a3a2c', 1.4, .01, .54, 0, .522, .38, 'plastico')
@cosa
def biblioteca(m):
    B(m, '#4f3825', 1.2, 2, .04, 0, 0, .03, 'madera'); [B(m, '#5a4028', .04, 2, .32, x, 0, .18, 'madera') for x in (-.6, .6)]; [B(m, '#5a4028', 1.18, .03, .3, 0, y, .18, 'madera') for y in (.08, .52, .96, 1.4, 1.9)]; g = np.random.default_rng(3)
    for y in (.11, .55, 1.43):
        x = -.54
        while x < .4: w = .1 + g.random() * .2; B(m, ['#6b2f28', '#3f4f3a', '#6b5a32', '#37424f'][g.integers(4)], w, .2 + g.random() * .12, .2, x + w / 2, y, .18, 'tela'); x += w + (0 if g.random() < .7 else .15)
# ---- oficina y depósito ----
@cosa
def escritorio(m): B(m, '#6a6a5c', .42, .7, .66, -.5, 0, .5); B(m, '#5a5a4e', .04, .7, .66, .68, 0, .5); B(m, '#8a7a5a', 1.5, .04, .76, 0, .7, .5, 'madera'); [B(m, '#7a7a6a', .36, .18, .02, -.5, y, .84) for y in (.08, .29, .5)]
@cosa
def compu(m): B(m, '#a9a48a', .4, .34, .36, 0, .06, 0, 'plastico'); B(m, '#0f1c14', .32, .24, .01, 0, .12, .185, 'plastico'); B(m, '#8f8a74', .24, .06, .24, 0, 0, 0, 'plastico'); B(m, '#9a957c', .42, .03, .16, 0, 0, .34, 'plastico')
@cosa
def archivador(m): B(m, '#5f6a5a', .5, 1.32, .6, 0, 0, .32); [B(m, '#6f7a68', .44, .28, .02, 0, y, .63) for y in (.05, .37, .69, 1.0)]; [B(m, '#b0ac90', .12, .025, .025, 0, y, .65) for y in (.2, .52, .84, 1.15)]
@cosa
def casillero(m): B(m, '#4f6470', .9, 1.85, .46, 0, 0, .24); [(B(m, '#5b7280', .27, 1.75, .02, x, .05, .475), B(m, '#26323a', .16, .02, .005, x, 1.6, .488), B(m, '#26323a', .16, .02, .005, x, 1.55, .488), B(m, '#b0ac90', .02, .08, .02, x + .1, .95, .49)) for x in (-.3, 0, .3)]
@cosa
def estante(m): [B(m, '#5a5f5a', .04, 2.0, .04, x, 0, z) for x in (-.72, .72) for z in (.05, .5)]; [B(m, '#7a7a6c', 1.46, .03, .5, 0, y, .28) for y in (.12, .62, 1.12, 1.62)]
@cosa
def gondola(m): B(m, '#7a7668', 1.9, 1.7, .06, 0, 0, 0); B(m, '#5f5c50', 1.9, .14, .9, 0, 0, 0); [B(m, '#9a9684', 1.88, .03, .4, 0, y, z) for y in (.5, .95, 1.38) for z in (-.23, .23)]; [B(m, '#a83a2a', 1.9, .05, .01, 0, y, z) for y in (.46, .91, 1.34) for z in (-.435, .435)]
@cosa
def cajon(m): B(m, '#6b5232', .7, .5, .5, 0, 0, .3, 'madera'); [B(m, '#7f6340', .74, .07, .54, 0, y, .3, 'madera') for y in (.02, .4)]
@cosa
def cartones(m): B(m, '#8a6f48', .5, .4, .42, -.18, 0, .26, 'tela'); B(m, '#7f6540', .42, .34, .4, .32, 0, .24, 'tela', ry=.2); B(m, '#94784e', .4, .3, .36, -.05, .4, .26, 'tela', ry=-.15)
@cosa
def barril(m): C(m, '#7a3f24', .29, .86, 0, 0, .32, 8); C(m, '#5a2f1c', .3, .04, 0, .28, .32, 8); C(m, '#5a2f1c', .3, .04, 0, .56, .32, 8)
@cosa
def pallet(m): [B(m, '#6b5232', 1.1, .03, .16, 0, .1, z, 'madera') for z in (-.4, -.13, .13, .4)]; [B(m, '#5a4428', .1, .1, .96, x, 0, 0, 'madera') for x in (-.45, 0, .45)]
@cosa
def carrito(m): B(m, '#8a8f8a', .5, .36, .75, 0, .5, 0); B(m, '#2a2d2a', .44, .02, .69, 0, .861, 0); [B(m, '#6a6f6a', .03, .5, .03, x, 0, z) for x in (-.22, .22) for z in (-.3, .3)]; B(m, '#a83a2a', .5, .04, .04, 0, .98, .46); [B(m, '#8a8f8a', .03, .14, .03, x, .86, .4, rx=.5) for x in (-.22, .22)]
@cosa
def mostrador(m): B(m, '#5f6b66', 1.8, .92, .5, 0, 0, .3, 'madera'); B(m, '#9a9684', 1.9, .06, .62, 0, .92, .3, 'madera'); B(m, '#4a5652', 1.7, .3, .01, 0, .3, .556, 'madera')
@cosa
def maniqui(m): C(m, '#5a5f5a', .18, .03, n=6); C(m, '#8f8f84', .02, .8, n=4); m.torno('#b0a898', [(0, .75), (.15, .8), (.12, 1.05), (.18, 1.35), (.06, 1.45), (0, 1.46)], 7, 'plastico'); m.torno('#b0a898', [(0, 1.46), (.08, 1.52), (.09, 1.62), (0, 1.74)], 6, 'plastico')
@cosa
def expendedora(m): B(m, '#7a2a24', .9, 1.8, .7, 0, 0, .37); B(m, '#141c1c', .56, 1.1, .02, -.1, .55, .73, 'plastico'); B(m, '#26282a', .14, .5, .02, .32, .8, .73, 'plastico'); B(m, '#1a1a1a', .5, .18, .02, -.1, .18, .73)
@cosa
def banco(m): [B(m, '#4a4f4a', .06, .42, .42, x, 0, .26) for x in (-.7, .7)]; [B(m, '#6b4d32', 1.7, .04, .12, 0, .42, z, 'madera') for z in (.1, .25, .4)]; [B(m, '#6b4d32', 1.7, .12, .04, 0, y, .04, 'madera') for y in (.55, .74)]
@cosa
def molinete(m): B(m, '#7f857f', .3, 1.0, 1.0); [m.caja('#a9b0aa', .5, .04, .04, .36, .85 - .1 * i, 0, b=0, fino=True, rz=-.6 * i) for i in range(3)]
@cosa
def boleteria(m): B(m, '#5f4a32', 2.2, 1.0, 1.4, 0, 0, .8, 'madera'); B(m, '#20282a', 2.0, .9, .02, 0, 1.05, 1.5, 'plastico'); B(m, '#6b5438', 2.3, .16, 1.5, 0, 1.98, .8, 'madera'); [B(m, '#5f4a32', .1, 1.0, .1, x, 1.0, 1.46, 'madera') for x in (-1.05, 0, 1.05)]
@cosa
def maquina(m): B(m, '#4f5f58', 2.4, 1.0, 1.0, 0, 0, .6); B(m, '#5b6c64', 1.0, .9, .9, -.6, 1.0, .6); C(m, '#6f6a5a', .3, 1.2, .7, 1.0, .6, 8); B(m, '#a83a2a', .2, .2, .02, .2, .7, 1.11); m.torno('#3a3f3a', [(0, -.05), (.4, -.05), (.4, .05), (0, .05)], 9, x=-.6, y=1.5, z=1.1, rx=1.57)
@cosa
def cinta(m): B(m, '#4a4f4a', 3.0, .12, .7, 0, .72); B(m, '#1f201f', 3.0, .02, .6, 0, .84, 0, 'cuero'); [B(m, '#5a5f5a', .06, .72, .06, x, 0, z) for x in (-1.4, 0, 1.4) for z in (-.3, .3)]
@cosa
def tanque(m): C(m, '#6f7a72', .7, 2.3, 0, .3, .8, 9); C(m, '#7d8880', .7, .25, 0, 2.6, .8, 9, .3); [B(m, '#4a4f4a', .08, .3, .08, x, 0, .8 + z) for x in (-.45, .45) for z in (-.45, .45)]; C(m, '#8a4a28', .08, 2.0, .85, 0, .8, 5)
@cosa
def escombro(m): g = np.random.default_rng(5); [m.caja(['#7a766c', '#6a5a4c', '#8a8478'][i % 3], .25 + g.random() * .4, .12 + g.random() * .25, .2 + g.random() * .4, g.random() * 1.2 - .6, .05 + g.random() * .15, g.random() * 1.0 - .5, b=0, mat='cemento', fino=True, rx=g.random(), ry=g.random() * 3, rz=g.random()) for i in range(9)]
@cosa
def fluor(m): B(m, '#6a6f6a', 1.2, .06, .16, 0, -.06); B(m, '#b9c4b4', 1.1, .03, .05, 0, -.09, 0, 'plastico')
@cosa
def cruz(m): B(m, '#1fae5a', .9, .3, .1, 0, .3, 0, 'brillo'); B(m, '#1fae5a', .3, .9, .1, 0, 0, 0, 'brillo')
# ---- calle ----
def auto_(m, c, largo=4.1, alto=1.35):
    L = largo / 2; B(m, c, 1.7, .5, largo, 0, .32); m.caja(c, 1.5, .5, largo * .46, 0, 1.04, -.1, b=0, fino=True); B(m, '#141a1c', 1.54, .34, largo * .4, 0, .9, -.1, 'plastico'); B(m, '#141a1c', 1.36, .34, largo * .48, 0, .9, -.1, 'plastico'); B(m, '#c9d0d2', 1.42, .07, largo * .44, 0, alto - .06, -.1, 'cemento'); B(m, '#c9d0d2', 1.6, .05, .9, 0, .82, L - .55, 'cemento')
    for x in (-.8, .8):
        for z in (-L * .62, L * .62): m.torno('#1a1a1a', [(0, -.1), (.31, -.1), (.31, .1), (0, .1)], 8, 'cuero', x=x, y=.3, z=z, rz=np.pi / 2)
    B(m, '#8a8f8a', 1.74, .12, .08, 0, .36, L); B(m, '#8a8f8a', 1.74, .12, .08, 0, .36, -L); [B(m, '#d6d0a8', .24, .14, .03, x, .56, L + .01) for x in (-.6, .6)]; [B(m, '#7a1f18', .24, .12, .03, x, .56, -L - .01) for x in (-.6, .6)]
@cosa
def auto1(m): auto_(m, '#5a6f78')
@cosa
def auto2(m): auto_(m, '#7a3a2c', 3.7, 1.42)
@cosa
def auto3(m): auto_(m, '#26282a', 4.3); B(m, '#c9a83a', 1.52, .22, 1.7, 0, 1.06, -.1)  # taxi
@cosa
def colectivo(m):
    B(m, '#2f5a8a', 2.4, 1.1, 9.6, 0, .4); B(m, '#c9b98a', 2.4, .35, 9.6, 0, 1.5); B(m, '#141a1c', 2.36, .8, 9.5, 0, 1.85, 0, 'plastico'); B(m, '#c9b98a', 2.4, .3, 9.6, 0, 2.65); B(m, '#c9d0d2', 2.36, .08, 9.5, 0, 2.95, 0, 'cemento'); [B(m, '#8a7a5a', 2.44, .8, .1, 0, 1.85, z) for z in (-4.6, -3, -1.5, 0, 1.5, 3, 4.6)]
    for x in (-1.1, 1.1):
        for z in (-3.1, 3.1): m.torno('#1a1a1a', [(0, -.14), (.48, -.14), (.48, .14), (0, .14)], 9, 'cuero', x=x, y=.48, z=z, rz=np.pi / 2)
    B(m, '#e0d9b0', 1.2, .3, .04, 0, 2.62, 4.82)
@cosa
def farol(m): C(m, '#3a3f3a', .1, .4, n=6); C(m, '#4a4f4a', .05, 5.0, n=5); B(m, '#4a4f4a', .06, .06, 1.6, 0, 4.95, .75); B(m, '#5a5f5a', .22, .1, .5, 0, 4.86, 1.5); B(m, '#c9d0d2', .24, .05, .5, 0, 4.98, 1.5, 'cemento')
@cosa
def semaforo(m): C(m, '#3a3f3a', .06, 2.6, n=5); B(m, '#2a2d2a', .26, .75, .22, 0, 2.4); [B(m, c, .14, .14, .02, 0, y, .12, 'plastico') for c, y in (('#5a1a14', 2.92), ('#5a4a14', 2.7), ('#1a4a2a', 2.48))]
@cosa
def poste(m): C(m, '#4f3f2c', .11, 6.4, n=6, r1=.08, mat='madera'); B(m, '#4f3f2c', 1.5, .1, .1, 0, 5.8, 0, 'madera'); [C(m, '#8a9a94', .04, .1, x, 5.9, 0, 4) for x in (-.6, 0, .6)]
@cosa
def arbol(m):
    g = np.random.default_rng(9); m.tubo('#3a3026', [(0, 0, 0), (.06, 1.2, 0), (0, 2.6, .1), (.1, 4.2, 0)], [.17, .13, .09, .03], 5, 'madera')
    for i in range(7): a = i * 2.4; y = 1.7 + i * .33; r = 1.3 - i * .1; q = np.array([np.cos(a), .75, np.sin(a)]); p = np.array([.04, y, .05]); m.tubo('#3a3026', [p, p + q * r * .5, p + q * r + [0, .1, 0]], [.055, .035, .01], 4, 'madera'); s = p + q * r * .8; m.tubo('#c9d0d2', [p + q * r * .3 + [0, .06, 0], s + [0, .05, 0]], [.04, .015], 3, 'cemento')
@cosa
def pino(m): C(m, '#3a3026', .12, .8, n=5, mat='madera'); [C(m, c, r, h, 0, y, 0, 7, 0.02, 'tela') for c, r, h, y in (('#2c3a30', 1.1, 1.6, .6), ('#33443a', .9, 1.5, 1.4), ('#b9c4c6', .68, 1.4, 2.3))]
@cosa
def tacho(m): C(m, '#4a5a52', .26, .8, 0, 0, .28, 7, .3); C(m, '#3a4a42', .32, .06, 0, .8, .28, 7)
@cosa
def contenedor(m): B(m, '#3f5a3a', 1.7, 1.0, .95, 0, .12, .55); m.caja('#2f4a2c', 1.74, .06, 1.02, 0, 1.16, .55, b=0, fino=True, rx=-.08); B(m, '#c9d0d2', 1.6, .06, .9, 0, 1.2, .55, 'cemento')
@cosa
def kiosco(m): B(m, '#2f5a4a', 2.4, 1.0, 1.5, 0, 0, .8); B(m, '#26483c', 2.4, 1.3, .1, 0, 1.0, .1); [B(m, '#26483c', .1, 1.3, 1.5, x, 1.0, .8) for x in (-1.15, 1.15)]; B(m, '#2f5a4a', 2.7, .12, 2.0, 0, 2.3, 1.0); B(m, '#c9d0d2', 2.6, .1, 1.9, 0, 2.42, 1.0, 'cemento'); [B(m, ['#8a3a2a', '#c9a83a', '#5a7a8a', '#a99a7a'][i % 4], .24, .32, .02, -.9 + i * .3, 1.2, .17, 'tela') for i in range(7)]
@cosa
def parada(m): [B(m, '#4a4f4a', .06, 2.3, .06, x, 0, .1) for x in (-1.3, 1.3)]; B(m, '#5a6f78', 2.8, .08, 1.2, 0, 2.3, .6); B(m, '#c9d0d2', 2.7, .08, 1.1, 0, 2.38, .6, 'cemento'); B(m, '#6b4d32', 1.8, .06, .4, 0, .45, .35, 'madera'); B(m, '#4a4f4a', 1.6, .4, .06, 0, 0, .35)
@cosa
def tumba(m): B(m, '#8a8f8c', .5, .8, .14, mat='cemento'); B(m, '#c9d0d2', .54, .06, .18, 0, .8, 0, 'cemento')
@cosa
def hamaca(m): [m.tubo('#7a3a2c', [(x, 0, -.8), (x, 2.2, 0), (x, 0, .8)], .04, 4) for x in (-1.5, 1.5)]; B(m, '#7a3a2c', 3.0, .06, .06, 0, 2.17); [(B(m, '#26282a', .015, 1.6, .015, x + e, .58, 0), B(m, '#26282a', .015, 1.6, .015, x - e, .58, 0), B(m, '#5a4028', .5, .04, .2, x, .56, 0, 'madera')) for x in (-.7, .7) for e in (.22,)]
@cosa
def bunkpuerta(m): B(m, '#5a625a', 1.4, 2.2, .14); m.aro('#8a8f84', .3, .03, 10, m=4, y=1.15, z=.14); [B(m, '#6b736a', 1.3, .1, .04, 0, y, .08) for y in (.3, 1.9)]
@cosa
def carro(m): # el carrito del vendedor ambulante
    B(m, '#7a4a28', 1.3, .5, .8, 0, .45, 0, 'madera'); B(m, '#5a3820', 1.4, .06, .9, 0, .95, 0, 'madera'); [m.torno('#2a2420', [(0, -.04), (.34, -.04), (.34, .04), (0, .04)], 10, 'madera', x=x, y=.34, z=.1, rz=np.pi / 2) for x in (-.72, .72)]; [B(m, '#4a4f4a', .04, 1.2, .04, x, .98, z) for x in (-.62, .62) for z in (-.38, .38)]; B(m, '#8a3a2a', 1.6, .06, 1.1, 0, 2.16, 0, 'tela'); B(m, '#c9d0d2', 1.5, .05, 1.0, 0, 2.22, 0, 'cemento'); m.tubo('#5a3820', [(-.5, .8, -.45), (-.45, .95, -1.0), (.45, .95, -1.0), (.5, .8, -.45)], .025, 4, 'madera')
    B(m, '#ffb347', .14, .2, .14, .5, 1.75, .36, 'brillo')
# ---- agarrables nuevos ----
@cosa
def municion(m): B(m, '#4a5232', .16, .09, .1, 0, -.045); B(m, '#c9a83a', .1, .04, .002, 0, -.02, .051); B(m, '#3a4228', .165, .02, .105, 0, .035)
@cosa
def matafuego(m): m.torno('#a82a1c', [(0, -.3), (.075, -.3), (.075, .1), (.03, .16), (.03, .2), (0, .2)], 8); B(m, '#2a2d2a', .03, .04, .14, 0, .2, .02); m.tubo('#1a1a1a', [(0, .19, -.03), (.09, .1, -.02), (.1, -.1, 0)], .012, 4, 'cuero')
@cosa
def lampazo(m): m.tubo('#8a6a42', [(0, .35, 0), (0, -1.0, 0)], .014, 5, 'madera'); [m.tubo('#b0a890', [(0, -.98, 0), (np.cos(a) * .1, -1.12, np.sin(a) * .1), (np.cos(a) * .13, -1.22, np.sin(a) * .13)], .02, 3, 'tela') for a in np.arange(8) * .785]
@cosa
def bidon(m): B(m, '#a83a24', .26, .32, .14, 0, -.16); B(m, '#8a2f1c', .12, .04, .03, 0, .18); C(m, '#26282a', .025, .05, .09, .16, 0, 5)
@cosa
def frasco(m): C(m, '#a8682a', .03, .08, 0, -.045, 0, 7, mat='plastico'); C(m, '#d6d8cf', .032, .02, 0, .035, 0, 7, mat='plastico'); C(m, '#d6cfa8', .031, .04, 0, -.03, 0, 7, mat='tela')
@cosa
def chatarra(m): m.torno('#8a7a5a', [(0, -.012), (.06, -.012), (.06, .012), (0, .012)], 7); B(m, '#7a4a2a', .14, .025, .03, .02, .01, .02, ry=.6); C(m, '#8f968f', .018, .06, -.03, .0, -.02, 6)
@cosa
def semillas(m): B(m, '#d9c48a', .1, .14, .01, 0, -.07, 0, 'tela'); B(m, '#5f8a3c', .07, .07, .002, 0, -.05, .006, 'tela')
@cosa
def papel(m): B(m, '#d6cba0', .15, .002, .21, 0, 0, 0, 'tela'); [B(m, '#4a4438', .1, .001, .008, 0, .002, z, 'tela') for z in (-.07, -.04, -.01, .02, .05)]
@cosa
def cano(m): m.tubo('#6f6a60', [(0, 0, .12), (0, 0, -.62)], .017, 6); m.torno('#5a4a3c', [(0, -.03), (.026, -.03), (.026, .03), (0, .03)], 6, z=-.6, rx=1.57)
@cosa
def bolsa(m): B(m, '#4a3a26', .52, .31, .02, 0, -.31, -.03, 'tela'); [B(m, '#6b5636', .54, .012, .05, 0, -.105 * i - .005, -.005, 'cuero') for i in range(4)]; [B(m, '#5a482e', .01, .31, .045, x, -.31, -.005, 'cuero') for x in (-.25, -.15, -.05, .05, .15, .25)]
print('ciudad', guarda(SAL + '/ciudad.dat', A) // 1024, 'KB', {k: sum(len(i) for i in m.I) for k, m in A.items()})

# ---- texturas: 16 capas de 64 × 64 en grises con un poco de color ----
g = np.random.default_rng(11); N = 64; yy, xx = np.mgrid[0:N, 0:N]
def ru(e, s=1.): # ruido repetible
    k = g.random((e, e)); k = np.pad(k, ((0, 1), (0, 1)), 'wrap'); u = np.arange(N) * e / N; i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); a = k[np.ix_(i, i)] * (1 - f[None]) + k[np.ix_(i, i + 1)] * f[None]; b = k[np.ix_(i + 1, i)] * (1 - f[None]) + k[np.ix_(i + 1, i + 1)] * f[None]; return (a * (1 - f[:, None]) + b * f[:, None] - .5) * s
base = lambda c=.75: c + ru(4, .22) + ru(8, .16) + ru(32, .12)
def manchas(t, k=.55, c=(.62, .5, .38)): m = np.clip((ru(4) + ru(8, .5) - .12) * 5, 0, 1) * k; return t[..., None] * (1 - m[..., None]) + t[..., None] * np.array(c) * m[..., None]
def juntas(t, w, h, tr=False, osc=.5): y = yy // h; x = (xx + (w // 2 if tr else 0) * (y % 2)) % w; t = t * (1 + (g.random((N // h + 1, N // w + 2))[y, ((xx + (w // 2 if tr else 0) * (y % 2)) // w)] - .5) * .25); t[(yy % h == 0) | (x == 0)] *= osc; return t
T = [manchas(base(.8)), manchas(juntas(base(.72), 16, 8, True), .3), manchas(base(.68) + (g.random((N, N)) < .02) * -.2, .3, (.6, .6, .6)), manchas(juntas(base(.8), 16, 16), .5), manchas(juntas(base(.88), 8, 8, osc=.72), .45, (.55, .42, .32)), manchas(juntas(base(.7) + np.sin(yy * .9 + ru(4, 9)) * .06, 32, 8, True, .45), .25),
     manchas(base(.5) + (g.random((N, N)) - .5) * .16, .3, (.7, .7, .75)), manchas(juntas(base(.72), 8, 8, osc=.8) * (1 - .3 * ((yy % 32 == 0) | (xx % 32 == 0))), .3), manchas(base(.7) * (.82 + .18 * np.sin(xx * np.pi / 4)), .7, (.75, .42, .25)), manchas(base(.62) + (g.random((N, N)) - .5) * .2, .4), manchas(juntas(base(.82), 32, 32, osc=.6) - (g.random((N, N)) < .06) * .12, .5),
     (lambda q: np.stack([q + k for k in (-.03, 0, .03)], -1))(.86 + ru(8, .14) + ru(16, .08)), None, manchas(base(.55) + (g.random((N, N)) - .5) * .12, .5, (.6, .6, .5)), manchas(base(.7) * np.where(yy % 8 < 2, .6, 1), .5, (.7, .45, .3)), manchas(base(.78) * np.where((xx // 8 + yy // 16) % 2 == 0, .9, 1), .5)]
v = np.full((N, N, 3), .16) + ru(4, .1)[..., None]; v[(xx % 32 < 3) | (yy % 32 < 3)] = .55; v[(abs((xx % 32) - (yy % 32) * .6 - 4) < 1.2) & (yy % 32 > 4)] = .34; T[12] = v
im = np.concatenate(T, 0); b = io.BytesIO(); Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(b, 'PNG'); b = b.getvalue()
h = json.dumps({'t': [0, len(b)]}).encode(); raw = struct.pack('<I', len(h)) + h + b; open(SAL + '/texciu.dat', 'wb').write(struct.pack('<I', len(raw)) + zstandard.ZstdCompressor(level=19).compress(raw)); print('texturas', len(b) // 1024, 'KB')
Image.fromarray((np.clip(np.concatenate([np.concatenate(T[i:i + 4], 1) for i in (0, 4, 8, 12)], 0), 0, 1) * 255).astype(np.uint8)).resize((768, 768), 0).save('/tmp/w/tex.png')
