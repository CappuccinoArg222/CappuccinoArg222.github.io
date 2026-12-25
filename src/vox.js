// Mundo de vóxeles destructible (sin gráficos): materiales, generación, prefabricados, derrumbes y mapa de paso.
export const W = 96, H = 42, D = 96, G = 8, NW = W / 2, ND = D / 2, RUIN = 65535;
// [color, emisión 0-1, brillo especular 0-1]
export const MAT = [null,
  [0x4a3d31, 0, 0], [0x675c4d, 0, 0], [0x2a2d32, 0, .3], [0x74736b, 0, .05], [0x47494b, 0, .05], [0x6b412c, 0, .2], [0x79828a, 0, .6], [0x3a414a, 0, .5],
  [0x14222c, 0, 1], [0x1fdcf5, 1, 0], [0xff2a80, 1, 0], [0xff9a1c, 1, 0], [0x74f03a, .8, 0], [0x3a6618, .2, 1], [0x57402b, 0, 0], [0x4c7334, 0, 0],
  [0x86281f, 0, .5], [0xaaa698, 0, .1], [0xb08618, 0, .2], [0x57504a, 0, 0], [0x241f1c, 0, 0], [0x15305e, 0, .9], [0x645841, 0, 0], [0x14161a, 0, .4],
  [0x573730, 0, 0], [0x29565a, 0, .35], [0x8f4c24, 0, .3]];
export const [AIR, DIRT, DUST, ROAD, CONC, CONC2, RUST, STEEL, DARK, GLASS, CYAN, PINK, AMBER, GREEN, TOXIC, WOOD, PLANT, RED, WHITE, HAZARD, RUBBLE, BED, SOLAR, TARP, BLACK, BRICK, TEAL, ORANGE] = Array.from({ length: 28 }, (_, i) => i);
const GROUND = new Uint8Array(32); [DIRT, DUST, ROAD, TOXIC, BED, RUBBLE].forEach(m => GROUND[m] = 1);
export const isGround = m => GROUND[m] === 1;
export const idx = (x, y, z) => x + z * W + y * W * D;
export const inside = (x, y, z) => x >= 0 && y >= 0 && z >= 0 && x < W && y < H && z < D;
const N6 = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];

