import * as THREE from 'three';
import { OrbitControls } from './vendor/OrbitControls.js';
import * as S from './sim.js';
const { W, H, D, Sim } = S, SAVE = 'mano-de-dios-v1';
const $ = q => document.querySelector(q);

// ---------- partida ----------
let sim;
try { sim = new Sim(localStorage.getItem(SAVE)); } catch { sim = new Sim(); }
const save = () => { try { localStorage.setItem(SAVE, sim.save()); } catch { /* sin espacio o modo privado: se sigue jugando */ } };
setInterval(save, 15000); addEventListener('pagehide', save); document.addEventListener('visibilitychange', () => document.hidden && save());

// ---------- escena ----------
const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.xr.enabled = true; renderer.xr.setReferenceSpaceType('local-floor'); renderer.xr.setFoveation(1);
document.body.append(renderer.domElement);
const scene = new THREE.Scene(); scene.background = new THREE.Color();
const camera = new THREE.PerspectiveCamera(50, 1, .02, 60); camera.position.set(0, 2.05, 1.1);
const orbit = new OrbitControls(camera, renderer.domElement);
orbit.mouseButtons = { LEFT: null, MIDDLE: THREE.MOUSE.PAN, RIGHT: THREE.MOUSE.ROTATE }; orbit.touches = { ONE: null, TWO: THREE.TOUCH.DOLLY_ROTATE };
orbit.target.set(0, .95, -.35); orbit.maxPolarAngle = 1.5; orbit.minDistance = .3; orbit.maxDistance = 4;
const stage = new THREE.Group(), world = new THREE.Group(); scene.add(stage); stage.add(world); // world: 1 unidad = 1 bloque
const stars = new THREE.Points(new THREE.BufferGeometry(), new THREE.PointsMaterial({ color: 0xffffff, size: 1.6, sizeAttenuation: false, transparent: true, depthWrite: false }));
stars.geometry.setAttribute('position', new THREE.Float32BufferAttribute(Array.from({ length: 700 }, () => new THREE.Vector3().randomDirection().multiplyScalar(40).toArray()).flat(), 3)); scene.add(stars);

const defaultScale = .031;
function placeWorld() { world.scale.setScalar(defaultScale); world.rotation.set(0, 0, 0); world.position.set(-W / 2 * defaultScale, .68, -.35 - D / 2 * defaultScale); }
placeWorld();

// ---------- bloques ----------
const day = { value: new THREE.Color(1, 1, 1) };
const vs = `attribute vec3 tint; attribute float glow; varying vec3 vT; varying float vG; varying vec3 vP; varying vec3 vN;
void main(){ vT=tint; vG=glow; vP=position; vN=normal; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`;
const fs = `precision highp float; uniform vec3 day; uniform float alpha; varying vec3 vT; varying float vG; varying vec3 vP; varying vec3 vN;
float h(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
void main(){ float n=h(floor((vP-vN*.01)*6.)); vec3 l=day+vG*vec3(1.1,.72,.36); gl_FragColor=vec4(vT*(.9+.2*n)*min(l,vec3(1.25)),alpha);
#include <colorspace_fragment>
}`;
const mat = (alpha) => new THREE.ShaderMaterial({ vertexShader: vs, fragmentShader: fs, uniforms: { day, alpha: { value: alpha } }, transparent: alpha < 1, depthWrite: alpha === 1 });
const solidMat = mat(1), clearMat = mat(.62);
const lin = h => new THREE.Color(h).toArray(); // [r,g,b] lineal
const TOP = { [S.GRASS]: 0x79bd4a, [S.DIRT]: 0x8d6240, [S.STONE]: 0x8f949c, [S.SAND]: 0xe6d49a, [S.WATER]: 0x3f8fe0, [S.LOG]: 0x7a5533, [S.LEAF]: 0x3f8f3c, [S.PLANK]: 0xc99a5b, [S.BRICK]: 0xb9bec7, [S.GLASS]: 0xbfeaf5, [S.ROOF]: 0xb5493a };
const topC = [], sideC = [];
for (const k in TOP) { topC[k] = lin(TOP[k]); sideC[k] = lin(+k === S.GRASS ? 0x8a7044 : TOP[k]); }
const stem = lin(0x59a83a), wood = lin(0x8a5a30);
const boxes = { // modelos chicos: [x0,y0,z0,x1,y1,z1,color,brillo]
  [S.TORCH]: () => [[.42, 0, .42, .58, .6, .58, wood, 0], [.38, .6, .38, .62, .85, .62, lin(0xffc04a), 1.5]],
  [S.FIRE]: () => [[.1, 0, .35, .9, .2, .65, wood, .6], [.35, 0, .1, .65, .2, .9, wood, .6], [.25, .2, .25, .75, .6, .75, lin(0xff7a2a), 1.5], [.38, .6, .38, .62, 1, .62, lin(0xffd25a), 1.5]],
  [S.BED]: () => [[.08, 0, .02, .92, .3, .98, wood, 0], [.08, .3, .3, .92, .42, .98, lin(0xc33d4b), 0], [.14, .3, .04, .86, .46, .3, lin(0xf2f2f2), 0]],
  [S.DOOR]: () => [[.0, 0, .38, 1, 1, .62, lin(0x6b4122), 0], [.76, .42, .3, .88, .56, .7, lin(0xf0c94a), 0]],
  [S.BUSH]: () => [[.12, 0, .12, .88, .6, .88, topC[S.LEAF], 0], [.05, .3, .3, .25, .45, .5, lin(0xd8324a), 0], [.6, .5, .55, .8, .7, .75, lin(0xd8324a), 0], [.3, .2, .8, .5, .4, .95, lin(0xd8324a), 0]],
  [S.CROP]: m => { const h = [.15, .35, .6, .8][m]; return [[0, 0, 0, 1, .05, 1, lin(0x5d3d24), 0], ...[[.2, .2], [.65, .2], [.2, .65], [.65, .65]].map(([x, z]) => [x, .05, z, x + .16, h, z + .16, m > 2 ? lin(0xf0c33c) : stem, 0])]; },
};
const FACES = [ // normal, ejes u y v, sombreado fijo
  [[1, 0, 0], [0, 1, 0], [0, 0, 1], .8], [[-1, 0, 0], [0, 0, 1], [0, 1, 0], .72], [[0, 1, 0], [0, 0, 1], [1, 0, 0], 1],
  [[0, -1, 0], [1, 0, 0], [0, 0, 1], .5], [[0, 0, 1], [1, 0, 0], [0, 1, 0], .88], [[0, 0, -1], [0, 1, 0], [1, 0, 0], .65]];
