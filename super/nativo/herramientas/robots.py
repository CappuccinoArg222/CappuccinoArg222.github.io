"""Los robots que manejan los jugadores: cinco cuerpos, gorros, insignias, brazos y manos por tramos, pilas, mejoras y la mochila. Frente hacia +z, origen en los ojos.
Material 10 = pintura principal, 11 = pintura secundaria, 12 = luz: los pinta robot.gdshader con los colores de cada jugador."""
from cosas import *
P1, P2, LUZ = 10, 11, 12; pi = np.pi; B = '#ffffff'; MT = '#8f9288'; OS = '#33322f'; GO = '#1f1d1b'; LAT = '#c79a4a'
def tor(m, x, y, z, n, eje): # tornillos en ronda
    [m.tornillo(x + (np.cos(a) * n[1] if eje != 'x' else 0), y + np.sin(a) * n[1], z + (np.cos(a) * n[1] if eje == 'x' else 0), 'z' if eje == 'z' else eje, LAT) for a in np.arange(n[0]) * 2 * pi / n[0]]
def ojo(m, x, y, z, r, borde=.35, ry=0, rx=0): # faro con visera de metal
    R = rot(rx, ry, 0); c = np.array([x, y, z]); q = lambda *v: dict(zip('xyz', c + R @ np.array(v)))
    m.torno(OS, [(r * .8, -.02), (r * (1 + borde), -.018), (r * (1 + borde), .012), (r * 1.05, .02), (r * .98, .006)], 24, 'plastico', rx=pi / 2 + rx, ry=ry, **q(0, 0, 0)) if ry == 0 else m.torno(OS, [(r * .8, -.02), (r * 1.3, .0), (r, .02)], 20, 'plastico', x=x, y=y, z=z, rx=pi / 2)
    m.torno(B, [(r * .98, .0), (r * .9, .008), (r * .5, .016), (0, .019)], 22, LUZ, rx=pi / 2 + rx, x=x, y=y, z=z)
    m.torno(GO, [(r * .34, .0175), (r * .3, .021), (0, .023)], 14, 'plastico', rx=pi / 2 + rx, x=x, y=y, z=z)
# ---------- cuerpos ----------
def olla(m): # una olla a presión con patas de nada
    f = une(.05, elipse((0, -.03, 0), (.265, .215, .25)), bloque((0, -.16, 0), (.17, .06, .16), .05)); f = resta(.012, f, bloque((0, .015, .2), (.185, .052, .12), .045)); m.sdf(f, B, P1, (-.3, -.26, -.3), (.3, .22, .3), .014, 2600)
    m.sdf(bloque((0, .015, .165), (.18, .045, .05), .04), GO, 'plastico', (-.2, -.05, .1), (.2, .08, .24), .012, 300); [m.sdf(elipse((e * .083, .017, .212), (.036, .03, .016)), B, LUZ, (e * .083 - .05, -.03, .18), (e * .083 + .05, .06, .24), .006, 220) for e in (-1, 1)]
    m.torno(MT, [(.262, -.07), (.275, -.066), (.275, -.048), (.262, -.044)], 40); m.torno(B, [(.0, .205), (.2, .16), (.215, .15), (.21, .135), (.19, .13)], 32, P2); m.torno(LAT, [(.03, .19), (.028, .215), (.018, .22), (.018, .235), (0, .238)], 14); tor(m, 0, 0, 0, (0, 0), 'z')
    [m.tubo(OS, [(e * .2, .1, 0), (e * .275, .15, 0), (e * .285, .1, 0), (e * .26, .03, 0)], .014, 8, 'plastico') for e in (-1, 1)]; m.torno('#e8dcc0', [(.03, 0), (.036, .004), (.034, .014), (0, .015)], 18, rx=pi / 2, x=.0, y=-.12, z=.215); m.caja('#a8402c', .004, .02, .003, .004, -.114, .232, rz=.5)
    for i in range(12): a = i * pi / 6 + .26; m.bola(LAT, .009, 7, x=np.sin(a) * .274, y=-.057, z=np.cos(a) * .274)
