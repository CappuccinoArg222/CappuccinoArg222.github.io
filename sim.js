// Simulación pura (sin gráficos): mundo de bloques, colonos, órdenes y enemigos.
export const W = 48, H = 24, D = 48, N = W * D * H, SEA = 7, DAY = 240;
export const AIR = 0, GRASS = 1, DIRT = 2, STONE = 3, SAND = 4, WATER = 5, LOG = 6, LEAF = 7, PLANK = 8, BRICK = 9,
  GLASS = 10, ROOF = 11, DOOR = 12, BED = 13, TORCH = 14, CROP = 15, BUSH = 16, FIRE = 17;
export const HARVEST = 0, TREE = 100, CABIN = 101; // TREE y CABIN son herramientas, no bloques

const flags = (...t) => { const a = new Uint8Array(32); t.forEach(i => a[i] = 1); return a; };
export const SOLID = flags(GRASS, DIRT, STONE, SAND, LOG, LEAF, PLANK, BRICK, GLASS, ROOF);
export const OPAQUE = flags(GRASS, DIRT, STONE, SAND, LOG, LEAF, PLANK, BRICK, ROOF);
export const LIGHT = flags(TORCH, FIRE);
export const COST = { [PLANK]: { wood: 1 }, [BRICK]: { stone: 1 }, [GLASS]: { stone: 1 }, [ROOF]: { wood: 1 },
  [DOOR]: { wood: 1 }, [BED]: { wood: 4 }, [TORCH]: { wood: 1 } };
const YIELD = { [LOG]: { wood: 5 }, [PLANK]: { wood: 1 }, [ROOF]: { wood: 1 }, [DOOR]: { wood: 1 }, [BED]: { wood: 4 },
  [STONE]: { stone: 1 }, [BRICK]: { stone: 1 }, [GLASS]: { stone: 1 }, [BUSH]: { food: 4 }, [TORCH]: { wood: 1 } };
const NAMES = ['Lola', 'Tito', 'Mora', 'Beto', 'Nina', 'Fede', 'Juana', 'Pipo', 'Cata', 'Rulo', 'Emi', 'Santi', 'Uma', 'Dante', 'Alma', 'Ciro'];
const DIRS = [[1, 0], [-1, 0], [0, 1], [0, -1]];
const MAX_COLONISTS = 12;

export const idx = (x, y, z) => x + z * W + y * W * D;
export const xyz = i => [i % W, (i / (W * D)) | 0, ((i / W) | 0) % D];
export const inside = (x, y, z) => x >= 0 && z >= 0 && y >= 0 && x < W && z < D && y < H;

export class Sim {
  constructor(saved, rnd = Math.random) {
    this.rnd = rnd;
    this.b = new Uint8Array(N); this.meta = new Uint8Array(N);
    this.jobs = new Map(); // celda -> {i, t, by}
    this.colonists = []; this.enemies = []; this.dirty = new Set(); this.msgs = []; this.events = [];
    this.res = { wood: 30, stone: 15, food: 25 };
    this.time = DAY * 0.05; this.nextId = 1; this.god = false; this.bolt = 0;
    this.prev = new Int32Array(N); this.queue = new Int32Array(N); this.goal = new Int32Array(N);
    if (saved) this.load(saved); else this.generate();
    this.markAll();
  }
  get day() { return Math.floor(this.time / DAY) + 1; }
  get t() { return (this.time % DAY) / DAY; }
  get night() { return this.t > 0.76; }
  say(m) { this.msgs.push(m); if (this.msgs.length > 3) this.msgs.shift(); }