let showRoof = true, lights = [];
class Buf { constructor() { this.p = []; this.n = []; this.t = []; this.g = []; this.i = []; }
  quad(pts, n, c, sh, gl) { const b = this.p.length / 3; for (let k = 0; k < 4; k++) { this.p.push(...pts[k]); this.n.push(...n); this.t.push(c[0] * sh[k], c[1] * sh[k], c[2] * sh[k]); this.g.push(gl[k]); }
    sh[0] + sh[2] > sh[1] + sh[3] ? this.i.push(b, b + 1, b + 2, b, b + 2, b + 3) : this.i.push(b + 1, b + 2, b + 3, b + 1, b + 3, b); }
  geo() { const g = new THREE.BufferGeometry(); for (const [k, a, s] of [['position', this.p, 3], ['normal', this.n, 3], ['tint', this.t, 3], ['glow', this.g, 1]]) g.setAttribute(k, new THREE.Float32BufferAttribute(a, s)); g.setIndex(this.i); return g; } }
const corner = [[0, 0], [1, 0], [1, 1], [0, 1]];
function meshChunk(c) {
  const X = (c % 3) * 16, Z = ((c / 3) | 0) * 16, solid = new Buf(), clear = new Buf();
  const near = lights.filter(l => l[0] > X - 7 && l[0] < X + 23 && l[2] > Z - 7 && l[2] < Z + 23);
  const glow = (x, y, z) => { let g = 0; for (const l of near) g = Math.max(g, 1 - Math.hypot(l[0] + .5 - x, l[1] + .5 - y, l[2] + .5 - z) / 7); return g; };
  const vis = (x, y, z) => { const t = sim.get(x, y, z); return t === S.ROOF && !showRoof ? 0 : t; };
  for (let y = 0; y < H; y++) for (let z = Z; z < Z + 16; z++) for (let x = X; x < X + 16; x++) {
    const t = vis(x, y, z); if (!t) continue;
    if (boxes[t]) {
      for (const [x0, y0, z0, x1, y1, z1, col, e] of boxes[t](sim.meta[S.idx(x, y, z)])) for (const [n, u, v, sh] of FACES) {
        const lo = [x0, y0, z0], hi = [x1, y1, z1], g = e || glow(x + .5, y + .5, z + .5);
        solid.quad(corner.map(([a, b]) => [0, 1, 2].map(k => [x, y, z][k] + (n[k] > 0 ? hi[k] : n[k] < 0 ? lo[k] : (u[k] ? a : b) ? hi[k] : lo[k]))), n, col, [sh, sh, sh, sh], [g, g, g, g]);
      }
      continue;
    }
    const see = t === S.WATER || t === S.GLASS, buf = see ? clear : solid;
    for (const [n, u, v, sh] of FACES) {
      const q = vis(x + n[0], y + n[1], z + n[2]);
      if (S.OPAQUE[q] || (see && q === t) || (y === 0 && n[1] < 0)) continue;
      const col = n[1] ? topC[t] : sideC[t], pts = [], shs = [], gls = [];
      for (const [a, b] of corner) {
        const p = [0, 1, 2].map(k => [x, y, z][k] + (n[k] > 0 ? 1 : 0) + u[k] * a + v[k] * b), s = a * 2 - 1, r = b * 2 - 1;
        if (t === S.WATER && p[1] === y + 1 && q !== S.WATER) p[1] -= .15;
        const o = (i, j) => S.OPAQUE[vis(x + n[0] + u[0] * i + v[0] * j, y + n[1] + u[1] * i + v[1] * j, z + n[2] + u[2] * i + v[2] * j)];
        const e = o(s, 0), f = o(0, r), ao = e && f ? 3 : e + f + o(s, r);
        pts.push(p); shs.push(sh * (1 - ao * .16)); gls.push(glow(...p));
      }
      buf.quad(pts, n, col, shs, gls);
    }
  }
  return [solid.geo(), clear.geo()];
}
const chunks = Array.from({ length: 9 }, () => [solidMat, clearMat].map(m => { const o = new THREE.Mesh(new THREE.BufferGeometry(), m); world.add(o); return o; }));
function remesh(max) {
  if (!sim.dirty.size) return;
  lights = []; for (let i = 0; i < S.N; i++) if (S.LIGHT[sim.b[i]]) lights.push(S.xyz(i));
  for (const c of [...sim.dirty].slice(0, max)) { sim.dirty.delete(c); meshChunk(c).forEach((g, k) => { chunks[c][k].geometry.dispose(); chunks[c][k].geometry = g; }); }
}