def radio(m): # radio de capilla: arco, parlante de tela y un dial enorme por ojo
    arco = lambda p: np.maximum(np.where(p[:, 1] < .02, abs(p[:, 0]) - .225, np.hypot(p[:, 0], p[:, 1] - .02) - .225), np.maximum(abs(p[:, 2] + .01) - .165, -.225 - p[:, 1])); f = infla(arco, .012)
    f = resta(.01, f, elipse((0, .045, .19), (.128, .128, .05))); f = resta(.01, f, bloque((0, -.145, .19), (.17, .055, .035), .02)); m.sdf(f, B, P1, (-.28, -.27, -.22), (.28, .29, .2), .014, 2600)
    m.sdf(bloque((0, -.145, .158), (.165, .05, .008), .006), '#b99a62', 'tela', (-.19, -.22, .12), (.19, -.07, .19), .02, 120); [m.caja(B, .014, .104, .014, -.13 + i * .052, -.145, .172, .004, P2) for i in range(6)]
    m.torno(LAT, [(.128, -.02), (.142, -.006), (.14, .012), (.122, .014), (.118, .0)], 36, rx=pi / 2, y=.045, z=.165); m.torno('#e9dfc4', [(0, .0), (.118, .0), (.118, .004), (0, .005)], 32, 'plastico', rx=pi / 2, y=.045, z=.158); m.torno(B, [(.072, .0), (.07, .012), (.04, .024), (0, .028)], 28, LUZ, rx=pi / 2, y=.045, z=.163); m.torno(GO, [(.026, .026), (.024, .031), (0, .033)], 18, 'plastico', rx=pi / 2, y=.045, z=.163)
    [m.caja(OS, .004, .016, .003, np.sin(a) * .098, .045 + np.cos(a) * .098, .166, rz=-a, mat='plastico') for a in np.linspace(-2.2, 2.2, 13)]; m.caja('#a8402c', .005, .1, .003, .03, .09, .168, rz=-.6, mat='plastico')
    [m.torno(OS, [(.024, 0), (.026, .006), (.022, .026), (0, .028)], 14, 'plastico', rz=-e * pi / 2, x=e * .236, y=-.05, z=.06) for e in (-1, 1)]; m.aro(MT, .225, .008, 26, pi, 0, 6, y=.02, z=-.13); m.caja(B, .36, .025, .3, 0, -.232, -.01, .01, P2)
def tele(m): # televisor de tubo: la cara es la pantalla
    f = une(.03, bloque((0, 0, .05), (.25, .195, .13), .05), bloque((0, .0, -.12), (.17, .14, .1), .06)); f = resta(.012, f, bloque((-.035, .012, .2), (.172, .142, .055), .045)); m.sdf(f, B, P1, (-.28, -.23, -.25), (.28, .23, .22), .014, 2400)
    m.sdf(corta(elipse((-.035, .012, -.02), (.26, .22, .185)), bloque((-.035, .012, .15), (.168, .138, .09), .04)), '#12201f', 'plastico', (-.24, -.16, .05), (.17, .18, .2), .012, 700)
    [m.sdf(elipse((-.035 + e * .066, .04, .157), (.021, .036, .012)), B, LUZ, (-.035 + e * .066 - .03, -.01, .13), (-.035 + e * .066 + .03, .09, .18), .006, 160) for e in (-1, 1)]; m.tubo(B, [(-.035 + np.sin(a) * .075, -.03 - np.cos(a) * .045, .16 - abs(np.sin(a)) * .01) for a in np.linspace(-1.1, 1.1, 11)], .0065, 6, LUZ)
    [m.torno(LAT, [(.024, 0), (.027, .004), (.022, .02), (0, .022)], 16, rx=pi / 2, x=.19, y=.1 - i * .068, z=.178) for i in range(2)]; [m.caja(OS, .07, .007, .006, .19, -.055 - i * .02, .18, .002, 'plastico') for i in range(5)]
    m.caja(B, .5, .03, .02, 0, -.17, .175, .008, P2); [m.caja(OS, .1, .006, .16, 0, .12 - i * .03, -.17 - i * .012, .002, 'plastico') for i in range(4)]; [m.caja(MT, .03, .02, .2, e * .245, .13, .05, .006) for e in (-1, 1)]