  // ---------- mundo ----------
  get(x, y, z) { return inside(x, y, z) ? this.b[idx(x, y, z)] : AIR; }
  set(x, y, z, t) {
    if (!inside(x, y, z)) return;
    const i = idx(x, y, z), old = this.b[i];
    this.b[i] = t; this.meta[i] = 0;
    if (LIGHT[t] || LIGHT[old]) this.markAll(); else this.mark(x, z);
  }
  mark(x, z) {
    for (const dx of [-1, 1]) for (const dz of [-1, 1]) {
      const cx = Math.min(W - 1, Math.max(0, x + dx)) >> 4, cz = Math.min(D - 1, Math.max(0, z + dz)) >> 4;
      this.dirty.add(cx + cz * 3);
    }
  }
  markAll() { for (let c = 0; c < 9; c++) this.dirty.add(c); }
  surface(x, z) { // primera celda libre sobre el terreno, ignorando árboles
    for (let y = H - 2; y >= 0; y--) { const t = this.get(x, y, z); if (SOLID[t] && t !== LEAF && t !== LOG) return y + 1; }
    return 0;
  }
  generate() {
    const g = Array.from({ length: 400 }, () => this.rnd());
    const noise = (x, z) => {
      const X = Math.floor(x), Z = Math.floor(z), s = v => v * v * (3 - 2 * v), u = s(x - X), v = s(z - Z);
      const q = (a, b) => g[((a % 20) + 20) % 20 + (((b % 20) + 20) % 20) * 20];
      return (q(X, Z) * (1 - u) + q(X + 1, Z) * u) * (1 - v) + (q(X, Z + 1) * (1 - u) + q(X + 1, Z + 1) * u) * v;
    };
    for (let x = 0; x < W; x++) for (let z = 0; z < D; z++) {
      let h = 3 + noise(x / 13, z / 13) * 9 + noise(x / 5 + 7, z / 5 + 7) * 3;
      const r = Math.hypot(x - W / 2, z - D / 2);
      const k = Math.min(1, Math.max(0, (r - 5) / 7)); // claro plano en el centro
      h = Math.round(9 * (1 - k) + h * k);
      for (let y = 0; y < Math.max(h, SEA); y++) {
        let t = WATER;
        if (y < h) t = h > 11 || y < h - 3 ? STONE : h <= SEA ? SAND : y === h - 1 ? GRASS : DIRT;
        this.b[idx(x, y, z)] = t;
      }
    }
    const c = W / 2;
    this.b[idx(c, this.surface(c, c), c)] = FIRE;
    for (let k = 0; k < 270; k++) {
      const x = (this.rnd() * W) | 0, z = (this.rnd() * D) | 0;
      if (Math.hypot(x - c, z - c) < 6) continue;
      if (this.rnd() < 0.75) this.plantTree(x, z);
      else { const y = this.surface(x, z); if (this.get(x, y - 1, z) === GRASS && !this.get(x, y, z)) this.b[idx(x, y, z)] = BUSH; }
    }
    for (let k = 0; k < 3; k++) this.addColonist();
    this.say('Tus 3 colonos te esperan. Marcá árboles para talar.');
  }
  plantTree(x, z) {
    const y = this.surface(x, z);
    if (x < 1 || z < 1 || x > W - 2 || z > D - 2 || y + 5 >= H || this.get(x, y - 1, z) !== GRASS) return false;
    for (let dx = -2; dx <= 2; dx++) for (let dz = -2; dz <= 2; dz++) for (let dy = 0; dy < 5; dy++)
      if (Math.abs(dx) < 2 && Math.abs(dz) < 2 && dy > 1 ? this.get(x + dx, y + dy, z + dz) : this.get(x + dx, y + dy, z + dz) === LOG || (!dx && !dz && this.get(x, y + dy, z))) return false;
    for (let dx = -1; dx <= 1; dx++) for (let dz = -1; dz <= 1; dz++) { this.set(x + dx, y + 2, z + dz, LEAF); this.set(x + dx, y + 3, z + dz, LEAF); }
    this.set(x, y + 4, z, LEAF);
    for (let dy = 0; dy < 3; dy++) this.set(x, y + dy, z, LOG);
    return true;
  }
  trunk(x, y, z) { // base del árbol al que pertenece una celda de tronco u hojas
    for (let dx = -1; dx <= 1; dx++) for (let dz = -1; dz <= 1; dz++) for (let yy = y; yy >= Math.max(0, y - 4); yy--)
      if (this.get(x + dx, yy, z + dz) === LOG && this.get(x + dx, yy - 1, z + dz) !== LOG) return [x + dx, yy, z + dz];
    return null;
  }
  remove(x, y, z) { // quita el bloque y devuelve lo que rinde
    const t = this.get(x, y, z), i = idx(x, y, z);
    if (t === AIR || t === FIRE || (y === 0 && t !== WATER)) return {};
    if (t === CROP) { const ripe = this.meta[i] >= 3; this.set(x, y, z, ripe ? CROP : AIR); return ripe ? { food: 3 } : {}; }
    if (t === LOG || t === LEAF) {
      const b = this.trunk(x, y, z);
      if (!b) { this.set(x, y, z, AIR); return {}; }
      for (let dy = 0; dy < 5; dy++) for (let dx = -1; dx <= 1; dx++) for (let dz = -1; dz <= 1; dz++) {
        const q = this.get(b[0] + dx, b[1] + dy, b[2] + dz);
        if (q === LEAF || (q === LOG && !dx && !dz)) this.set(b[0] + dx, b[1] + dy, b[2] + dz, AIR);
      }
      return YIELD[LOG];
    }
    this.set(x, y, z, AIR);
    const above = this.get(x, y + 1, z); // lo que estaba apoyado encima se cae
    if (above === LOG) this.gain(this.remove(x, y + 1, z));
    else if ([CROP, BUSH, TORCH, BED, DOOR].includes(above)) { this.gain(YIELD[above]); this.set(x, y + 1, z, AIR); }
    return YIELD[t] || {};
  }
  gain(r) { for (const k in r) this.res[k] += r[k]; }
  raycast(o, d, hideRoof) { // recorrido voxel a voxel; o y d en coordenadas del mundo
    let t0 = 0, t1 = Infinity, ax = -1;
    const S = [W, H, D];
    for (let a = 0; a < 3; a++) {
      if (Math.abs(d[a]) < 1e-9) { if (o[a] < 0 || o[a] > S[a]) return null; continue; }
      let n = -o[a] / d[a], f = (S[a] - o[a]) / d[a]; if (n > f) [n, f] = [f, n];
      if (n > t0) { t0 = n; ax = a; } t1 = Math.min(t1, f);
    }
    if (t0 >= t1) return null;
    const p = [0, 1, 2].map(a => Math.min(S[a] - 1, Math.max(0, Math.floor(o[a] + d[a] * (t0 + 1e-6)))));
    const st = d.map(Math.sign), dt = d.map(v => Math.abs(1 / v));
    const tm = [0, 1, 2].map(a => d[a] ? ((p[a] + (d[a] > 0 ? 1 : 0)) - o[a]) / d[a] : Infinity);
    let t = t0;
    while (inside(p[0], p[1], p[2])) {
      const q = this.get(...p);
      if (q && !(hideRoof && q === ROOF)) { const n = [0, 0, 0]; if (ax >= 0) n[ax] = -st[ax]; return { x: p[0], y: p[1], z: p[2], n, t, type: q }; }
      ax = tm[0] < tm[1] ? (tm[0] < tm[2] ? 0 : 2) : (tm[1] < tm[2] ? 1 : 2);
      p[ax] += st[ax]; t = tm[ax]; tm[ax] += dt[ax];
    }
    return null;
  }