// ---------- prefabricados: listas [x,y,z,material], base en y=0, esquina en 0,0 ----------
function build(w, d, fn) {
  const m = new Map(), put = (x, y, z, c) => { const k = x + ',' + y + ',' + z; c ? m.set(k, [x, y, z, c]) : m.delete(k); };
  const box = (x0, y0, z0, x1, y1, z1, c) => { for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) put(x, y, z, c); };
  const shell = (x0, y0, z0, x1, y1, z1, c) => { for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) if (x === x0 || x === x1 || z === z0 || z === z1 || y === y1) put(x, y, z, c); };
  fn(box, shell, put); return { w, d, vox: [...m.values()].sort((a, b) => a[1] - b[1]) };
}
const corners = (b, x0, y0, z0, x1, y1, z1, c) => { for (const x of [x0, x1]) for (const z of [z0, z1]) b(x, y0, z, x, y1, z, c); };
export const PREFAB = {
  core: build(12, 12, (b, s) => { b(0, 0, 0, 11, 0, 11, CONC2); s(1, 1, 1, 10, 6, 10, STEEL); corners(b, 1, 1, 1, 10, 7, 10, HAZARD); b(1, 3, 3, 1, 4, 8, CYAN); b(10, 3, 3, 10, 4, 8, CYAN); b(4, 1, 10, 7, 4, 10, DARK); b(5, 1, 10, 6, 3, 10, AMBER);
    s(3, 7, 3, 8, 10, 8, DARK); b(3, 8, 4, 3, 9, 7, GLASS); b(8, 8, 4, 8, 9, 7, GLASS); b(4, 8, 8, 7, 9, 8, GLASS); b(4, 11, 4, 7, 11, 7, STEEL); b(5, 12, 5, 6, 15, 6, CYAN); b(4, 13, 5, 7, 13, 6, DARK); b(2, 7, 2, 2, 9, 2, RUST); b(9, 7, 9, 9, 12, 9, RUST); b(9, 13, 9, 9, 13, 9, PINK); }),
  shelter: build(8, 8, (b, s) => { b(0, 0, 0, 7, 0, 7, CONC2); s(0, 1, 0, 7, 4, 7, RUST); b(0, 2, 0, 7, 2, 0, TEAL); b(0, 1, 2, 0, 3, 5, TEAL); b(3, 1, 7, 4, 3, 7, BLACK); b(1, 3, 7, 1, 3, 7, AMBER); b(6, 3, 7, 6, 3, 7, AMBER); b(0, 5, 0, 7, 5, 3, TARP); b(5, 5, 5, 6, 6, 6, STEEL); b(1, 5, 5, 1, 8, 5, DARK); b(7, 2, 3, 7, 3, 4, AMBER); }),
  farm: build(10, 8, (b, s) => { b(0, 0, 0, 9, 0, 7, DARK); for (const z of [1, 4]) { b(1, 1, z, 8, 1, z + 1, DIRT); for (let x = 1; x < 9; x += 1) b(x, 2, z, x, 2 + (x * 7 + z) % 2, z + (x % 2), PLANT); } corners(b, 0, 1, 0, 9, 5, 7, STEEL); b(0, 5, 0, 9, 5, 0, STEEL); b(0, 5, 7, 9, 5, 7, STEEL); b(0, 5, 3, 9, 5, 3, PINK); b(0, 5, 0, 0, 5, 7, STEEL); b(9, 5, 0, 9, 5, 7, STEEL); }),
  water: build(6, 6, (b, s) => { b(0, 0, 0, 5, 0, 5, CONC2); corners(b, 0, 1, 0, 5, 4, 5, RUST); b(0, 4, 0, 5, 4, 5, DARK); s(1, 5, 1, 4, 8, 4, TEAL); b(1, 6, 1, 4, 6, 1, CYAN); b(1, 6, 4, 4, 6, 4, CYAN); b(2, 1, 2, 3, 3, 3, STEEL); b(2, 9, 2, 3, 9, 3, STEEL); }),
  gen: build(6, 8, (b, s) => { b(0, 0, 0, 5, 0, 7, CONC2); s(0, 1, 0, 5, 3, 7, DARK); b(1, 4, 1, 4, 5, 3, ORANGE); b(0, 2, 2, 0, 2, 6, AMBER); b(5, 2, 2, 5, 2, 6, AMBER); b(1, 4, 5, 1, 8, 5, RUST); b(4, 4, 5, 4, 7, 5, RUST); b(2, 2, 7, 3, 2, 7, GREEN); b(2, 6, 2, 3, 6, 2, GREEN); }),
  workshop: build(8, 8, (b, s) => { b(0, 0, 0, 7, 0, 7, CONC2); s(0, 1, 0, 7, 4, 7, BRICK); b(1, 1, 7, 6, 3, 7, AIR); b(1, 4, 7, 6, 4, 7, HAZARD); b(1, 1, 2, 3, 2, 4, RUST); b(5, 1, 1, 6, 2, 3, STEEL); b(6, 5, 1, 6, 9, 1, DARK); b(1, 9, 1, 6, 9, 1, HAZARD); b(1, 7, 1, 1, 8, 1, STEEL); b(2, 5, 4, 5, 5, 6, SOLAR); }),
  lab: build(8, 8, (b, s) => { b(0, 0, 0, 7, 0, 7, CONC2); s(0, 1, 0, 7, 4, 7, WHITE); b(0, 2, 1, 0, 3, 6, GLASS); b(7, 2, 1, 7, 3, 6, GLASS); b(3, 1, 7, 4, 3, 7, PINK); s(2, 5, 2, 5, 7, 5, GLASS); b(3, 5, 3, 4, 6, 4, PINK); b(6, 5, 1, 6, 9, 1, STEEL); b(5, 9, 0, 7, 9, 2, STEEL); b(0, 4, 0, 7, 4, 0, PINK); }),
  clinic: build(8, 6, (b, s) => { b(0, 0, 0, 7, 0, 5, CONC2); s(0, 1, 0, 7, 4, 5, WHITE); b(3, 1, 5, 4, 3, 5, GLASS); b(0, 4, 5, 7, 4, 5, RED); b(3, 5, 1, 4, 5, 4, GREEN); b(2, 5, 2, 5, 5, 3, GREEN); b(6, 2, 5, 6, 3, 5, GREEN); }),
  antenna: build(6, 6, (b) => { b(0, 0, 0, 5, 0, 5, CONC2); corners(b, 1, 1, 1, 4, 8, 4, RUST); b(1, 4, 1, 4, 4, 4, DARK); b(1, 8, 1, 4, 8, 4, DARK); b(2, 9, 2, 3, 14, 3, STEEL); b(0, 11, 2, 5, 11, 3, WHITE); b(2, 12, 0, 3, 12, 5, WHITE); b(2, 15, 2, 3, 15, 3, PINK); b(4, 1, 2, 4, 2, 3, CYAN); }),
  wall: build(2, 2, (b) => { b(0, 0, 0, 1, 4, 1, CONC); b(0, 5, 0, 1, 5, 1, RUST); b(0, 3, 0, 1, 3, 1, CONC2); }),
  gate: build(8, 2, (b) => { b(0, 0, 0, 1, 7, 1, STEEL); b(6, 0, 0, 7, 7, 1, STEEL); b(0, 8, 0, 7, 8, 1, HAZARD); b(2, 7, 0, 5, 7, 1, CYAN); }),
  turret: build(4, 4, (b) => { b(0, 0, 0, 3, 1, 3, CONC2); b(1, 2, 1, 2, 4, 2, DARK); b(0, 2, 0, 0, 2, 0, HAZARD); b(3, 2, 3, 3, 2, 3, HAZARD); }),
  tesla: build(4, 4, (b) => { b(0, 0, 0, 3, 1, 3, DARK); b(1, 2, 1, 2, 9, 2, RUST); b(0, 4, 0, 3, 4, 3, STEEL); b(0, 7, 0, 3, 7, 3, STEEL); b(0, 10, 0, 3, 11, 3, CYAN); }),
  mortar: build(4, 4, (b, s) => { b(0, 0, 0, 3, 0, 3, CONC2); s(0, 1, 0, 3, 2, 3, TARP); b(1, 1, 1, 2, 5, 2, DARK); b(1, 6, 1, 2, 6, 1, AMBER); }),
  hangar: build(8, 8, (b, s) => { b(0, 0, 0, 7, 0, 7, CONC2); s(0, 1, 0, 7, 3, 7, DARK); b(1, 4, 1, 6, 4, 6, STEEL); b(1, 4, 1, 6, 4, 1, CYAN); b(1, 4, 6, 6, 4, 6, CYAN); b(3, 4, 3, 4, 4, 4, CYAN); b(0, 4, 0, 0, 7, 0, RUST); b(0, 8, 0, 0, 8, 0, PINK); b(2, 1, 7, 5, 2, 7, HAZARD); }),
  mine: build(2, 2, (b) => { b(0, 0, 0, 1, 0, 1, DARK); b(0, 0, 0, 0, 0, 0, PINK); }),
  solar: build(6, 6, (b) => { b(0, 0, 0, 5, 0, 5, CONC2); b(2, 1, 2, 3, 3, 3, STEEL); b(0, 4, 0, 5, 4, 5, SOLAR); b(0, 4, 0, 5, 4, 0, STEEL); b(0, 4, 5, 5, 4, 5, STEEL); b(2, 4, 1, 2, 4, 4, CYAN); }),
  cantina: build(10, 8, (b, s) => { b(0, 0, 0, 9, 0, 7, WOOD); s(0, 1, 0, 9, 4, 4, BRICK); b(1, 1, 4, 8, 3, 4, AIR); b(1, 1, 4, 8, 1, 4, WOOD); b(0, 4, 5, 9, 4, 6, TARP); b(0, 1, 6, 0, 3, 6, WOOD); b(9, 1, 6, 9, 3, 6, WOOD); b(2, 5, 4, 7, 6, 4, PINK); b(1, 5, 1, 1, 7, 1, RUST); b(3, 1, 6, 3, 1, 6, ORANGE); b(6, 1, 6, 6, 1, 6, ORANGE); b(1, 4, 2, 8, 4, 2, AMBER); }),
  silo: build(6, 6, (b, s) => { b(0, 0, 0, 5, 0, 5, CONC2); s(0, 1, 0, 5, 3, 5, DARK); b(0, 4, 0, 5, 4, 5, HAZARD); for (const x of [1, 4]) for (const z of [1, 4]) { b(x, 4, z, x, 6, z, WHITE); b(x, 7, z, x, 7, z, RED); } b(2, 4, 2, 3, 5, 3, AMBER); }),
  flamer: build(4, 4, (b) => { b(0, 0, 0, 3, 1, 3, CONC2); b(1, 2, 1, 2, 3, 2, RUST); b(0, 2, 0, 0, 5, 0, RED); b(3, 2, 0, 3, 5, 0, RED); }),
  kennel: build(6, 6, (b, s) => { b(0, 0, 0, 5, 0, 5, CONC2); s(0, 1, 0, 5, 3, 5, STEEL); b(1, 1, 5, 4, 2, 5, BLACK); b(0, 4, 0, 5, 4, 2, TEAL); b(1, 3, 5, 4, 3, 5, CYAN); }),
  decoy: build(4, 4, (b) => { b(0, 0, 0, 3, 0, 3, DARK); b(1, 1, 1, 2, 3, 2, WOOD); b(0, 4, 1, 3, 6, 2, ORANGE); b(1, 7, 1, 2, 8, 2, PINK); }),
  grenade: build(2, 2, (b) => { b(0, 0, 0, 1, 1, 1, GREEN); b(0, 2, 0, 0, 2, 0, STEEL); }),
  bomb: build(4, 4, (b) => { b(1, 0, 0, 2, 3, 3, DARK); b(0, 0, 1, 3, 3, 2, DARK); b(0, 1, 1, 3, 1, 2, RED); b(1, 4, 1, 2, 4, 2, AMBER); }),
  napalm: build(3, 3, (b) => { b(0, 0, 0, 2, 3, 2, ORANGE); b(0, 2, 0, 2, 2, 2, BLACK); b(1, 4, 1, 1, 4, 1, AMBER); }),
  cryo: build(3, 3, (b) => { b(0, 0, 0, 2, 3, 2, WHITE); b(0, 1, 0, 2, 2, 2, CYAN); b(1, 4, 1, 1, 4, 1, STEEL); }),
  gravity: build(4, 4, (b) => { b(1, 0, 1, 2, 3, 2, PINK); b(0, 1, 0, 3, 2, 3, BLACK); b(1, 1, 0, 2, 2, 3, PINK); }),
  cluster: build(4, 4, (b) => { b(0, 0, 0, 3, 2, 3, HAZARD); for (const x of [0, 2]) for (const z of [0, 2]) b(x, 3, z, x, 3, z, RED); b(0, 1, 0, 3, 1, 3, BLACK); }),
  car: build(8, 4, (b) => { b(0, 1, 0, 7, 2, 3, TEAL); b(2, 3, 0, 5, 3, 3, GLASS); b(2, 4, 0, 5, 4, 3, TEAL); b(3, 4, 1, 4, 4, 2, RUST); for (const x of [1, 6]) { b(x, 0, 0, x, 1, 0, BLACK); b(x, 0, 3, x, 1, 3, BLACK); } b(0, 2, 1, 0, 2, 2, DARK); }),
  truck: build(12, 5, (b) => { b(0, 1, 0, 11, 1, 4, DARK); b(0, 2, 0, 2, 5, 4, ORANGE); b(0, 4, 1, 0, 4, 3, GLASS); b(4, 2, 0, 11, 5, 4, RUST); b(4, 4, 0, 11, 4, 0, WHITE); b(4, 4, 4, 11, 4, 4, WHITE); for (const x of [1, 6, 10]) { b(x, 0, 0, x, 1, 0, BLACK); b(x, 0, 4, x, 1, 4, BLACK); } b(3, 1, 2, 3, 3, 2, DARK); }),
  barrel: build(2, 2, (b) => { b(0, 0, 0, 1, 2, 1, RED); b(0, 1, 0, 1, 1, 1, HAZARD); }),
  crate: build(4, 4, (b) => { b(0, 0, 0, 3, 2, 3, WOOD); b(0, 1, 0, 3, 1, 3, CYAN); b(0, 3, 0, 3, 3, 3, WOOD); }),
};
export function rotated(type, r) {
  const p = PREFAB[type], w = r & 1 ? p.d : p.w, d = r & 1 ? p.w : p.d;
  const vox = r ? p.vox.map(([x, y, z, m]) => r === 1 ? [p.d - 1 - z, y, x, m] : r === 2 ? [p.w - 1 - x, y, p.d - 1 - z, m] : [z, y, p.w - 1 - x, m]) : p.vox;
  return { w, d, vox };
}

