#!/usr/bin/env python3
"""Sonidos grabados de Freedoom y LibreQuake (licencia BSD de tres cláusulas, ver datos/LICENCIAS.txt), mezclados y retocados, más pasos y golpes sintetizados.
Uso: python3 reales.py CARPETA  (con los .wav como fd_*.wav y lq_*.wav)  ->  datos/reales.dat"""
import json, os, struct, subprocess, sys, tempfile
import numpy as np, zstandard
from scipy import signal
D = sys.argv[1]; SAL = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../datos'); R = 24000; g = np.random.default_rng(4); O = {}
def lee(n, tono=1., a=0, z=None): # tono > 1 más agudo
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/{n}.wav', '-ac', '1', '-ar', str(int(R / tono)), '-f', 'f32le', '-'], capture_output=True).stdout; x = np.frombuffer(b, np.float32).astype(float); x = x[int(a * R):int(z * R) if z else None]; return x / (abs(x).max() + 1e-6)
def fil(x, f, t='low', o=2): return signal.sosfilt(signal.butter(o, f, t, fs=R, output='sos'), x)
def suma(*l): n = max(len(x) for x, _ in l); y = np.zeros(n); [y.__setitem__(slice(0, len(x)), y[:len(x)] + x * v) for x, v in l]; return y
def eco(x, s=.7, v=.25, br=2600): # sala: ruido que se apaga
    n = int(s * R); h = g.standard_normal(n) * np.exp(-np.arange(n) / R * 6.9 / s); h = fil(h, br); h /= np.sqrt((h * h).sum()); return suma((x, 1), (np.convolve(x, h), v))
def env(n, a, d): t = np.arange(int(n * R)) / R; return np.minimum(1, t / a) * np.exp(-t / d)
def ruido(n, a, d, lo, hi): return fil(g.standard_normal(int(n * R)) * env(n, a, d), [lo, hi], 'band')
def seno(n, f0, f1, d): t = np.arange(int(n * R)) / R; return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 28)) / R) * np.exp(-t / d)
def pon(k, x, v=.9): n = min(len(x), int(.012 * R)); x = np.array(x); x[-n:] *= np.linspace(1, 0, n); x = np.tanh(x / abs(x).max() * 1.25); O[k] = (x / abs(x).max() * v * 32767).astype(np.int16).tobytes()
# tiros: la grabación, un golpe grave que se siente en el pecho, el chasquido y la cola
def tiro(n, tono, gr, cola): return eco(suma((lee(n, tono), 1), (seno(.22, 190, gr, .05), 1.1), (ruido(.03, .0004, .006, 1800, 9000), .8)), cola, .5, 1900)
for i in range(3): pon(f'pistola{i + 1}', tiro('fd_dspistol', 1.05 + i * .05, 62, .9)); pon(f'fusil{i + 1}', tiro('fd_dspistol', 1.28 + i * .06, 74, .6), .8)
for i in range(2): pon(f'escopeta{i + 1}', tiro(['lq_weapons_shotgn2', 'fd_dsshotgn'][i], .92, 44, 1.3))
pon('vacia', lee('lq_weapons_tink1', .8), .5); pon('cargador', lee('lq_weapons_lock4', 1.1), .6); pon('carga', suma((lee('fd_dsdbcls', 1.1), 1), (lee('lq_weapons_lock4', .9), .5)), .7); pon('cerrojo', lee('fd_dssgcock', 1.15), .7); pon('quiebra', lee('fd_dsdbopn'), .7); pon('desenfunda', suma((ruido(.16, .02, .05, 700, 5000), .6), (lee('fd_dsdbload', 1.2), .5)), .5); pon('enfunda', suma((ruido(.2, .05, .05, 400, 3000), .8), (lee('fd_dsdbload', .8), .4)), .5)
for i in range(3): pon(f'rebote{i + 1}', lee(f'lq_weapons_ric{i + 1}'), .55)
# enemigos
for i, (n, t) in enumerate([('lq_zombie_z_idle1', .86), ('lq_zombie_idle_w2', .8), ('lq_zombie_z_idle', .78), ('lq_zombie_z_pain1', .7), ('fd_dsdmact', .8)]): pon(f'gemido{i + 1}', eco(fil(lee(n, t), 3800), .9, .35), .75)
for i, (n, t) in enumerate([('lq_zombie_z_pain1', 1.05), ('lq_wizard_wsight', .8), ('fd_dsskesit', .8)]): pon(f'grito{i + 1}', eco(suma((lee(n, t), 1), (lee(n, t * .5), .5)), 1.2, .4))
for i, (n, t) in enumerate([('lq_demon_idle1', 1.3), ('lq_demon_sight2', 1.25), ('lq_shalrath_idle', 1.4), ('fd_dsspisit', 1.1)]): pon(f'chillido{i + 1}', eco(lee(n, t), .8, .3), .8)
for i, (n, t) in enumerate([('fd_dsbspwlk', 1.6), ('lq_blob_land1', 1.7), ('fd_dsbspact', 1.8)]): pon(f'bicho{i + 1}', lee(n, t), .45)
pon('tos1', eco(lee('fd_dsposact', .95), .6, .3), .5); pon('tos2', eco(lee('fd_dsoof', .8), .6, .3), .4); pon('alerta1', eco(lee('fd_dsposact', 1.25), .7, .4), .8)
pon('golpe', suma((lee('lq_zombie_z_hit', .9), 1), (seno(.15, 130, 60, .04), .8))); pon('carne', suma((lee('lq_player_axhit1'), 1), (lee('fd_dsslop', 1.1, 0, .5), .4)), .8); pon('hurt', suma((lee('lq_player_axhit2', .9), .8), (seno(.2, 120, 50, .06), 1)), .8)
# cosas
pon('cajon', lee('lq_doors_latch2', 1.15), .6); pon('armario', lee('lq_doors_basesec1', .95), .6); pon('piedra', eco(lee('lq_doors_stndr2', .8, 0, .9), .8, .3), .7); pon('metal1', eco(lee('lq_weapons_bounce', .55), 1.8, .8), .4); pon('metal2', eco(lee('lq_doors_ddoor2', .6), 2, .9), .4); x = lee('lq_ambience_drip1')
for i in range(3): k = int(np.argmax(abs(x[i * 4 * R:(i + 1) * 4 * R]))) + i * 4 * R; pon(f'goteo{i + 1}', eco(x[max(0, k - 600):k + 6000], 1.6, .9), .4)
for i, t in enumerate((.5, .62)): pon(f'cruje{i + 1}', eco(fil(lee('lq_doors_drclos4', t, .2, 1.6), 2400), 1.2, .5), .4); pon(f'lejano{i + 1}', fil(eco(lee(['lq_wizard_widle1', 'lq_zombie_z_pain1'][i], t), 2.6, 1.6), 900), .5)
def susurro(): n = int(1.6 * R); t = np.arange(n) / R; m = np.clip(np.sin(t * 23) * np.sin(t * 7.3 + g.random() * 6) + .2, 0, 1); return eco(fil(g.standard_normal(n), [1800, 5200], 'band') * m * np.sin(np.pi * t / 1.6), 1.5, .5)
for i in range(3): pon(f'susurro{i + 1}', susurro(), .22)
pon('aullido1', eco(lee('lq_ambience_windfly', .7), 1.5, .5), .5); pon('aullido2', eco(fil(lee('fd_dsdmact', .45), 1200), 2.5, 1.2), .4); pon('gas', ruido(.32, .03, .5, 900, 8000), .5); pon('cierre', np.concatenate([ruido(.012, .001, .004, 1500, 8000) for _ in range(22)]), .4)
for i in range(4): # pasos: nieve que cruje, piso duro y tablas
    c = suma(*[(np.concatenate([np.zeros(int(q * R)), ruido(.05, .002, .012, 500, 3600)]), .4 + g.random()) for q in np.sort(g.random(11)) * .17]); pon(f'p_nieve{i + 1}', suma((c, 1), (ruido(.24, .03, .07, 90, 900), .9)), .6)
    pon(f'p_piso{i + 1}', eco(suma((ruido(.09, .001, .012, 300, 4200), .8), (seno(.09, 160 + i * 9, 80, .02), 1)), .5, .35), .5); pon(f'p_madera_p{i + 1}', eco(suma((seno(.14, 210 + i * 14, 120, .03), 1), (ruido(.1, .002, .02, 200, 2200), .6)), .3, .25), .5)