  // ---------- órdenes ----------
  // Devuelve las celdas [i, tipo] que tocaría la herramienta entre el punto a y el (x,z) final.
  plan(tool, a, bx, bz, wall) {
    const out = [], add = (x, y, z, t) => { if (inside(x, y, z) && y > 0 && y < H - 1 && this.get(x, y, z) !== FIRE) out.push([idx(x, y, z), t]); };
    const flat = SOLID[a.type] || a.type === WATER;
    const px = flat ? a.x + a.n[0] : a.x, py = flat ? a.y + a.n[1] : a.y, pz = flat ? a.z + a.n[2] : a.z;
    if (tool === CABIN) { this.planCabin(px, py, pz, add); return out; }
    const sx = tool === HARVEST ? a.x : px, sz = tool === HARVEST ? a.z : pz;
    const x0 = Math.max(0, Math.min(sx, bx)), x1 = Math.min(W - 1, Math.max(sx, bx)), z0 = Math.max(0, Math.min(sz, bz)), z1 = Math.min(D - 1, Math.max(sz, bz));
    const single = tool === BED || tool === DOOR || tool === TORCH || tool === TREE;
    for (let x = x0; x <= x1; x++) for (let z = z0; z <= z1; z++) {
      if (single && (x !== sx || z !== sz)) continue;
      if (tool === HARVEST) {
        if (a.type === LOG || a.type === LEAF) {
          const s = this.surface(x, z);
          if (this.get(x, s, z) === LOG) add(x, s, z, HARVEST);
          else if (x0 === x1 && z0 === z1) { const b = this.trunk(a.x, a.y, a.z); if (b) add(...b, HARVEST); }
        } else if (a.type === BUSH || a.type === CROP) { const s = this.surface(x, z); if (this.get(x, s, z) === a.type) add(x, s, z, HARVEST); }
        else { const t = this.get(x, a.y, z); if (t && t !== WATER && t !== LOG && t !== LEAF) add(x, a.y, z, HARVEST); }
      } else if (tool === CROP) {
        const s = this.surface(x, z), g = this.get(x, s - 1, z);
        if (Math.abs(s - py) < 4 && (g === GRASS || g === DIRT) && !this.get(x, s, z)) add(x, s, z, CROP);
      } else if (tool === TREE) add(x, this.surface(x, z), z, TREE);
      else if (tool === DOOR) { for (let k = 0; k < 2; k++) if (!SOLID[this.get(x, py + k, z)] || this.get(x, py + k, z) === PLANK) add(x, py + k, z, DOOR); }
      else if (wall) {
        if (x !== x0 && x !== x1 && z !== z0 && z !== z1) continue;
        const s = this.surface(x, z);
        for (let y = Math.abs(s - py) < 4 ? Math.min(s, py) : py; y < py + 3; y++) if (!SOLID[this.get(x, y, z)]) add(x, y, z, tool);
      } else if (!SOLID[this.get(x, py, z)]) add(x, py, z, tool);
    }
    return out;
  }
  planCabin(px, py, pz, add) { // 5x5 con puerta al frente, 2 camas, antorcha y techo
    if (px < 2 || pz < 2 || px > W - 3 || pz > D - 3 || py > H - 6) return;
    for (let dx = -2; dx <= 2; dx++) for (let dz = -2; dz <= 2; dz++) {
      const x = px + dx, z = pz + dz, edge = Math.abs(dx) === 2 || Math.abs(dz) === 2;
      for (let y = py - 1; y > 0 && !SOLID[this.get(x, y, z)]; y--) add(x, y, z, DIRT);
      for (let k = 0; k < 3; k++) {
        const door = dz === 2 && dx === 0 && k < 2, win = k === 1 && dx && dz === -2 && Math.abs(dx) === 1;
        const item = k || dz !== -1 ? AIR : dx ? BED : TORCH;
        const t = edge ? (door ? DOOR : win ? GLASS : PLANK) : item;
        if (t || this.get(x, py + k, z)) add(x, py + k, z, t);
      }
      add(x, py + 3, z, ROOF);
    }
  }
  order(cells) {
    for (const [i, t] of cells) {
      if (this.god || t === TREE || t === WATER) this.finish(i, t, true); // agua y árboles siempre son poder divino
      else this.jobs.set(i, { i, t, by: 0 });
    }
  }
  cancel(a, bx, bz) {
    const x0 = Math.min(a.x, bx), x1 = Math.max(a.x, bx), z0 = Math.min(a.z, bz), z1 = Math.max(a.z, bz);
    let n = 0;
    for (const i of [...this.jobs.keys()]) { const [x, , z] = xyz(i); if (x >= x0 && x <= x1 && z >= z0 && z <= z1) { this.jobs.delete(i); n++; } }
    return n;
  }
  afford(t) { const c = COST[t]; for (const k in c) if (this.res[k] < c[k]) return false; return true; }
  occupied(x, y, z) { return [...this.colonists, ...this.enemies].some(u => { const [a, b, c] = this.cell(u); return a === x && c === z && (b === y || b + 1 === y); }); }
  finish(i, t, free) {
    const [x, y, z] = xyz(i);
    if (t === TREE) { this.plantTree(x, z); return true; }
    if (SOLID[t] && this.occupied(x, y, z)) return false;
    if (!free) { if (!this.afford(t)) return false; for (const k in COST[t]) this.res[k] -= COST[t][k]; }
    const got = this.b[i] ? this.remove(x, y, z) : {};
    if (!free || t === HARVEST) this.gain(got);
    if (t) this.set(x, y, z, t);
    if (SOLID[t] && this.get(x, y - 1, z) === GRASS) this.set(x, y - 1, z, DIRT);
    return true;
  }
  strike(x, y, z) { // el rayo de dios
    if (this.bolt > 0) return false;
    this.bolt = 2; this.events.push(['bolt', x, y, z]);
    let k = 0;
    for (const e of this.enemies) if (Math.hypot(e.x - x, e.y - y, e.z - z) < 3.5) { e.hp = 0; k++; }
    if (k) this.say(`¡Rayo! ${k} zombi${k > 1 ? 's' : ''} menos.`);
    return true;
  }