export class Vox {
  constructor(rnd = Math.random) {
    this.rnd = rnd; this.m = new Uint8Array(W * H * D); this.own = new Uint16Array(W * H * D);
    this.dirty = new Set(); this.navDirty = true; this.falls = []; this.seen = new Int32Array(W * H * D); this.stamp = 0;
    this.hgt = new Int8Array(NW * ND); this.pass = new Uint8Array(NW * ND); this.bid = new Uint16Array(NW * ND); this.field = new Int32Array(NW * ND);
    for (let c = 0; c < 36; c++) this.dirty.add(c);
  }
  get(x, y, z) { return inside(x, y, z) ? this.m[idx(x, y, z)] : AIR; }
  set(x, y, z, m, own = 0) {
    if (!inside(x, y, z)) return; const i = idx(x, y, z); this.m[i] = m; this.own[i] = m ? own : 0; this.navDirty = true;
    const a = Math.max(0, x - 1) >> 4, b = Math.min(W - 1, x + 1) >> 4, c = Math.max(0, z - 1) >> 4, d = Math.min(D - 1, z + 1) >> 4;
    for (let i = a; i <= b; i++) for (let k = c; k <= d; k++) this.dirty.add(i + k * 6);
  }
  ground(x, z) { x = Math.min(W - 1, Math.max(0, x | 0)); z = Math.min(D - 1, Math.max(0, z | 0)); for (let y = G + 8; y > 0; y--) if (GROUND[this.m[idx(x, y, z)]]) return y + 1; return 1; }
  top(x, z) { x = Math.min(W - 1, Math.max(0, x | 0)); z = Math.min(D - 1, Math.max(0, z | 0)); for (let y = H - 1; y > 0; y--) if (this.m[idx(x, y, z)]) return y + 1; return 1; }