def escafandra(m): # casco de buzo con tres ventanas
    f = elipse((0, .0, 0), (.24, .235, .235)); f = resta(.008, f, elipse((0, .015, .26), (.14, .118, .1))); m.sdf(f, B, P1, (-.27, -.26, -.27), (.27, .26, .27), .014, 2400)
    m.aro(LAT, .132, .02, 32, m=10, y=.015, z=.198); m.sdf(elipse((0, .015, .14), (.125, .11, .07)), '#142624', 'plastico', (-.14, -.12, .08), (.14, .15, .23), .012, 420); [m.sdf(elipse((e * .052, .018, .203), (.027, .027, .014)), B, LUZ, (e * .052 - .04, -.02, .18), (e * .052 + .04, .06, .23), .006, 200) for e in (-1, 1)]
    [m.tubo(LAT, [(x, .015 - .125, .2), (x * 1.05, .015, .236), (x, .015 + .125, .2)], .0065, 7) for x in (-.001,)]; [m.aro(LAT, .07, .014, 22, m=8, ry=e * pi / 2, x=e * .222, y=.03, z=.02) for e in (-1, 1)]; [m.torno('#142624', [(.066, .0), (.05, .012), (0, .018)], 20, 'plastico', rz=-e * pi / 2, x=e * .222, y=.03, z=.02) for e in (-1, 1)]
    m.torno(B, [(.16, -.255), (.255, -.25), (.265, -.235), (.262, -.215), (.2, -.19), (.17, -.17)], 36, P2); [m.torno(LAT, [(.014, 0), (.014, .012), (.006, .016), (0, .017)], 7, x=np.sin(a) * .235, z=np.cos(a) * .235, y=-.222) for a in np.arange(10) * pi / 5 + .31]
    [m.torno(LAT, [(.011, 0), (.011, .01), (0, .013)], 7, rx=pi / 2, x=np.sin(a) * .132, y=.015 + np.cos(a) * .132, z=.214) for a in np.arange(8) * pi / 4]; m.torno(LAT, [(.05, .215), (.05, .235), (.03, .24), (.024, .262), (0, .265)], 16)
def cafetera(m): # cilindro con visor corrido y tapa de percoladora
    m.torno(B, [(.0, -.235), (.17, -.235), (.19, -.222), (.2, -.05), (.196, -.02)], 40, P1); m.torno(GO, [(.187, -.025), (.187, .075)], 40, 'plastico'); m.torno(B, [(.198, .07), (.198, .13), (.186, .15), (.15, .152)], 40, P1); m.torno(MT, [(.201, -.03), (.206, -.026), (.206, -.014), (.2, -.01)], 40); m.torno(MT, [(.2, .062), (.206, .066), (.206, .078), (.2, .082)], 40)
    m.torno(B, [(.19, .15), (.185, .165), (.12, .205), (.05, .222), (.045, .23)], 36, P2); m.torno('#12201f', [(.045, .228), (.047, .25), (.03, .272), (0, .276)], 18, 'plastico'); m.torno(B, [(.02, .27), (.014, .284), (0, .288)], 12, LUZ)
    for e in (-1, 1): a = e * .36; m.caja(B, .062, .062, .012, np.sin(a) * .19, .026, np.cos(a) * .19, .005, LUZ, ry=a); m.caja(OS, .074, .012, .012, np.sin(a) * .196, .06 - .0, np.cos(a) * .196, .003, 'plastico', ry=a, rz=-e * .16)
    [m.caja(B, .02, .006, .006, np.sin(a) * .191, -.004, np.cos(a) * .191, .001, LUZ, ry=a) for a in (-.12, 0, .12)]; m.tubo(LAT, [(.19, -.17, .06), (.25, -.15, .08), (.275, -.07, .09), (.27, .0, .09)], [.02, .017, .013, .011], 10); m.tubo(OS, [(-.19, .1, 0), (-.27, .09, 0), (-.285, -.05, 0), (-.195, -.12, 0)], .015, 8, 'plastico')
    m.torno('#e8dcc0', [(.034, 0), (.04, .004), (.038, .014), (0, .015)], 20, rx=pi / 2, y=-.13, z=.19); [m.caja(OS, .003, .01, .002, np.sin(a) * .027, -.13 + np.cos(a) * .027, .206, rz=-a, mat='plastico') for a in np.linspace(-2, 2, 7)]; m.caja('#a8402c', .003, .026, .003, .006, -.12, .207, rz=-.7, mat='plastico')