// ---------- habitantes y marcadores (cajas instanciadas) ----------
const cube = new THREE.BoxGeometry(1, 1, 1);
const people = new THREE.InstancedMesh(cube, new THREE.MeshLambertMaterial(), 320); people.frustumCulled = false; world.add(people);
const marks = new THREE.InstancedMesh(cube, new THREE.MeshBasicMaterial({ transparent: true, opacity: .42, depthWrite: false }), 2000); marks.frustumCulled = false; marks.renderOrder = 2; world.add(marks);
const hemi = new THREE.HemisphereLight(0xffffff, 0x8899bb, 2.2), sun = new THREE.DirectionalLight(0xfff2dd, 1.4); sun.position.set(2, 5, 3); scene.add(hemi, sun);
const bolt = new THREE.Mesh(new THREE.BoxGeometry(.35, 30, .35).translate(0, 15, 0), new THREE.MeshBasicMaterial({ color: 0xe8f4ff })); bolt.visible = false; world.add(bolt);
const M = new THREE.Matrix4(), P = new THREE.Matrix4(), Q = new THREE.Quaternion(), V = new THREE.Vector3(), V2 = new THREE.Vector3(), E = new THREE.Euler(), C = new THREE.Color();
let pn = 0;
const part = (px, py, pz, sx, sy, sz, col, rx = 0, piv = 0) => { // piv: altura del hombro o cadera desde donde gira
  if (pn >= 320) return;
  M.makeRotationX(rx).setPosition(px, py + piv, pz).multiply(new THREE.Matrix4().makeScale(sx, sy, sz).setPosition(0, -piv, 0));
  people.setMatrixAt(pn, M.premultiply(P)); people.setColorAt(pn++, C.set(col));
};
const HAIR = ['#3a2416', '#c98a34', '#1d1a1f', '#9c3b1f', '#e2c069'], SKIN = ['#f0c39c', '#c98f63', '#8a5a3a', '#e5b088'];
function drawPeople(now) {
  pn = 0;
  for (const u of [...sim.colonists, ...sim.enemies]) {
    const sleep = u.act === 'sleep' && !u.path.length, a = u.moving ? Math.sin(now * 9 + u.id) * .7 : 0;
    E.set(sleep ? -Math.PI / 2 : 0, sleep ? 0 : u.dir, 0, 'YXZ');
    V.set(u.x, u.y + (sleep ? (u.bed ? .55 : .2) : Math.abs(a) * .06), u.z + (sleep ? .75 : 0)); if (sleep) V.z = Math.floor(u.z) + .95;
    P.compose(V, Q.setFromEuler(E), V2.setScalar(u.enemy ? 1 : sleep ? .62 : .95));
    const shirt = u.enemy ? '#3f6f6a' : `hsl(${Math.round(u.hue * 360)} 75% 52%)`, skin = u.enemy ? '#6fae4e' : SKIN[u.id % 4], pant = u.enemy ? '#3b3566' : '#34507e';
    const swing = u.act === 'job' && !u.moving ? -1.2 + Math.sin(now * 12) * .8 : u.act === 'fight' && !u.moving ? -1.4 + Math.sin(now * 14) * .6 : 0;
    part(-.13, .3, 0, .22, .6, .24, pant, a, .3); part(.13, .3, 0, .22, .6, .24, pant, -a, .3);
    part(0, .88, 0, .5, .58, .28, shirt);
    part(-.35, .9, 0, .17, .56, .2, skin, u.enemy ? -1.5 : -a, .24); part(.35, .9, 0, .17, .56, .2, skin, u.enemy ? -1.4 : swing || a, .24);
    part(0, 1.4, 0, .44, .44, .44, skin);
    if (!u.enemy) part(0, 1.6, -.04, .48, .16, .46, HAIR[u.id % 5]);
    part(0, 1.42, .225, .3, .07, .02, u.enemy ? '#c02020' : '#20242c');
  }
  people.count = pn; people.instanceMatrix.needsUpdate = true; if (people.instanceColor) people.instanceColor.needsUpdate = true;
}
let preview = [];
function drawMarks(now) {
  let n = 0; const k = 1.04 + Math.sin(now * 4) * .02;
  const put = (i, t, col, s) => { if (n >= 2000) return; const [x, y, z] = S.xyz(i); M.makeScale(s, s, s).setPosition(x + .5, y + .5, z + .5); marks.setMatrixAt(n, M); marks.setColorAt(n++, C.set(col)); };
  for (const [i, t] of preview) put(i, t, tool === 'cancel' ? '#ffffff' : t ? '#7dff9a' : '#ffb347', k + .03);
  for (const j of sim.jobs.values()) if (!j.auto) put(j.i, j.t, j.t ? '#4aa8ff' : '#ff6a3d', j.t ? .8 : k);
  marks.count = n; marks.instanceMatrix.needsUpdate = true; if (marks.instanceColor) marks.instanceColor.needsUpdate = true;
}