  // ---------- generación: claro central, calles y ruinas alrededor ----------
  generate() {
    const r = this.rnd, g = Array.from({ length: 256 }, () => r());
    const noise = (x, z) => { const X = Math.floor(x), Z = Math.floor(z), s = v => v * v * (3 - 2 * v), u = s(x - X), v = s(z - Z), q = (a, b) => g[(a & 15) + (b & 15) * 16]; return (q(X, Z) * (1 - u) + q(X + 1, Z) * u) * (1 - v) + (q(X, Z + 1) * (1 - u) + q(X + 1, Z + 1) * u) * v; };
    const road = (x, z) => (x > 17 && x < 26) || (z > 69 && z < 78) || (z > 17 && z < 25 && x > 25);
    for (let x = 0; x < W; x++) for (let z = 0; z < D; z++) {
      const c = Math.hypot(x - 48, z - 48), n = noise(x / 9, z / 9), rd = road(x, z);
      let h = c < 27 || rd ? G : G + Math.round((n - .5) * 4 * Math.min(1, (c - 27) / 8));
      for (let y = 0; y < h; y++) this.set(x, y, z, y === 0 ? BED : y === h - 1 ? (rd ? (noise(x / 2, z / 2) > .8 ? DUST : ROAD) : noise(x / 5 + 9, z / 5) > .52 ? DUST : DIRT) : DIRT);
      if (rd && h === G && ((x === 21 && z % 6 < 3) || (z === 73 && x % 6 < 3) || (z === 21 && x > 25 && x % 6 < 3))) this.set(x, G - 1, z, HAZARD, RUIN);
    }
    for (let k = 0; k < 5; k++) { // charcos tóxicos
      const x = 6 + r() * 84, z = 6 + r() * 84, R = 2.5 + r() * 3; if (Math.hypot(x - 48, z - 48) < 34) continue;
      for (let i = -6; i <= 6; i++) for (let j = -6; j <= 6; j++) if (Math.hypot(i, j) < R + r() * .8) { const a = Math.round(x + i), b = Math.round(z + j); if (!inside(a, 1, b)) continue; for (let y = G - 1; y < G + 5; y++) this.set(a, y, b, AIR); this.set(a, G - 2, b, TOXIC); }
    }
    const lots = [[8, 8, 13, 13, 30], [33, 7, 14, 11, 24], [55, 7, 12, 12, 33], [78, 8, 14, 13, 27], [81, 32, 12, 14, 22], [80, 54, 13, 11, 16], [82, 82, 11, 11, 9], [56, 82, 13, 10, 7], [34, 83, 11, 10, 8], [5, 82, 11, 11, 10], [3, 52, 12, 13, 15], [3, 30, 11, 13, 21]];
    for (const [x, z, w, d, h] of lots) this.ruin(x, z, w, d, Math.round(h * (.8 + r() * .35)), noise);
    const spots = []; for (let k = 0; k < 400 && spots.length < 26; k++) { const x = 3 + (r() * 80 | 0), z = 3 + (r() * 86 | 0); if (Math.hypot(x + 3 - 48, z + 2 - 48) > 25 && !lots.some(l => x + 12 > l[0] && x < l[0] + l[2] && z + 12 > l[1] && z < l[1] + l[3]) && !spots.some(s => Math.hypot(s[0] - x, s[1] - z) < 9)) spots.push([x, z]); }
    return spots;
  }
  ruin(x0, z0, w, d, h, noise) {
    const r = this.rnd, wall = [CONC, BRICK, CONC2, CONC][r() * 4 | 0], neon = [CYAN, PINK, AMBER][r() * 3 | 0], ox = r() * 50;
    for (let x = 0; x < w; x++) for (let z = 0; z < d; z++) {
      const X = x0 + x, Z = z0 + z; if (X >= W || Z >= D) continue;
      const base = this.ground(X, Z), cut = h * (.45 + noise(x / 4 + ox, z / 4) * .75), ex = x === 0 || x === w - 1, ez = z === 0 || z === d - 1;
      for (let y = base; y < G + 1; y++) this.set(X, y, Z, CONC2, RUIN);
      for (let y = 0; y < cut && G + y < H - 1; y++) {
        const f = y % 6, col = (x % 4 === 0 || x === w - 1) && (z % 4 === 0 || z === d - 1);
        let m = AIR;
        if (f === 0) m = CONC2; else if (col) m = ex || ez ? wall : CONC2; else if (ex || ez) m = f > 1 && f < 5 && (ex ? z : x) % 4 !== 0 ? (noise(X / 2 + y, Z / 2) > .6 ? GLASS : AIR) : wall;
        if (m && y > 3 && noise(X / 3 + y / 3, Z / 3 + y / 4) > .86) m = AIR;
        if (m === CONC2 && f === 0 && y + 1 >= cut && r() < .3) m = RUST;
        if (m) this.set(X, G + y, Z, m, RUIN);
      }
    }
    const sh = Math.min(h * .45 | 0, 14); // cartel de neón en la fachada que mira al centro
    if (sh > 5) { const face = z0 < 40; const X = x0 + 4, Z = face ? z0 + d : z0 - 1; for (let y = 4; y < sh; y++) if (y % 4) for (let i = 0; i < 2; i++) if (this.get(X + i, G + y, face ? Z - 1 : Z + 1)) this.set(X + i, G + y, Z, neon, RUIN); }
    this.sweep(x0 - 1, z0 - 1, x0 + w + 1, z0 + d + 1);
  }
  sweep(x0, z0, x1, z1) { // borra lo que quedó flotando al generar
    for (let x = x0; x <= x1; x++) for (let z = z0; z <= z1; z++) for (let y = G; y < H; y++) if (this.get(x, y, z) && !isGround(this.get(x, y, z)) && this.seen[idx(x, y, z)] !== this.stamp + 1) { const c = this.island(x, y, z); if (c) c.forEach(i => { this.m[i] = 0; this.own[i] = 0; }); }
  }