# ---------- lo de abajo: pecho, quilla y propulsor ----------
def quilla(m):
    m.torno(OS, [(.075, -.21), (.085, -.235), (.07, -.25), (.085, -.265), (.07, -.28), (.085, -.295), (.075, -.31)], 22, 'cuero'); f = une(.04, bloque((0, -.38, 0), (.15, .075, .095), .05), elipse((0, -.47, 0), (.1, .08, .08))); f = resta(.008, f, bloque((0, -.37, .1), (.062, .045, .02), .01)); m.sdf(f, B, P1, (-.2, -.56, -.14), (.2, -.28, .14), .013, 1300)
    m.caja(GO, .118, .084, .01, 0, -.37, .083, .004, 'plastico'); m.torno(B, [(.105, -.505), (.112, -.5), (.112, -.485), (.104, -.478)], 28, P2); m.torno(OS, [(.05, -.6), (.075, -.6), (.092, -.57), (.095, -.53), (.08, -.51)], 26, 'plastico'); m.torno(B, [(.0, -.585), (.052, -.592), (.066, -.594), (.07, -.588)], 24, LUZ); m.torno(B, [(.096, -.552), (.099, -.549), (.099, -.541), (.096, -.538)], 26, LUZ)
    [m.caja(B, .05, .02, .15, e * .135, -.33, 0, .008, P2) for e in (-1, 1)]; [m.tubo(OS, [(e * .05, -.29, -.07), (e * .09, -.36, -.12), (e * .05, -.46, -.09)], .011, 7, 'cuero') for e in (-1, 1)]
def hombro(m): m.bola(OS, .05, 16, 'plastico'); m.torno(B, [(.0, .062), (.035, .058), (.062, .035), (.068, .005), (.06, .0), (.05, .02)], 22, P1); m.torno(LAT, [(.0, .066), (.012, .066), (.012, .06)], 8)
def brazo(m): # tramo de 1 de largo hacia +y: se estira al largo que haga falta
    m.torno(MT, [(.017, .0), (.017, 1.)], 12); m.torno(B, [(.02, .16), (.034, .17), (.038, .24), (.036, .74), (.03, .8), (.02, .81)], 16, P1); m.torno(B, [(.039, .44), (.041, .45), (.041, .53), (.039, .54)], 16, P2); m.tubo(OS, [(.03, .06, 0), (.05, .3, 0), (.05, .68, 0), (.03, .94, 0)], .007, 6, 'cuero')
def codo(m): m.torno(B, [(0, -.036), (.034, -.034), (.038, -.026), (.038, .026), (.034, .034), (0, .036)], 18, P2, rz=pi / 2); m.torno(LAT, [(0, .04), (.014, .039), (.016, .034)], 8, rz=pi / 2); m.torno(LAT, [(0, .04), (.014, .039), (.016, .034)], 8, rz=-pi / 2)
def palma(m): # y = hacia los dedos, z = dorso
    f = une(.012, bloque((0, .046, .0), (.04, .042, .015), .012), bloque((0, .008, 0), (.026, .02, .017), .01)); m.sdf(f, OS, 'plastico', (-.06, -.02, -.03), (.06, .1, .03), .006, 420); m.caja(B, .07, .06, .012, 0, .05, .02, .008, P1); m.caja(B, .03, .012, .004, 0, .05, .0275, .001, LUZ); m.torno(MT, [(0, -.03), (.022, -.03), (.026, -.026), (.026, .004), (.022, .008), (0, .008)], 16)