// ---------- menú (el mismo lienzo se usa en VR y en pantalla) ----------
const PW = 1024, PH = 760, cv = document.createElement('canvas'); cv.width = PW; cv.height = PH; const g = cv.getContext('2d');
const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 4;
const panel = new THREE.Mesh(new THREE.PlaneGeometry(.62, .62 * PH / PW), new THREE.MeshBasicMaterial({ map: tex })); stage.add(panel);
let tool = S.HARVEST, wall = false, speed = 1, picked = null, arm = 0, hot = -1, uiDirty = true;
const isBlock = () => [S.PLANK, S.BRICK, S.GLASS, S.DIRT].includes(tool);
const T = (icon, label, t, cost = '') => ({ icon, label, cost, on: () => tool === t, go: () => { tool = t; picked = null; } });
const btns = [
  T('⛏️', 'Recolectar', S.HARVEST), T('🌾', 'Cultivo', S.CROP), T('🏠', 'Cabaña', S.CABIN), T('🛏️', 'Cama', S.BED, '4🪵'), T('🚪', 'Puerta', S.DOOR, '2🪵'), T('🔥', 'Antorcha', S.TORCH, '1🪵'),
  T('🟫', 'Madera', S.PLANK, '1🪵'), T('⬜', 'Piedra', S.BRICK, '1🪨'), T('🧊', 'Vidrio', S.GLASS, '1🪨'), T('🟤', 'Tierra', S.DIRT), T('🌊', 'Agua', S.WATER), T('🌳', 'Árbol', S.TREE),
  T('⚡', 'Rayo', 'bolt'), T('❌', 'Cancelar', 'cancel'), T('👆', 'Mirar', 'look'),
  { icon: () => wall ? '🧱' : '🟩', label: () => wall ? 'Forma: muro' : 'Forma: piso', on: () => wall, go: () => { wall = !wall; if (!isBlock()) tool = S.PLANK; } },
  { icon: '✨', label: () => sim.god ? 'Dios: sí' : 'Dios: no', on: () => sim.god, go: () => { sim.god = !sim.god; sim.say(sim.god ? 'Modo dios: construís al instante y gratis.' : 'Ahora construyen tus colonos.'); } },
  { icon: '🏚️', label: () => showRoof ? 'Techos: sí' : 'Techos: no', on: () => !showRoof, go: () => { showRoof = !showRoof; sim.markAll(); } },
  { icon: () => ['⏸️', '▶️', '', '⏩'][speed], label: () => speed ? `Tiempo x${speed}` : 'Pausa', on: () => speed !== 1, go: () => { speed = speed === 1 ? 3 : speed ? 0 : 1; } },
  { icon: '🎯', label: 'Centrar', on: () => false, go: () => { placeWorld(); } },
  { icon: '🌍', label: () => arm > 0 ? '¿Seguro?' : 'Mundo nuevo', on: () => arm > 0, go: () => { if (arm > 0) { sim = new Sim(); arm = 0; picked = null; save(); } else arm = 4; } },
];
btns.forEach((b, i) => { b.x = 20 + (i % 7) * 141; b.y = 232 + ((i / 7) | 0) * 142; b.w = 133; b.h = 134; });
const val = v => typeof v === 'function' ? v() : v;
const bar = (x, y, w, v, col) => { g.fillStyle = '#0006'; g.fillRect(x, y, w, 14); g.fillStyle = col; g.fillRect(x, y, w * Math.max(0, v) / 100, 14); };
const ACT = { idle: 'paseando', job: 'trabajando', eat: 'comiendo', sleep: 'durmiendo', fight: '¡peleando!' };
function drawPanel() {
  g.fillStyle = '#1b2230'; g.fillRect(0, 0, PW, PH); g.fillStyle = '#26304a'; g.fillRect(0, 0, PW, 84);
  g.textBaseline = 'middle'; g.textAlign = 'left'; g.font = '700 38px system-ui,sans-serif'; g.fillStyle = '#fff';
  const beds = sim.b.reduce((n, t) => n + (t === S.BED), 0);
  [`${sim.night ? '🌙' : '☀️'} Día ${sim.day}`, `🪵 ${sim.res.wood}`, `🪨 ${sim.res.stone}`, `🍞 ${sim.res.food}`, `🧑 ${sim.colonists.length}  🛏️ ${beds}`].forEach((s, i) => g.fillText(s, 24 + [0, 210, 385, 560, 735][i], 44));
  g.font = '500 30px system-ui,sans-serif';
  const u = picked && sim.colonists.find(c => c.id === picked);
  if (u) {
    g.fillStyle = '#ffd97a'; g.fillText(`${u.name}, ${ACT[u.act]}`, 24, 120, 960); g.font = '500 24px system-ui,sans-serif';
    [['Salud', u.hp, '#e5566b'], ['Panza', u.hunger, '#f0b23c'], ['Energía', u.energy, '#5cc0ff']].forEach(([n, v, c], i) => { g.fillStyle = '#c9d3e6'; g.fillText(n, 24 + i * 330, 174); bar(120 + i * 330, 167, 200, v, c); });
  } else sim.msgs.slice(-2).forEach((m, i, a) => { g.fillStyle = i === a.length - 1 ? '#ffd97a' : '#93a0ba'; g.fillText(m, 24, 120 + i * 48, 976); });
  g.textAlign = 'center';
  btns.forEach((b, i) => {
    const on = b.on(); g.fillStyle = on ? '#e8a93a' : i === hot ? '#4a5a80' : '#303c58'; g.beginPath(); g.roundRect(b.x, b.y, b.w, b.h, 18); g.fill();
    g.font = '50px system-ui,sans-serif'; g.fillStyle = '#fff'; g.fillText(val(b.icon), b.x + b.w / 2, b.y + 48);
    g.font = '600 21px system-ui,sans-serif'; g.fillStyle = on ? '#1b2230' : '#e9eef8'; g.fillText(val(b.label), b.x + b.w / 2, b.y + 95, b.w - 8);
    if (b.cost) { g.font = '500 18px system-ui,sans-serif'; g.fillText(b.cost, b.x + b.w / 2, b.y + 118); }
  });
  g.textAlign = 'left'; g.font = '500 23px system-ui,sans-serif'; g.fillStyle = '#93a0ba';
  g.fillText(renderer.xr.isPresenting ? 'Pellizco: elegir o marcar. Las dos manos: mover, girar y agrandar el mundo.' : 'Izquierdo: usar. Derecho: girar. Rueda: zoom. En el celu: un dedo usa, dos giran.', 24, 696, 976);
  g.fillText('Azul: por construir. Naranja: por recolectar.', 24, 730, 976);
  tex.needsUpdate = true;
}
const btnAt = (u, v) => btns.findIndex(b => u * PW >= b.x && u * PW <= b.x + b.w && v * PH >= b.y && v * PH <= b.y + b.h);
const press = i => { if (i >= 0) { btns[i].go(); beep(660, .05); uiDirty = true; } };