  // ---------- destrucción ----------
  // Componente conexa desde una celda; null si está sostenida por el suelo.
  island(x, y, z) {
    const s = ++this.stamp, q = [idx(x, y, z)]; this.seen[q[0]] = s;
    for (let h = 0; h < q.length; h++) {
      const i = q[h], Y = i / (W * D) | 0, Z = (i / W | 0) % D, X = i % W;
      for (const [a, b, c] of N6) {
        if (!inside(X + a, Y + b, Z + c)) continue; const k = idx(X + a, Y + b, Z + c), m = this.m[k];
        if (!m || this.seen[k] === s) continue; if (GROUND[m]) return null; this.seen[k] = s; q.push(k);
      }
    }
    return q;
  }
  // Muerde una esfera. keep(own) protege lo que no se debe romper. Devuelve lo arrancado.
  carve(cx, cy, cz, r, { chance = 1, keep, ground = true } = {}) {
    const out = [], R = Math.ceil(r);
    for (let x = Math.floor(cx) - R; x <= cx + R; x++) for (let y = Math.floor(cy) - R; y <= cy + R; y++) for (let z = Math.floor(cz) - R; z <= cz + R; z++) {
      if (!inside(x, y, z) || Math.hypot(x + .5 - cx, y + .5 - cy, z + .5 - cz) > r) continue;
      const i = idx(x, y, z), m = this.m[i]; if (!m || m === BED || y < 4 || (GROUND[m] && m !== RUBBLE && !ground)) continue;
      if (keep && keep(this.own[i])) continue; if (chance < 1 && this.rnd() > chance) continue;
      out.push([x, y, z, m, this.own[i]]);
    }
    for (const [x, y, z] of out) this.set(x, y, z, AIR);
    this.unsupported(out); return out;
  }
  unsupported(removed) { // busca pedazos que quedaron en el aire y los suelta como cuerpos rígidos
    const done = new Set();
    for (const [x, y, z] of removed) for (const [a, b, c] of N6) {
      const X = x + a, Y = y + b, Z = z + c; if (!inside(X, Y, Z)) continue; const i = idx(X, Y, Z), m = this.m[i];
      if (!m || GROUND[m] || done.has(i)) continue;
      const isl = this.island(X, Y, Z); if (!isl) { continue; }
      isl.forEach(k => done.add(k)); this.drop(isl);
    }
  }
  drop(cells) {
    const parts = new Map(), big = cells.length > 260, j = this.rnd() * 7 | 0; // los pedazos grandes se parten
    for (const i of cells) {
      const Y = i / (W * D) | 0, Z = (i / W | 0) % D, X = i % W, k = big ? ((X + j) / 7 | 0) + ',' + ((Y + j) / 6 | 0) + ',' + ((Z + j) / 7 | 0) : 0;
      if (!parts.has(k)) parts.set(k, []); parts.get(k).push([X, Y, Z, this.m[i], this.own[i]]);
    }
    for (const p of parts.values()) { for (const [x, y, z] of p) this.set(x, y, z, AIR); this.falls.push(p); }
  }
  raycast(o, d, max = 400) {
    let t0 = 0, t1 = max; const S = [W, H, D];
    for (let a = 0; a < 3; a++) { if (Math.abs(d[a]) < 1e-9) { if (o[a] < 0 || o[a] > S[a]) return null; continue; } let n = -o[a] / d[a], f = (S[a] - o[a]) / d[a]; if (n > f) [n, f] = [f, n]; t0 = Math.max(t0, n); t1 = Math.min(t1, f); }
    if (t0 >= t1) return null;
    const p = [0, 1, 2].map(a => Math.min(S[a] - 1, Math.max(0, Math.floor(o[a] + d[a] * (t0 + 1e-5))))), st = d.map(Math.sign), dt = d.map(v => Math.abs(1 / v)), tm = [0, 1, 2].map(a => d[a] ? (p[a] + (d[a] > 0) - o[a]) / d[a] : Infinity);
    let t = t0;
    while (inside(...p) && t < max) { const m = this.get(...p); if (m) return { x: p[0], y: p[1], z: p[2], t, m, own: this.own[idx(...p)] }; const a = tm[0] < tm[1] ? (tm[0] < tm[2] ? 0 : 2) : tm[1] < tm[2] ? 1 : 2; p[a] += st[a]; t = tm[a]; tm[a] += dt[a]; }
    return null;
  }