def falange(m): m.torno(MT, [(0, -.05), (.62, .0), (.62, .1)], 8); m.torno(B, [(.7, .1), (1., .18), (1., .8), (.72, .9)], 10, P1); m.torno(OS, [(.6, .86), (.7, .92), (.5, 1.04), (0, 1.06)], 8, 'plastico')
def yema(m): m.torno(MT, [(.55, .0), (.6, .08)], 8); m.torno(B, [(.72, .08), (.98, .16), (.95, .5), (.8, .62)], 10, P2); m.torno(GO, [(.86, .52), (.8, .85), (.45, 1.02), (0, 1.06)], 10, 'cuero')
# ---------- gorros: apoyan en y = 0 ----------
def antena(m): m.torno(MT, [(.03, -.03), (.026, .01), (.008, .02)], 12); m.tubo(MT, [(0, 0, 0), (.004, .1, 0), (.012, .2, -.01)], [.006, .004, .003], 6); m.bola(B, .017, 10, LUZ, x=.012, y=.21, z=-.01); [m.aro(LAT, .02 - i * .004, .0025, 12, m=5, rx=pi / 2, y=.05 + i * .035, x=.002) for i in range(3)]
def helice_b(m): m.torno(B, [(.13, -.05), (.125, -.01), (.09, .03), (.03, .045), (0, .046)], 26, P2); m.torno(MT, [(.01, .04), (.01, .1), (0, .102)], 10)
def helice(m): [m.caja(['#a8402c', '#d9c23a', '#3f5f9a'][i], .13, .006, .036, np.cos(a) * .072, 0, -np.sin(a) * .072, .003, 'plastico', ry=a, rx=.25) for i, a in enumerate(np.arange(3) * 2 * pi / 3)]; m.bola(LAT, .015, 10)
def galera(m): m.torno('#26241f', [(0, -.012), (.17, -.014), (.175, -.008), (.17, .0), (.11, .002), (.104, .02), (.112, .17), (.108, .178), (0, .18)], 32, 'tela'); m.torno(B, [(.1055, .014), (.1075, .016), (.109, .05), (.1075, .052)], 32, P2)
def lampara(m): m.caja(OS, .3, .02, .03, 0, -.03, .06, .006, 'cuero'); m.torno(MT, [(.05, -.05), (.056, -.045), (.05, .02), (.04, .03)], 20, rx=pi / 2, y=.02, z=.12); m.torno(B, [(.046, .0), (.03, .01), (0, .014)], 18, LUZ, rx=pi / 2, y=.02, z=.145); m.caja(OS, .03, .05, .05, 0, -.01, .07, .006, 'plastico')
def periscopio(m): m.torno(MT, [(.03, -.04), (.032, .0), (.024, .01), (.024, .1), (.028, .105)], 14); m.sdf(une(.015, capsula((0, .1, 0), (0, .16, 0), .03), capsula((0, .16, 0), (0, .165, .05), .03)), B, P2, (-.05, .05, -.05), (.05, .21, .1), .01, 420); m.torno(B, [(.022, .0), (.014, .006), (0, .008)], 14, LUZ, rx=pi / 2, y=.165, z=.082)
def corona(m): m.torno(LAT, [(.112, -.02), (.12, -.018), (.12, .02), (.112, .022)], 32); [m.torno(LAT, [(.02, 0), (.012, .035), (0, .055)], 6, x=np.sin(a) * .116, y=.018, z=np.cos(a) * .116) for a in np.arange(9) * 2 * pi / 9]; [m.torno(MT, [(.008, -.006), (.018, -.006), (.018, .006), (.008, .006)], 6, rx=pi / 2, ry=a, x=np.sin(a) * .124, y=.0, z=np.cos(a) * .124) for a in np.arange(9) * 2 * pi / 9 + .35]
def mono(m): [m.sdf(elipse((e * .07, .03, 0), (.066, .042 , .026)), B, P2, (-.14, -.03, -.05), (.14, .09, .05), .012, 300) for e in (-1, 1)]; m.bola(LAT, .026, 12, y=.03, z=.012)
# ---------- insignias del pecho: 9 cm, de frente ----------
def plano(m, c, pts, z=.0, g=.006, mat=LUZ): # figura plana con espesor
    q = np.array(pts); n = len(q); k = q.mean(0); P = np.concatenate([np.c_[q, np.full(n, g)], [[*k, g]]]); m.pon(P, np.tile([0, 0, 1.], (n + 1, 1)), [[n, i, (i + 1) % n] for i in range(n)], c, mat, z=z)