  // ---------- caminar ----------
  free(x, y, z, enemy) { const t = this.get(x, y, z); return !SOLID[t] && t !== WATER && !(enemy && t === DOOR); }
  stand(x, y, z, enemy) { return x >= 0 && z >= 0 && x < W && z < D && y > 0 && y < H - 1 && SOLID[this.get(x, y - 1, z)] === 1 && this.free(x, y, z, enemy) && this.free(x, y + 1, z, enemy); }
  cell(u) { return [Math.floor(u.x), Math.round(u.y), Math.floor(u.z)]; }
  // Búsqueda en anchura; isGoal(celda) decide. Devuelve la ruta (sin la celda inicial) o null.
  path(u, isGoal, max = N) {
    const [sx, sy, sz] = this.cell(u), start = idx(sx, sy, sz), { prev, queue } = this, en = u.enemy;
    prev.fill(-1); prev[start] = start; queue[0] = start;
    for (let h = 0, n = 1; h < n && h < max; h++) {
      const c = queue[h];
      if (isGoal(c)) { const r = []; for (let k = c; k !== start; k = prev[k]) r.push(k); return r.reverse(); }
      const [x, y, z] = xyz(c);
      for (const [dx, dz] of DIRS) for (let dy = 1; dy >= -1; dy--) {
        const nx = x + dx, ny = y + dy, nz = z + dz;
        if (!this.stand(nx, ny, nz, en) || (dy === 1 && !this.free(x, y + 2, z, en)) || (dy === -1 && !this.free(nx, y + 1, nz, en))) continue;
        const k = idx(nx, ny, nz); if (prev[k] < 0) { prev[k] = c; queue[n++] = k; }
        break;
      }
    }
    return null;
  }
  settle(u) { // si le sacaron el piso o lo taparon, va al lugar pisable más cercano
    const [x, y, z] = this.cell(u);
    if (this.stand(x, y, z, u.enemy)) return;
    let best = null, bd = 1e9;
    for (let r = 0; r < W && !best; r = r ? r * 2 : 1)
      for (let i = Math.max(0, x - r); i <= Math.min(W - 1, x + r); i++) for (let k = Math.max(0, z - r); k <= Math.min(D - 1, z + r); k++) for (let j = 1; j < H - 1; j++)
        if (this.stand(i, j, k, u.enemy)) { const d = Math.hypot(i - x, j - y, k - z); if (d < bd) { bd = d; best = [i, j, k]; } }
    if (best) { u.x = best[0] + .5; u.y = best[1]; u.z = best[2] + .5; }
    u.path = []; this.release(u);
  }
  release(u) { if (u.job) { if (u.job.by === u.id) u.job.by = 0; u.job = null; } u.act = 'idle'; u.work = 0; }