  // ---------- mapa de paso: celdas de 2x2 vóxeles ----------
  // pass: 0 libre, 1 ruina, 2 construcción propia, 3 portón
  nav(gates) {
    this.navDirty = false;
    for (let cz = 0; cz < ND; cz++) for (let cx = 0; cx < NW; cx++) {
      const c = cx + cz * NW; let h = 0, block = 0, who = 0;
      for (let k = 0; k < 4; k++) h = Math.max(h, this.ground(cx * 2 + (k & 1), cz * 2 + (k >> 1)));
      for (let k = 0; k < 4; k++) { let n = 0; for (let y = h; y < h + 6; y++) { const i = idx(cx * 2 + (k & 1), y, cz * 2 + (k >> 1)); if (this.m[i] && !GROUND[this.m[i]]) { n++; if (this.own[i] !== RUIN) who = this.own[i]; } } block += n; }
      this.hgt[c] = h; this.bid[c] = who; this.pass[c] = who && gates.has(who) ? 3 : block > 3 ? (who ? 2 : 1) : who ? 0 : 0;
    }
    for (const g of gates.values()) for (const c of g.cells) if (this.pass[c] === 0 || this.pass[c] === 3) { this.pass[c] = 3; this.bid[c] = g.id; }
  }
  flow(goals, heat) { // distancia de cada celda a la meta para los enemigos; romper paredes cuesta
    const f = this.field; f.fill(1e9); const B = [[]]; for (const c of goals) { f[c] = 0; B[0].push(c); }
    for (let k = 0; k < B.length; k++) { if (!B[k]) continue; for (const c of B[k]) { if (f[c] !== k) continue; const x = c % NW, z = c / NW | 0;
      for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + a, Z = z + b; if (X < 0 || Z < 0 || X >= NW || Z >= ND) continue; const n = X + Z * NW, p = this.pass[n], q = k + 1 + (p === 1 ? 40 : p ? 14 : 0) + (Math.abs(this.hgt[n] - this.hgt[c]) > 2 ? 12 : 0) + (heat ? heat[n] | 0 : 0); if (q < f[n]) { f[n] = q; (B[q] ??= []).push(n); } } } }
  }
  path(from, isGoal, prev = new Int32Array(NW * ND)) { // ruta más corta para los aliados
    prev.fill(-1); prev[from] = from; const q = [from];
    for (let h = 0; h < q.length; h++) { const c = q[h]; if (isGoal(c)) { const r = []; for (let k = c; k !== from; k = prev[k]) r.push(k); return r.reverse(); }
      const x = c % NW, z = c / NW | 0;
      for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) { const X = x + a, Z = z + b; if (X < 0 || Z < 0 || X >= NW || Z >= ND) continue; const n = X + Z * NW, ok = i => this.pass[i] === 0 || this.pass[i] === 3;
        if (prev[n] >= 0 || !ok(n) || Math.abs(this.hgt[n] - this.hgt[c]) > 2 || (a && b && (!ok(x + a + z * NW) || !ok(x + (z + b) * NW)))) continue; prev[n] = c; q.push(n); } }
    return null;
  }
}
export const cellOf = (x, z) => Math.min(NW - 1, Math.max(0, x / 2 | 0)) + Math.min(ND - 1, Math.max(0, z / 2 | 0)) * NW;