def i_estrella(m): plano(m, B, [(np.sin(a) * (.036 if i % 2 == 0 else .015), np.cos(a) * (.036 if i % 2 == 0 else .015)) for i, a in enumerate(-np.arange(10) * pi / 5)])
def i_corazon(m): plano(m, B, [(-.0021 * 16 * np.sin(a) ** 3, .0021 * (13 * np.cos(a) - 5 * np.cos(2 * a) - 2 * np.cos(3 * a) - np.cos(4 * a))) for a in np.linspace(0, 2 * pi, 28)[:-1]])
def i_tuerca(m): m.torno(B, [(.015, 0), (.034, 0), (.034, .008), (.015, .008), (.015, 0)], 6, LUZ, rx=pi / 2)
def i_mate(m): m.torno(B, [(0, -.03), (.018, -.028), (.029, -.01), (.026, .012), (.02, .018)], 18, LUZ, sz=.3, x=-.004); m.tubo(LAT, [(0, .01, .004), (.018, .038, .004), (.028, .04, .004)], .003, 6)
def i_trebol(m): [m.torno(B, [(.0145, 0), (.0145, .006), (0, .008)], 14, LUZ, rx=pi / 2, x=np.sin(a) * .0165, y=.006 + np.cos(a) * .0165) for a in (0, 2.1, -2.1)]; m.caja(B, .005, .026, .006, 0, -.022, .003, .001, LUZ)
# ---------- pilas, mejoras y mochila ----------
def pila(m): m.torno(B, [(0, -.05), (.024, -.05), (.027, -.046), (.027, .034), (.024, .038), (.0, .038)], 22, P1); m.torno(LAT, [(.0, .038), (.012, .038), (.012, .048), (.009, .051), (0, .051)], 14); m.torno(OS, [(.0275, -.03), (.0282, -.029), (.0282, -.022), (.0275, -.021)], 22, 'plastico'); m.torno(OS, [(.0275, .016), (.0282, .017), (.0282, .024), (.0275, .025)], 22, 'plastico')
def pila_luz(m): m.torno(B, [(.0274, 0), (.0284, .001), (.0284, .034), (.0274, .035)], 22, LUZ, y=-.019) # se achica según la carga
def modulo(m): m.caja(OS, .072, .05, .022, 0, 0, 0, .006, 'plastico'); m.caja(B, .06, .036, .006, 0, .003, .011, .004, P1); [m.caja(LAT, .006, .012, .012, -.025 + i * .0125, -.028, 0, .001) for i in range(5)]; m.caja(B, .012, .006, .004, .02, .014, .0145, .001, LUZ)
def mochila(m): # cerrada, a la espalda: origen en su centro, espalda del robot hacia +z
    f = une(.02, bloque((0, 0, -.02), (.14, .16, .062), .04), bloque((0, -.06, -.085), (.1, .07, .03), .025)); m.sdf(f, '#6b5236', 'cuero', (-.18, -.2, -.15), (.18, .2, .08), .014, 1100); m.sdf(bloque((0, .1, -.03), (.148, .075, .072), .035), B, P2, (-.18, .0, -.13), (.18, .2, .06), .014, 500)
    [m.caja('#3a2a1c', .022, .16, .012, e * .07, .01, -.105, .004, 'cuero') for e in (-1, 1)]; [m.caja(LAT, .032, .026, .012, e * .07, -.02, -.112, .004) for e in (-1, 1)]; m.tubo('#3a2a1c', [(-.04, .17, -.02), (-.03, .205, -.02), (.03, .205, -.02), (.04, .17, -.02)], .009, 8, 'cuero'); [m.torno(MT, [(.03, -.1), (.034, -.09), (.034, .08), (.028, .095), (0, .1)], 14, x=e * .165, y=-.04, z=-.02) for e in (-1, 1)]
