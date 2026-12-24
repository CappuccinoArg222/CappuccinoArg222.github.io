// Cuerpos rígidos hechos de vóxeles: chocan con el mundo por puntos de contacto y al frenar quedan como escombros.
import { idx, inside, RUBBLE, AIR, isGround } from './vox.js';
const GRAV = 62;
const rot = (q, v) => { const [x, y, z, w] = q, [a, b, c] = v, tx = 2 * (y * c - z * b), ty = 2 * (z * a - x * c), tz = 2 * (x * b - y * a); return [a + w * tx + y * tz - z * ty, b + w * ty + z * tx - x * tz, c + w * tz + x * ty - y * tx]; };
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
let nextId = 1;
export class Body {
  constructor(vox, kind = 'debris') {
    this.id = nextId++; this.kind = kind; const n = vox.length; let c = [0, 0, 0];
    for (const v of vox) { c[0] += v[0] + .5; c[1] += v[1] + .5; c[2] += v[2] + .5; } c = c.map(v => v / n);
    this.vox = vox; this.org = c; this.p = [...c]; this.q = [0, 0, 0, 1]; this.v = [0, 0, 0]; this.w = [0, 0, 0]; this.age = 0; this.rest = 0; this.held = false; this.n = n;
    const loc = vox.map(v => [v[0] + .5 - c[0], v[1] + .5 - c[1], v[2] + .5 - c[2]]); this.r = Math.max(1, ...loc.map(l => Math.hypot(...l)));
    this.inv = 1 / (this.r * this.r * .4 + .6); // inercia por unidad de masa, como esfera
    const pts = []; for (let k = 0; k < 18; k++) { const a = Math.acos(1 - 2 * (k + .5) / 18), b = 2.399963 * k, d = [Math.sin(a) * Math.cos(b), Math.cos(a), Math.sin(a) * Math.sin(b)]; let best = loc[0], bd = -1e9; for (const l of loc) { const q = l[0] * d[0] + l[1] * d[1] + l[2] * d[2]; if (q > bd) { bd = q; best = l; } } if (!pts.includes(best)) pts.push(best); }
    this.pts = pts;
  }
  kick(from, power) { this.sleep = false; this.rest = 0; const d = [this.p[0] - from[0], this.p[1] - from[1] + 1, this.p[2] - from[2]], l = Math.hypot(...d) || 1, s = power / Math.sqrt(1 + this.n / 40); for (let a = 0; a < 3; a++) { this.v[a] += d[a] / l * s; this.w[a] += (Math.random() - .5) * s * .25; } }
}
export class Physics {
  constructor(world) { this.world = world; this.bodies = []; this.onImpact = () => {}; this.onSettle = () => {}; }
  add(b) { this.bodies.push(b); const loose = this.bodies.filter(o => !o.held && o.kind === 'debris'); if (loose.length > 18) loose[0].age = 99; return b; }
  step(dt) { const n = Math.min(4, Math.ceil(dt / .012)); for (let k = 0; k < n; k++) for (const b of this.bodies) if (!b.held && !b.sleep) this.move(b, dt / n); for (const b of this.bodies) if (!b.held && !b.sleep) { b.age += dt; if (b.p[1] < -30) b.dead = true; else if (b.rest > .35 || (b.kind === 'debris' && b.age > 7)) { if (b.kind === 'debris') this.settle(b); else { b.sleep = true; b.v = [0, 0, 0]; b.w = [0, 0, 0]; } } } this.bodies = this.bodies.filter(b => !b.dead); }
  move(b, dt) {
    b.v[1] -= GRAV * dt; const g = this.world, sub = [0, 0, 0], subw = [0, 0, 0]; let hits = 0, hard = 0, up = 0;
    for (let a = 0; a < 3; a++) b.p[a] += b.v[a] * dt;
    const [x, y, z, w] = b.q, [i, j, k] = b.w.map(v => v * dt * .5), q = [x + i * w + j * z - k * y, y - i * z + j * w + k * x, z + i * y - j * x + k * w, w - i * x - j * y - k * z], l = Math.hypot(...q); b.q = q.map(v => v / l);
    for (const L of b.pts) {
      const r = rot(b.q, L), P = [b.p[0] + r[0], b.p[1] + r[1], b.p[2] + r[2]], X = Math.floor(P[0]), Y = Math.floor(P[1]), Z = Math.floor(P[2]);
      if (!inside(X, Y, Z) || !g.m[idx(X, Y, Z)]) continue;
      // normal: hacia donde hay aire
      let n = [0, 0, 0]; for (let a = 0; a < 3; a++) for (const s of [-1, 1]) { const o = [X, Y, Z]; o[a] += s; if (!g.get(...o)) n[a] += s; } const nl = Math.hypot(...n); n = nl ? n.map(v => v / nl) : [0, 1, 0];
      const vel = cross(b.w, r), rv = [b.v[0] + vel[0], b.v[1] + vel[1], b.v[2] + vel[2]], vn = rv[0] * n[0] + rv[1] * n[1] + rv[2] * n[2];
      hits++; up = Math.max(up, n[1] > .5 ? Y + 1 - P[1] : .15); hard = Math.max(hard, -vn);
      if (vn < 0) { const rn = cross(r, n), den = 1 + b.inv * (rn[0] ** 2 + rn[1] ** 2 + rn[2] ** 2), J = -vn * 1.22 / den; const t = rv.map((v, a) => v - vn * n[a]), f = t.map((v, a) => J * n[a] - v * Math.min(.35, .5 * J / (Math.hypot(...t) + .01)) / den); const tq = cross(r, f); for (let a = 0; a < 3; a++) { sub[a] += f[a]; subw[a] += tq[a] * b.inv; } }
    }
    if (hits) { for (let a = 0; a < 3; a++) { b.v[a] += sub[a] / hits; b.w[a] = (b.w[a] + subw[a] / hits) * .985; } b.p[1] += Math.min(.4, up * .5); if (hard > 14) this.onImpact(b, hard); if (Math.hypot(...b.v) < 5 && Math.hypot(...b.w) < 2.2) b.rest += dt; else b.rest = Math.max(0, b.rest - dt); }
  }
  wake(b) { b.sleep = false; b.rest = 0; }
  settle(b) {
    b.dead = true; const g = this.world, left = []; const keep = .45;
    if (b.p[1] > -20) for (const v of b.vox) {
      const r = rot(b.q, [v[0] + .5 - b.org[0], v[1] + .5 - b.org[1], v[2] + .5 - b.org[2]]), X = Math.floor(b.p[0] + r[0]), Z = Math.floor(b.p[2] + r[2]); let Y = Math.floor(b.p[1] + r[1]);
      if (!inside(X, 1, Z) || g.rnd() > keep) { left.push([b.p[0] + r[0], b.p[1] + r[1], b.p[2] + r[2], v[3]]); continue; }
      while (Y > 1 && !g.get(X, Y - 1, Z)) Y--; const under = g.get(X, Y - 1, Z);
      if (Y < g.ground(X, Z) + 3 && !g.get(X, Y, Z) && isGround(under)) g.set(X, Y, Z, RUBBLE); else left.push([b.p[0] + r[0], b.p[1] + r[1], b.p[2] + r[2], v[3]]);
    }
    this.onSettle(b, left);
  }
}
export { rot };
