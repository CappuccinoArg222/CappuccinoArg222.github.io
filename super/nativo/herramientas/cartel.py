"""Pone el nombre del juego en el cartel de la fachada (cartel_l2 de texturas.dat)."""
import io, json, os, struct, zstandard
from PIL import Image, ImageDraw, ImageFont
D = os.path.dirname(os.path.abspath(__file__)) + '/../datos/'; b = open(D + 'texturas.dat', 'rb').read(); r = zstandard.ZstdDecompressor().decompress(b[4:], max_output_size=struct.unpack('<I', b[:4])[0]); n = struct.unpack('<I', r[:4])[0]; h = json.loads(r[4:4 + n]); d = r[4 + n:]
im = Image.new('RGBA', (1260, 216), (255, 138, 60, 0)); g = ImageDraw.Draw(im); T = 'SÚPER APOCALIPSIS'; t = 190; f = lambda s: ImageFont.truetype(io.BytesIO(open(D + 'staatliches-latin-400-normal.dat', 'rb').read()), s)
while g.textlength(T, f(t)) > 1220: t -= 2
g.text((637, 196), T, '#5a1f0c', f(t), anchor='ms'); g.text((630, 190), T, '#ff8a3c', f(t), anchor='ms'); o = io.BytesIO(); im.save(o, 'PNG'); cab, dat, p = {}, [], 0
for k, (a, l) in h.items(): x = o.getvalue() if k == 'cartel_l2' else d[a:a + l]; cab[k] = [p, len(x)]; dat.append(x); p += len(x)
j = json.dumps(cab).encode(); raw = struct.pack('<I', len(j)) + j + b''.join(dat); open(D + 'texturas.dat', 'wb').write(struct.pack('<I', len(raw)) + zstandard.ZstdCompressor(level=19).compress(raw)); print(t, len(raw) // 1024, 'KB')