// ---------- sonido ----------
let ac; const wake = () => { ac ??= new AudioContext(); if (ac.state === 'suspended') ac.resume(); };
addEventListener('pointerdown', wake);
function beep(f, len, type = 'sine', vol = .08, to = f) { if (!ac || ac.state !== 'running') return; const o = ac.createOscillator(), a = ac.createGain(), t = ac.currentTime; o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(to, t + len); a.gain.setValueAtTime(vol, t); a.gain.exponentialRampToValueAtTime(.0001, t + len); o.connect(a).connect(ac.destination); o.start(); o.stop(t + len); }
const SFX = { dig: () => beep(180, .09, 'square', .03, 90), place: () => beep(330, .08, 'triangle', .07, 440), hit: () => beep(140, .08, 'sawtooth', .04, 70), hurt: () => beep(220, .15, 'sawtooth', .05, 110), death: () => beep(300, .8, 'triangle', .1, 60), alarm: () => beep(520, .7, 'square', .05, 260), bolt: () => beep(900, .5, 'sawtooth', .12, 40) };
let boltT = 0;
function drain() { for (const [k, x, y, z] of sim.events.splice(0)) { SFX[k]?.(); if (k === 'bolt') { bolt.position.set(x, y, z); bolt.visible = true; boltT = .25; } } }

