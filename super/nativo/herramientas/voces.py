"""Graba las voces con Supertonic 3 (sherpa-onnx, sin conexión) y arma datos/voces.dat. Uso: python voces.py textos.json carpeta_del_modelo
El modelo tiene licencia OpenRAIL-M; no se distribuye con el juego, solo las grabaciones."""
import sys, json, os, subprocess, struct, hashlib, numpy as np, zstandard, sherpa_onnx as sh
V = sys.argv[2].rstrip('/') + '/'; AQUI = os.path.dirname(os.path.abspath(__file__)); TMP = '/tmp/voces/'; os.makedirs(TMP, exist_ok=True)
# voz del modelo, tono en semitonos, velocidad, filtro de ffmpeg
RADIO = 'highpass=f=380,lowpass=f=3100,acompressor=threshold=.06:ratio=6:makeup=2.4,aecho=.9:.25:18:.18'
Q = {'nene': (1, -1.5, .95, ''), 'radio': (1, -1.5, .93, RADIO), 'tuerca': (4, 1, 1.12, ''), 'vidal': (5, -1, .95, ''), 'mora': (3, .5, 1.12, ''), 'fierro': (6, -1.5, .95, ''), 'quiroga': (2, -2.5, 1.05, ''), 'locutor': (9, 0, .95, 'aecho=.9:.3:60:.15'),
     'regateo': (0, 1.5, 1.02, ''), 'inspectora': (4, -1, .98, ''), 'raro': (7, 3, 1.08, ''), 'mutante': (9, -4.5, .88, 'aecho=.9:.5:14:.25'), 'preso': (8, 1.5, 1.12, ''), 'liberado': (8, 0, 1.0, ''),
     'nena': (3, 4.5, .98, RADIO), 'papel': (5, -2, .92, 'highpass=f=160,lowpass=f=5200'), 'sueno': (0, -3, .85, 'aecho=.8:.75:130|260:.4|.25,lowpass=f=4200'), 'patrona': (2, -3.5, .92, 'aecho=.9:.4:35:.2'),
     'cliente': (8, 0, 1.08, ''), 'clienta': (0, 0, 1.08, ''), 'empleado': (7, 0, 1.1, ''), 'empleada': (3, -1, 1.1, ''), 'raider': (6, -2.5, 1.12, 'acrusher=bits=9:mix=.18,lowpass=f=4600'), 'trueque': (7, -1.5, 1.05, ''), 'bando': (8, -2, 1.05, ''), 'buho': (6, 1, .95, 'highpass=f=300,lowpass=f=5000'), 'feria': (7, 1.5, 1.12, 'highpass=f=500,lowpass=f=3400,volume=1.4')}
t = sh.OfflineTts(sh.OfflineTtsConfig(model=sh.OfflineTtsModelConfig(supertonic=sh.OfflineTtsSupertonicModelConfig(*[V + n for n in ('duration_predictor.onnx', 'text_encoder.onnx', 'vector_estimator.onnx', 'vocoder.onnx', 'tts.json', 'unicode_indexer.bin', 'voice.bin')]), num_threads=2)))
cab, dat, off, seg = {}, [], 0, 0
for quien, texto in json.load(open(sys.argv[1])):
    sid, st, vel, fil = Q[quien]; k = quien + '|' + texto
    if k in cab: continue
    f = TMP + hashlib.md5(repr((k, Q[quien])).encode()).hexdigest() + '.ogg'
    if not os.path.exists(f):
        g = sh.GenerationConfig(); g.sid = sid; g.speed = vel; g.num_steps = 12; g.extra = {'lang': 'es'}; a = np.array(t.generate(texto.replace('—', ', '), g).samples, np.float32)
        m = np.nonzero(abs(a) > .012)[0]; a = a[max(0, m[0] - 900):m[-1] + 3500]; r = 2 ** (st / 12); fil_ = ','.join(x for x in (f'asetrate={44100 * r:.0f},aresample=44100,atempo={1 / r:.4f}' if st else '', fil, 'loudnorm=I=-17:TP=-1.5,aresample=24000') if x)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '44100', '-ac', '1', '-i', '-', '-af', fil_, '-ac', '1', '-c:a', 'libvorbis', '-q:a', '1.5', f], input=a.tobytes(), check=True)
        seg += len(a) / 44100
    b = open(f, 'rb').read(); cab[k] = [off, len(b)]; dat.append(b); off += len(b)
h = json.dumps(cab, ensure_ascii=False).encode(); raw = struct.pack('<I', len(h)) + h + b''.join(dat); z = zstandard.ZstdCompressor(level=3).compress(raw); open(AQUI + '/../datos/voces.dat', 'wb').write(struct.pack('<I', len(raw)) + z); print(len(cab), 'frases,', round(seg / 60, 1), 'min nuevos,', len(z) // 1024, 'KB')