# fondos que se repiten, en ogg
def lazo(k, x, v): # une el final con el principio
    n = int(1.5 * R); y = x[:-n].copy(); w = np.linspace(0, 1, n); y[:n] = y[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); y = y / abs(y).max() * v
    with tempfile.NamedTemporaryFile(suffix='.ogg') as f: subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '2', f.name], input=y.astype(np.float32).tobytes(), check=True); O[k] = open(f.name, 'rb').read()
lazo('viento', lee('lq_ambience_wind2'), .8); n = 26 * R; t = np.arange(n) / R; h = np.resize(lee('lq_ambience_hum1', .6), n); s = np.resize(lee('lq_ambience_swamp2', .5), n)
lazo('caverna', fil(h, 240) * 1.2 + fil(s, 600) * .35 + np.sin(2 * np.pi * 41 * t) * .25 * (1 + .5 * np.sin(t * .5)) + fil(g.standard_normal(n), 300) * .12, .8)
b = np.zeros(n) # persecución: latido, bordona y chirridos
for k in np.arange(0, 25.4, .62): i = int(k * R); q = seno(.3, 95, 42, .09); b[i:i + len(q)] += q; j = i + int(.17 * R); b[j:j + len(q)] += q * .6
c = sum(np.sin(2 * np.pi * f * t * (1 + .002 * np.sin(t * (.7 + f * .001)))) for f in (55, 58.3, 82.4, 116.5)) * .10; w = fil(g.standard_normal(n), [2300, 2700], 'band') * np.clip(np.sin(t * .81) * np.sin(t * 1.37), 0, 1) * .5; lazo('tension', b * .9 + c * (1 + .4 * np.sin(t * 5.06)) + w * .4, .85)
cab, dat, off = {}, [], 0
for k, b in O.items(): cab[k] = [off, len(b)]; dat.append(b); off += len(b)
h = json.dumps(cab).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(dat); z = zstandard.ZstdCompressor(level=19).compress(raw); open(SAL + '/reales.dat', 'wb').write(struct.pack('<I', len(raw)) + z); print(len(O), 'sonidos', len(z) // 1024, 'KB')