  // ---------- habitantes ----------
  addColonist() {
    const u = { id: this.nextId++, name: NAMES[(this.nextId * 7 + this.day) % NAMES.length], x: W / 2 + .5 + (this.colonists.length % 3) - 1, y: this.surface(W / 2 + 1, D / 2 + 1), z: D / 2 + 1.5,
      hp: 100, hunger: 80, energy: 90, path: [], act: 'idle', work: 0, wait: 0, job: null, dir: 0, hue: this.rnd() };
    this.settle(u); this.colonists.push(u); return u;
  }
  spawnEnemies() {
    const n = Math.min(10, 1 + Math.floor(this.day / 2), this.colonists.length + 1), lights = [];
    this.b.forEach((t, i) => { if (LIGHT[t]) lights.push(xyz(i)); });
    let made = 0;
    for (let k = 0; k < 400 && made < n; k++) {
      const x = (this.rnd() * W) | 0, z = (this.rnd() * D) | 0, y = this.surface(x, z);
      if (!this.stand(x, y, z, true) || this.colonists.some(c => Math.hypot(c.x - x, c.z - z) < 11) || lights.some(l => Math.hypot(l[0] - x, l[2] - z) < 8)) continue;
      this.enemies.push({ id: this.nextId++, enemy: true, x: x + .5, y, z: z + .5, hp: 45, path: [], act: 'walk', wait: 0, hit: 0, dir: 0 }); made++;
    }
    if (made) { this.say(`¡Cuidado! ${made} zombi${made > 1 ? 's' : ''}. Usá el Rayo.`); this.events.push(['alarm']); }
  }
  walk(u, dt, speed) {
    if (!u.path.length) return true;
    const [x, y, z] = xyz(u.path[0]);
    if (!this.stand(x, y, z, u.enemy)) { u.path = []; this.release(u); return false; }
    const dx = x + .5 - u.x, dz = z + .5 - u.z, d = Math.hypot(dx, dz), s = speed * dt;
    if (d > .01) u.dir = Math.atan2(dx, dz);
    if (d <= s) { u.x = x + .5; u.z = z + .5; u.y = y; u.path.shift(); }
    else { u.x += dx / d * s; u.z += dz / d * s; if (d < .6) u.y += (y - u.y) * Math.min(1, dt * 14); }
    u.moving = true;
    return !u.path.length;
  }
  tick(dt) {
    const wasNight = this.night, day0 = this.day;
    this.time += dt; this.bolt = Math.max(0, this.bolt - dt);
    if (!wasNight && this.night) { if (this.day > 1) this.spawnEnemies(); else this.say('Cae la noche. Mañana habrá zombis.'); }
    if (this.day !== day0) this.dawn();
    this.grow(dt);
    for (const u of this.colonists) this.live(u, dt);
    for (const e of this.enemies) this.hunt(e, dt);
    if (this.enemies.some(e => e.hp <= 0)) this.enemies = this.enemies.filter(e => e.hp > 0);
    for (const u of this.colonists) if (u.hp <= 0) { this.release(u); this.say(`Murió ${u.name}.`); this.events.push(['death']); }
    if (this.colonists.some(u => u.hp <= 0)) this.colonists = this.colonists.filter(u => u.hp > 0);
  }
  dawn() {
    if (this.enemies.length) { this.enemies = []; this.say('Sale el sol y los zombis se deshacen.'); }
    const beds = this.b.reduce((n, t) => n + (t === BED), 0), n = this.colonists.length;
    if (!n) { this.res.food = Math.max(this.res.food, 15); for (let k = 0; k < 3; k++) this.addColonist(); this.say('Llegaron 3 colonos nuevos. Otra oportunidad.'); }
    else if (n < MAX_COLONISTS && beds > n && this.res.food >= n * 3) this.say(`¡${this.addColonist().name} se suma a la colonia!`);
    else this.say(n >= MAX_COLONISTS ? `Día ${this.day}. ¡La colonia está completa!` : `Día ${this.day}. ` + (beds > n ? 'Con más comida llegan colonos.' : 'Con más camas llegan colonos.'));
  }
  grow(dt) { // prueba celdas al azar: cada cultivo tarda en promedio ~1/3 de día por etapa
    const tries = N * dt / 110; let n = Math.floor(tries) + (this.rnd() < tries % 1 ? 1 : 0);
    while (n--) {
      const i = (this.rnd() * N) | 0;
      if (this.b[i] === CROP && this.meta[i] < 3) { this.meta[i]++; const [x, , z] = xyz(i); this.mark(x, z); }
    }
  }
  live(u, dt) {
    u.moving = false; this.settle(u);
    u.hunger = Math.max(0, u.hunger - dt * 100 / (DAY * 1.6));
    if (u.act !== 'sleep') u.energy = Math.max(0, u.energy - dt * 100 / (DAY * 1.5));
    u.hp = u.hunger > 0 ? Math.min(100, u.hp + dt * .6) : u.hp - dt * .5;
    let foe = null, fd = 6;
    for (const e of this.enemies) { const d = Math.hypot(e.x - u.x, e.y - u.y, e.z - u.z); if (d < fd) { fd = d; foe = e; } }
    if (foe) {
      if (u.act !== 'fight') { this.release(u); u.act = 'fight'; u.path = []; u.wait = 0; }
      u.wait -= dt;
      if (fd < 1.7) { u.dir = Math.atan2(foe.x - u.x, foe.z - u.z); u.path = []; if (u.wait <= 0) { foe.hp -= 9; u.wait = .7; this.events.push(['hit']); } }
      else { if (u.wait <= 0) { const g = idx(...this.cell(foe)); u.path = this.path(u, c => c === g, 600) || []; u.wait = .8; } this.walk(u, dt, 3); }
      return;
    }
    if (u.act === 'fight') this.release(u);
    if (u.act === 'sleep') {
      if (u.path.length) { this.walk(u, dt, 2.5); return; }
      u.bed = this.get(...this.cell(u)) === BED;
      u.energy = Math.min(100, u.energy + dt * (u.bed ? 2.2 : 1.1));
      if (u.energy >= 100 || (u.energy > 50 && !this.night) || (u.hunger < 8 && this.res.food > 0)) this.release(u);
      return;
    }
    if (u.act === 'eat') { u.work += dt; if (u.work > 2) { if (this.res.food > 0) { this.res.food--; u.hunger = Math.min(100, u.hunger + 45); } this.release(u); } return; }
    if (u.act === 'job') {
      const j = u.job;
      if (this.jobs.get(j.i) !== j) { this.release(u); return; }
      if (!this.walk(u, dt, 2.8)) return;
      const [x, , z] = xyz(j.i); u.dir = Math.atan2(x + .5 - u.x, z + .5 - u.z); u.working = true; u.work += dt;
      if (u.work > (j.t ? .9 : 1.3)) {
        const [, jy] = xyz(j.i), ripe = j.auto;
        if (this.finish(j.i, j.t, false)) { this.jobs.delete(j.i); this.events.push([j.t ? 'place' : 'dig', x, jy, z]); if (ripe) u.wait = 0; }
        this.release(u); u.wait = .1; 
      }
      return;
    }
    u.wait -= dt; if (u.path.length) { this.walk(u, dt, 1.6); if (!u.path.length) u.wait = Math.max(u.wait, 1); }
    if (u.wait > 0) return;
    if (u.hunger < 35 && this.res.food > 0) { u.act = 'eat'; u.work = 0; u.path = []; return; }
    if (u.energy < 12 || (this.night && u.energy < 75)) {
      u.act = 'sleep'; u.work = 0;
      const taken = new Set(this.colonists.filter(o => o !== u && o.act === 'sleep').map(o => o.path.length ? o.path[o.path.length - 1] : idx(...this.cell(o))));
      u.path = this.path(u, c => this.b[c] === BED && !taken.has(c)) || []; return;
    }
    if (this.seekJob(u)) return;
    u.wait = 1.5 + this.rnd() * 2; // sin trabajo: pasear
    let steps = 3 + this.rnd() * 25; u.path = this.path(u, () => --steps < 0) || [];
  }
  seekJob(u) {
    const { goal } = this, list = []; goal.fill(0);
    this.b.forEach((t, i) => { if (t === CROP && this.meta[i] >= 3 && !this.jobs.has(i)) this.jobs.set(i, { i, t: HARVEST, by: 0, auto: true }); });
    for (const j of this.jobs.values()) {
      if (j.by) continue;
      const [x, y, z] = xyz(j.i), cur = this.b[j.i];
      if ((j.t === HARVEST && cur === AIR) || (j.t && cur === j.t)) { this.jobs.delete(j.i); continue; }
      if (j.t && !this.afford(j.t)) continue;
      if (j.t && !SOLID[this.get(x, y - 1, z)] && !(SOLID[j.t] && (DIRS.some(([a, c]) => SOLID[this.get(x + a, y, z + c)]) || SOLID[this.get(x, y + 1, z)])) && !(j.t === DOOR && this.get(x, y - 1, z) === DOOR)) continue;
      list.push(j);
      for (let dx = -1; dx <= 1; dx++) for (let dz = -1; dz <= 1; dz++) {
        if (!dx && !dz) { if (!j.t && SOLID[cur]) { if (y + 1 < H) goal[idx(x, y + 1, z)] = goal[idx(x, y + 1, z)] || list.length; continue; } if (SOLID[j.t]) continue; }
        for (let dy = -4; dy <= 2; dy++) if (inside(x + dx, y + dy, z + dz)) { const k = idx(x + dx, y + dy, z + dz); goal[k] = goal[k] || list.length; }
      }
    }
    if (!list.length) return false;
    let end = -1;
    const p = this.path(u, c => goal[c] && (end = c, true));
    if (!p) return false;
    u.job = list[goal[end] - 1]; u.job.by = u.id; u.path = p; u.act = 'job'; u.work = 0;
    return true;
  }
  hunt(e, dt) {
    e.moving = false; this.settle(e); e.wait -= dt; e.hit -= dt;
    let prey = null, d = 1e9;
    for (const c of this.colonists) { const q = Math.hypot(c.x - e.x, c.y - e.y, c.z - e.z); if (q < d) { d = q; prey = c; } }
    if (!prey) return;
    // no atraviesa paredes: solo pega si hay paso directo entre las dos celdas
    if (d < 1.6 && this.path(e, c => { const [x, , z] = xyz(c); return x === Math.floor(prey.x) && z === Math.floor(prey.z); }, 14)) {
      e.dir = Math.atan2(prey.x - e.x, prey.z - e.z); if (e.hit <= 0) { prey.hp -= 7; e.hit = 1.2; this.events.push(['hurt']); } return;
    }
    if (e.wait <= 0) {
      const g = idx(...this.cell(prey)); e.path = this.path(e, c => c === g) || [];
      e.wait = e.path.length ? 1.5 : 4;
      if (!e.path.length) { let s = 5 + this.rnd() * 30; e.path = this.path(e, () => --s < 0) || []; }
    }
    this.walk(e, dt, 1.5);
  }

  // ---------- guardar ----------
  save() {
    const s = a => { let r = ''; for (let i = 0; i < a.length; i += 8192) r += String.fromCharCode(...a.subarray(i, i + 8192)); return btoa(r); };
    return JSON.stringify({ v: 1, b: s(this.b), m: s(this.meta), res: this.res, time: this.time, god: this.god, nextId: this.nextId,
      jobs: [...this.jobs.values()].map(j => [j.i, j.t]),
      col: this.colonists.map(({ id, name, x, y, z, hp, hunger, energy, hue }) => ({ id, name, x, y, z, hp, hunger, energy, hue })) });
  }
  load(str) {
    const o = JSON.parse(str), d = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
    const b = d(o.b); if (o.v !== 1 || b.length !== N) throw new Error('partida incompatible');
    this.b = b; this.meta = d(o.m); this.res = o.res; this.time = o.time; this.god = o.god; this.nextId = o.nextId;
    for (const [i, t] of o.jobs) this.jobs.set(i, { i, t, by: 0 });
    this.colonists = o.col.map(c => ({ ...c, path: [], act: 'idle', work: 0, wait: 0, job: null, dir: 0 }));
    this.say('Partida recuperada. ¡Bienvenido de nuevo!');
  }
}