// ---------- apuntar y usar (común a manos, mandos, mouse y dedo) ----------
const inv = new THREE.Matrix4(), ray = new THREE.Raycaster(), lo = new THREE.Vector3(), ld = new THREE.Vector3();
function toLocal(o, d) { inv.copy(world.matrixWorld).invert(); lo.copy(o).applyMatrix4(inv); ld.copy(d).transformDirection(inv); }
function aim(p) { toLocal(p.o, p.d); return sim.raycast(lo.toArray(), ld.toArray(), !showRoof); }
function start(p) {
  const h = aim(p); p.drag = null; if (!h) return false;
  p.drag = { h, d0: p.d.clone(), x: h.x, z: h.z };
  if (S.SOLID[h.type] && tool !== S.HARVEST && tool !== 'cancel') { p.drag.x += h.n[0]; p.drag.z += h.n[2]; }
  p.drag.sx = p.drag.x; p.drag.sz = p.drag.z; return true;
}
function drag(p) { // sigue el plano horizontal del punto inicial, con zona muerta contra el temblor de la mano
  const q = p.drag; toLocal(p.o, p.d); q.x = q.sx; q.z = q.sz;
  if (!q.moved && p.d.angleTo(q.d0) < .022) return; q.moved = true;
  const y = tool === S.HARVEST || !q.h.n[1] ? q.h.y + .5 : q.h.y + 1; if (Math.abs(ld.y) < 1e-3) return;
  const k = (y - lo.y) / ld.y; if (k < 0) return;
  const lim = (v, s, m) => Math.min(m - 1, Math.max(0, Math.min(s + 15, Math.max(s - 15, Math.floor(v))))); // hasta 16x16 por orden
  q.x = lim(lo.x + ld.x * k, q.sx, W); q.z = lim(lo.z + ld.z * k, q.sz, D);
}
function plan(q) {
  if (tool === 'bolt' || tool === 'look') return [[S.idx(q.h.x, Math.min(H - 1, q.h.y + 1), q.h.z), 1]];
  if (tool === 'cancel') { const r = []; for (let x = Math.min(q.sx, q.x); x <= Math.max(q.sx, q.x); x++) for (let z = Math.min(q.sz, q.z); z <= Math.max(q.sz, q.z); z++) r.push([S.idx(x, Math.min(H - 1, sim.surface(x, z)), z), 0]); return r; }
  return sim.plan(tool, q.h, q.x, q.z, wall && isBlock());
}
function commit(q) {
  if (tool === 'bolt') { if (!sim.strike(q.h.x + .5, q.h.y + 1, q.h.z + .5)) beep(120, .1, 'square', .03); return; }
  if (tool === 'look') { let b = 3; picked = null; for (const u of sim.colonists) { const d = Math.hypot(u.x - q.h.x - .5, u.y - q.h.y - 1, u.z - q.h.z - .5); if (d < b) { b = d; picked = u.id; } } uiDirty = true; return; }
  if (tool === 'cancel') { sim.cancel({ x: q.sx, z: q.sz }, q.x, q.z); beep(240, .08); return; }
  const c = plan(q); sim.order(c); c.length ? SFX.place() : beep(120, .1, 'square', .03);
}

// ---------- manos ----------
const JOINTS = 25, handMesh = new THREE.InstancedMesh(new THREE.SphereGeometry(1, 8, 6), new THREE.MeshLambertMaterial({ color: 0xffdcb8 }), JOINTS * 2); handMesh.frustumCulled = false; handMesh.count = 0; scene.add(handMesh);
const pts = [0, 1].map(i => {
  const c = renderer.xr.getController(i), hand = renderer.xr.getHand(i); scene.add(c, hand);
  const line = new THREE.Mesh(new THREE.CylinderGeometry(.0012, .0025, 1, 6).rotateX(-Math.PI / 2).translate(0, 0, -.5), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .55 })); line.visible = false; scene.add(line);
  const p = { c, hand, line, o: new THREE.Vector3(), d: new THREE.Vector3(0, 0, -1), down: false, on: false, tip: new THREE.Vector3(), poke: false, seen: false };
  c.addEventListener('connected', () => { p.on = true; });
  c.addEventListener('disconnected', () => { p.on = p.down = p.seen = false; p.drag = p.grab = null; two = null; });
  c.addEventListener('selectstart', () => { p.down = true; p.grab = null; p.ui = false; wake();
    const other = pts[1 - i];
    if (other.down && !other.ui) { p.drag = other.drag = other.grab = null; two = twoHand(); return; } // dos manos: mover el mundo, sin dar órdenes
    const b = panelHit(p); if (b) { p.ui = true; press(btnAt(...b.uv)); return; }
    if (!start(p)) p.grab = { c: c.position.clone(), w: world.position.clone() }; // pellizco en el aire: arrastrar el mundo
  });
  c.addEventListener('selectend', () => { p.down = false; if (two) { two = null; pts.forEach(q => q.drag = q.grab = null); return; } if (p.drag) { drag(p); commit(p.drag); } p.drag = p.grab = null; });
  return p;
});
let two = null;
const mid = new THREE.Vector3(), span = new THREE.Vector3();
function twoHand() { stage.updateMatrixWorld(); const [a, b] = pts.map(p => stage.worldToLocal(p.c.position.clone())); mid.addVectors(a, b).multiplyScalar(.5); span.subVectors(b, a);
  return { mid: mid.clone(), len: Math.max(.05, span.length()), yaw: Math.atan2(span.x, span.z), pos: world.position.clone(), rot: world.rotation.y, scale: world.scale.x }; }