def abierta(m): # abierta, delante del jugador: mira a +z; las bahías están en moch.gd
    m.sdf(resta(.008, bloque((0, 0, -.03), (.27, .135, .05), .03), bloque((0, .0, .012), (.25, .115, .035), .02)), '#6b5236', 'cuero', (-.3, -.16, -.1), (.3, .16, .04), .013, 1300); m.caja('#2a2622', .5, .23, .006, 0, 0, -.022, .004, 'tela')
    m.sdf(resta(.008, bloque((0, .235, -.05), (.27, .085, .032), .025), bloque((0, .235, -.02), (.25, .068, .026), .018)), '#6b5236', 'cuero', (-.3, .13, -.1), (.3, .34, .0), .013, 900); m.caja(B, .5, .138, .005, 0, .235, -.043, .004, P2); m.caja('#3a2a1c', .5, .03, .02, 0, .142, -.05, .008, 'cuero')
    [m.aro(LAT if i else B, .04, .004, 22, m=6, x=x, y=y, z=-.014) for i, (x, y) in enumerate(BAH[:0])]; m.caja(OS, .012, .2, .02, -.075, 0, -.014, .004, 'plastico'); [m.caja(LAT, .03, .02, .014, e * .2, -.132, .012, .004) for e in (-1, 1)]; [m.caja(OS, .13, .07, .008, -.16 + i * .16, .235, -.04, .008, 'plastico') for i in range(3)]
    for i in range(6): m.torno(OS, [(.034, .0), (.036, .012), (.032, .012), (.031, .002), (0, .001)], 18, 'plastico', rx=pi / 2, x=-.005 + (i % 3) * .092, y=.056 - (i // 3) * .112, z=-.02)
    m.torno(B, [(.043, .0), (.047, .003), (.047, .012), (.041, .014)], 26, LUZ, rx=pi / 2, x=-.17, y=.056, z=-.02); m.torno(LAT, [(.036, .0), (.04, .003), (.04, .012), (.034, .014)], 24, rx=pi / 2, x=-.17, y=-.056, z=-.02); m.caja(LAT, .02, .05, .01, -.225, -.056, -.014, .003)
BAH = []
SOLO = 'olla radio tele escafandra cafetera quilla hombro brazo codo palma falange yema antena helice_b helice galera lampara periscopio corona mono i_estrella i_corazon i_tuerca i_mate i_trebol pila pila_luz modulo mochila abierta'.split()
if __name__ == '__main__':
    import os, time; t = time.time(); out = {}
    for k in SOLO:
        m = M(); globals()[k](m); P, N, C, K, U, I = m.junta(); C = C * np.where(np.isin(K, (12,)), 1., sombra(P, N, I, False, .7))[:, None]; out['robot.' + k] = [P, N, C, K, U, I]
    kb = guarda(os.path.dirname(os.path.abspath(__file__)) + '/../datos/robots.dat', out) // 1024; print({k[6:]: len(v[5]) for k, v in out.items()}, kb, 'KB', round(time.time() - t), 's')