function moveTwo() {
  const n = twoHand(), k = Math.min(.25, Math.max(.012, two.scale * n.len / two.len)), a = n.yaw - two.yaw;
  world.scale.setScalar(k); world.rotation.y = two.rot + a;
  world.position.copy(two.pos).sub(two.mid).multiplyScalar(k / two.scale).applyAxisAngle(V.set(0, 1, 0), a).add(n.mid);
}
function panelHit(p) { ray.set(p.o, p.d); const h = ray.intersectObject(panel)[0]; return h && { uv: [h.uv.x, 1 - h.uv.y], t: h.distance }; }
function updateHands() {
  let n = 0; hot = -1;
  for (const p of pts) {
    p.line.visible = false; if (!p.on || !p.c.visible) { p.seen = false; continue; }
    V.setFromMatrixPosition(p.c.matrixWorld); V2.set(0, 0, -1).transformDirection(p.c.matrixWorld);
    const s = p.seen ? .35 : 1; p.seen = true; p.o.lerp(V, s); p.d.lerp(V2, s).normalize(); // suaviza el pulso
    for (const k in p.hand.joints) { const j = p.hand.joints[k]; if (!j.visible || n >= JOINTS * 2) continue; const r = j.jointRadius || .008; handMesh.setMatrixAt(n++, M.makeScale(r, r, r).setPosition(j.position)); }
    const tip = p.hand.joints?.['index-finger-tip']; // tocar el menú con el dedo
    if (tip?.visible) {
      p.tip.copy(tip.position); panel.worldToLocal(p.tip); const u = p.tip.x / .62 + .5, v = .5 - p.tip.y / (.62 * PH / PW), into = p.tip.z < .012 && p.tip.z > -.06 && u > 0 && u < 1 && v > 0 && v < 1;
      if (into && !p.poke && !p.down) press(btnAt(u, v)); p.poke = into;
    }
    if (two) continue;
    const ui = panelHit(p), hit = !ui && aim(p); if (ui) hot = btnAt(...ui.uv);
    if (p.grab) world.position.copy(p.grab.w).addScaledVector(V.copy(p.c.position).sub(p.grab.c).applyAxisAngle(V2.set(0, 1, 0), -stage.rotation.y), 2.5);
    if (p.drag) { drag(p); preview.push(...plan(p.drag)); } else if (hit && !p.down) { preview.push(...plan({ h: hit, x: hit.x + (S.SOLID[hit.type] && tool ? hit.n[0] : 0), z: hit.z + (S.SOLID[hit.type] && tool ? hit.n[2] : 0), sx: hit.x, sz: hit.z })); }
    p.line.visible = true; p.line.position.copy(p.o); p.line.lookAt(V.copy(p.o).sub(p.d)); 
    p.line.scale.set(1, 1, ui ? ui.t : hit ? hit.t * world.scale.x : .5); p.line.material.color.set(p.down ? 0xffc04a : 0xffffff);
  }
  if (two) moveTwo();
  handMesh.count = n; handMesh.instanceMatrix.needsUpdate = true;
}

// ---------- mouse y dedo ----------
const m = { o: new THREE.Vector3(), d: new THREE.Vector3(), over: false, ids: new Set() }, ndc = new THREE.Vector2(), el = renderer.domElement;
const point = e => { ndc.set(e.clientX / innerWidth * 2 - 1, 1 - e.clientY / innerHeight * 2); ray.setFromCamera(ndc, camera); m.o.copy(ray.ray.origin); m.d.copy(ray.ray.direction); m.over = true; };
el.addEventListener('pointerdown', e => { m.ids.add(e.pointerId); if (e.button || m.ids.size > 1) { m.drag = null; return; } point(e); start(m); });
el.addEventListener('pointermove', e => { if (m.ids.size < 2) point(e); });
addEventListener('pointerup', e => { m.ids.delete(e.pointerId); if (!e.button && m.drag) { drag(m); commit(m.drag); } m.drag = null; if (e.pointerType === 'touch') m.over = false; });
addEventListener('pointercancel', e => { m.ids.delete(e.pointerId); m.drag = null; });
el.addEventListener('contextmenu', e => e.preventDefault()); el.addEventListener('pointerleave', () => { m.over = false; });
cv.addEventListener('click', e => { const r = cv.getBoundingClientRect(); press(btnAt((e.clientX - r.left) / r.width, (e.clientY - r.top) / r.height)); });
function updateMouse() { if (m.drag) { drag(m); preview.push(...plan(m.drag)); } else if (m.over) { const h = aim(m); if (h) preview.push(...plan({ h, x: h.x + (S.SOLID[h.type] && tool ? h.n[0] : 0), z: h.z + (S.SOLID[h.type] && tool ? h.n[2] : 0), sx: h.x, sz: h.z })); } }

// ---------- entrar a VR ----------
let playing = false, place = 0;
const begin = () => { playing = true; $('#start').hidden = true; cv.hidden = renderer.xr.isPresenting; };
async function enterVR() {
  try { const s = await navigator.xr.requestSession('immersive-vr', { requiredFeatures: ['local-floor'], optionalFeatures: ['hand-tracking'] }); await renderer.xr.setSession(s); }
  catch (e) { $('#note').textContent = 'No se pudo entrar a VR: ' + e.message; }
}
renderer.xr.addEventListener('sessionstart', () => { place = 12; begin(); renderer.xr.getReferenceSpace().addEventListener('reset', () => { place = 2; }); });
renderer.xr.addEventListener('sessionend', () => { save(); handMesh.count = 0; pts.forEach(p => { p.line.visible = false; }); playing = false; two = null; stage.position.set(0, 0, 0); stage.rotation.y = 0; $('#start').hidden = false; });
function placeStage() { // acomoda la mesa frente a la cabeza, sentado o parado
  const h = renderer.xr.getCamera(); V.setFromMatrixPosition(h.matrixWorld); V2.set(0, 0, -1).transformDirection(h.matrixWorld);
  stage.position.set(V.x, V.y - 1.62, V.z); stage.rotation.y = Math.atan2(-V2.x, -V2.z);
}
panel.position.set(-.54, 1.27, -.48); panel.lookAt(0, 1.62, 0); // stage todavía está en el origen
$('#vr').onclick = enterVR; $('#flat').onclick = begin; $('#panel').append(cv); cv.hidden = true;
if (!navigator.xr) $('#vr').disabled = true, $('#note').textContent = 'Este navegador no tiene VR. Abrí este mismo link en el navegador de tus Quest.';
else navigator.xr.isSessionSupported('immersive-vr').catch(() => false).then(ok => {
  if (!ok) { $('#vr').disabled = true; $('#note').textContent = 'No detecto gafas VR acá. Abrí este mismo link en el navegador de tus Quest.'; }
  else if (window.getDigitalGoodsService) enterVR(); // dentro del APK se entra directo a VR
});
if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(() => {});

// ---------- bucle ----------
const SKY = { day: new THREE.Color(0x9fd3f5), dusk: new THREE.Color(0xf0a06a), night: new THREE.Color(0x0b1026) }, LD = new THREE.Color(1, 1, 1), LN = new THREE.Color(.2, .25, .42);
const resize = () => { if (renderer.xr.isPresenting) return; camera.aspect = innerWidth / innerHeight; camera.fov = camera.aspect < 1 ? 72 : 50; camera.updateProjectionMatrix(); renderer.setSize(innerWidth, innerHeight); };
addEventListener('resize', resize); resize();
let last = 0, uiT = 0; remesh(9);
function frame(ms) {
  const now = ms / 1000, dt = Math.min(.1, Math.max(0, now - last)); last = now;
  if (place && !--place) placeStage();
  if (playing && document.visibilityState !== 'hidden') for (let t = dt * speed; t > 1e-4; t -= .05) sim.tick(Math.min(t, .05));
  const t = sim.t, n = t < .04 ? 1 - t / .04 : t > .72 ? Math.min(1, (t - .72) / .08) : 0;
  scene.background.copy(SKY.day).lerp(SKY.dusk, Math.min(1, n * 2)).lerp(SKY.night, Math.max(0, n * 2 - 1)); day.value.copy(LD).lerp(LN, n);
  hemi.intensity = 2.2 - n * 1.3; sun.intensity = 1.4 * (1 - n); stars.material.opacity = Math.max(0, n * 2 - 1);
  if (boltT > 0) { boltT -= dt; day.value.setRGB(1.2, 1.2, 1.25); bolt.visible = boltT > 0; }
  if (arm > 0 && (arm -= dt) <= 0) uiDirty = true;
  scene.updateMatrixWorld(); preview = [];
  if (renderer.xr.isPresenting) updateHands(); else { orbit.update(); if (playing) updateMouse(); }
  panel.visible = renderer.xr.isPresenting;
  drain(); remesh(1); drawPeople(now); drawMarks(now);
  if ((uiT -= dt) < 0 || uiDirty) { drawPanel(); uiT = .4; uiDirty = false; }
  renderer.render(scene, camera);
}
renderer.setAnimationLoop(frame);
window.juego = { get sim() { return sim; }, world, stage, panel, btns, pts, renderer, frame, get tool() { return tool; } }; // para las pruebas y para curiosear
