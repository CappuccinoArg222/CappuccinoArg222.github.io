// Reglas del juego, sin gráficos: se prueba sola con `node super/test.mjs`.
import { LIC, PROD, BY, FURN, EXP, DEPO, size, ROLES, NAMES, UPG, EVENTS, GOALS, LAST, need, LOANS, layout, peso } from './data.js';
export const OPEN = 8 * 60, CLOSE = 21 * 60, DAY = 600; // minutos del reloj; DAY = segundos reales de una jornada
const C = .5, X0 = -8, Z0 = -22, NX = 64, NZ = 56, N = NX * NZ; // grilla de medio metro
export const DOOR = [3, 5], GATE = [-3.5, -2], DEPX = -5, MAXC = 34;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), cx = x => Math.floor((x - X0) / C), cz = z => Math.floor((z - Z0) / C), wx = i => X0 + (i % NX + .5) * C, wz = i => Z0 + (Math.floor(i / NX) + .5) * C;
export const rot = (f, x, z) => { const a = f.r * Math.PI / 2, c = Math.cos(a), s = Math.sin(a); return [f.x + x * c + z * s, f.z - x * s + z * c]; };
const dims = f => { const d = FURN[f.k]; return f.r % 2 ? [d.d, d.w] : [d.w, d.d]; };
export const snap = (k, r, x, z) => { const [w, d] = dims({ k, r }), s = (v, n) => (Math.round(v / C - n / 2) + n / 2) * C; return [s(x, w), s(z, d)]; };

export class Sim {
  constructor(save, rng = Math.random) {
    this.rng = rng; this.ev = []; this.cust = []; this.foes = []; this.raid = null; this.tick0 = 0;
    if (save) { this.S = JSON.parse(save); if (this.S.v !== 1 || !Array.isArray(this.S.furn)) throw Error('partida inválida'); this.S.boxes.forEach(b => { if (b.at !== 'f' && b.at !== 'r') this.floorBox(b); }); }
    else {
      this.S = { v: 1, id: 100, day: 1, t: OPEN, phase: 'pre', money: 35000, xp: 0, lvl: 1, rep: 50, lic: ['basico'], exp: 0, dep: 0, furn: [], boxes: [], price: {}, mk: {}, staff: [], upg: {}, loans: [], goals: [], st: {}, today: {}, hist: [], dirt: [], wall: 0, floor: 0, event: null, tut: 0, orders: [], truck: [], won: false };
      const S = this.S; for (const p of PROD) { S.mk[p.id] = 1; S.price[p.id] = this.market(p); }
      this.add('caja', 6.5, -2, 3); this.add('gondola', 1, -7.75, 0); this.add('gondola', 3, -7.75, 0); this.add('gondola', .25, -4, 1);
      ['fideos', 'arroz', 'yerba', 'aceite'].forEach(p => this.dropBox(p, BY[p].box)); this.newDay(true);
    }
    this.layoutChanged();
  }
  save() { return JSON.stringify(this.S, (k, v) => k[0] === '_' ? undefined : v); }
  emit(k, d) { this.ev.push([k, d]); }
  stat(k, n = 1) { this.S.st[k] = (this.S.st[k] || 0) + n; this.S.today[k] = (this.S.today[k] || 0) + n; }
  get dim() { return size(this.S.exp); }
  get ambience() { return Math.min(60, this.S.furn.reduce((a, f) => a + (FURN[f.k].deco || 0), 0)); }
  get products() { return PROD.filter(p => this.S.lic.includes(p.lic)); }
  upg(k) { return this.S.upg[k] || 0; }

  // ---------- precios ----------
  market(p) { return Math.round(p.cost * 1.72 * (.5 + .5 * this.S.mk[p.id]) / 5) * 5; }
  cost(p) { return Math.round(p.cost * this.S.mk[p.id] * (this.S.event?.cost || 1) * (1 - .02 * this.upg('mayorista'))); }
  want(p) { return 1 / (1 + Math.exp((this.S.price[p.id] / this.market(p) - 1.26) * 15)); } // probabilidad de aceptar el precio
  setPrice(id, v) { this.S.price[id] = clamp(Math.round(v / 5) * 5, 5, 999995); this.emit('tags'); }

  // ---------- grilla y caminos ----------
  region(i) { const x = wx(i), z = wz(i), { W, D } = this.dim; if (z > .5 && z < 3.6) return 3; if (z > 0 && z < .5) return 3; if (z < 0 && z > -D && x > 0 && x < W) return 1; const dd = this.S.dep && DEPO[this.S.dep - 1].d; return dd && x < 0 && x > DEPX && z < 0 && z > -dd ? 2 : 0; }
  layoutChanged() {
    this.R = new Uint8Array(N); this.B = new Uint8Array(N); this.F = new Map(); for (let i = 0; i < N; i++) this.R[i] = this.region(i);
    for (const f of this.S.furn) for (const i of this.cells(f)) this.B[i] = 1; this.S.furn.forEach(f => { f._stand = null; }); this.emit('layout');
  }
  cells(f) { const [w, d] = dims(f), a = Math.round((f.x - X0) / C - w / 2), b = Math.round((f.z - Z0) / C - d / 2), o = []; for (let i = 0; i < w; i++) for (let j = 0; j < d; j++) o.push((b + j) * NX + a + i); return o; }
  walk(x, z) { const i = cz(z) * NX + cx(x); return this.R[i] > 0 && !this.B[i]; }
  link(a, b) { // se puede pasar entre dos celdas vecinas: paredes finas con puertas
    const p = this.R[a], q = this.R[b]; if (!p || !q || this.B[a] || this.B[b]) return false; if (p === q) return true; const s = p + q;
    if (s === 4 && p !== 2) return wx(a) > DOOR[0] && wx(a) < DOOR[1] && wx(b) === wx(a); if (s === 3) return wz(a) > GATE[0] && wz(a) < GATE[1] && wz(b) === wz(a); return false; }
  field(t) { // distancias desde todas las celdas hasta t
    let f = this.F.get(t); if (f) return f; f = new Uint16Array(N).fill(65535); f[t] = 0; let q = [[t]]; 
    for (let d = 0; d < q.length; d++) for (const i of q[d] || []) { if (f[i] !== d) continue;
      for (const [dx, dz, w] of DIRS) { const x = i % NX + dx, z = Math.floor(i / NX) + dz; if (x < 0 || z < 0 || x >= NX || z >= NZ) continue; const j = z * NX + x; if (f[j] <= d + w) continue;
        if (dx && dz ? !(this.R[i] === this.R[j] && this.link(i, i + dx) && this.link(i, i + dz * NX) && this.link(i + dx, j)) : !this.link(i, j)) continue; f[j] = d + w; (q[d + w] ||= []).push(j); } }
    this.F.set(t, f); return f; }
  go(a, x, z, sp, dt, tol = .06) { // avanza a hacia (x,z); true al llegar
    const dx0 = x - a.x, dz0 = z - a.z, L = Math.hypot(dx0, dz0); a.mov = L > tol; if (L < tol) return true;
    let i = cz(a.z) * NX + cx(a.x), t = cz(z) * NX + cx(x), dx = dx0, dz = dz0;
    if (i !== t && L > .75) { const f = this.field(t); if (f[i] === 65535) { let best = 65535; for (const [ex, ez] of DIRS) { const j = i + ex + ez * NX; if (f[j] < best) { best = f[j]; dx = wx(j) - a.x; dz = wz(j) - a.z; } } if (best === 65535) { a.x = x; a.z = z; return true; } } // encerrado por un mueble recién movido: aparece en destino
      else { let best = f[i], bj = i, be = 1e9; for (const [ex, ez, w] of DIRS) { const j = i + ex + ez * NX; if (f[j] >= f[i]) continue; if (ex && ez ? !(this.link(i, i + ex) && this.link(i, i + ez * NX)) : !this.link(i, j)) continue; const v = f[j] + w, e = Math.hypot(wx(j) - x, wz(j) - z); if (v < best + .1 || (v === best && e < be)) { best = v; bj = j; be = e; } } dx = wx(bj) - a.x; dz = wz(bj) - a.z; } }
    const l = Math.hypot(dx, dz) || 1, s = Math.min(sp * dt, l); a.x += dx / l * s; a.z += dz / l * s; a.ang = Math.atan2(dx, dz); return false; }
  reach(x, z) { return this.R[cz(z) * NX + cx(x)] && this.field(DOORCELL)[cz(z) * NX + cx(x)] < 65535; }
  stand(f, k) { // punto libre frente a un espacio
    f._stand ||= {}; if (f._stand[k] !== undefined) return f._stand[k]; const d = FURN[f.k], s = d.slots?.[k] || { x: 0, f: 1 }, sg = s.f || 1; let r = null;
    for (const [ox, oz] of [[0, .3], [.5, .3], [-.5, .3], [0, .6]]) { const [x, z] = rot(f, clamp(s.x + ox, -d.w / 4 + .2, d.w / 4 - .2), sg * (d.d * C / 2 + oz)); if (this.walk(x, z) && this.reach(x, z)) { r = [x, z, f.x + 0, f.z + 0]; break; } }
    return f._stand[k] = r; }

  // ---------- muebles ----------
  add(k, x, z, r) { const d = FURN[k], f = { id: this.S.id++, k, x, z, r }; if (d.slots) f.slots = d.slots.map(() => ({ p: null, n: 0 })); this.S.furn.push(f); return f; }
  canPlace(k, x, z, r, self) {
    const f = { k, x, z, r }, cs = this.cells(f), reg = FURN[k].slots || FURN[k].reg || FURN[k].online; for (const i of cs) { if (this.R[i] !== 1 && (reg || this.R[i] !== 2)) return 'Fuera del local'; if (this.B[i] && !(self && this.cells(self).includes(i))) return 'Lugar ocupado'; const X = wx(i), Z = wz(i); if (Z > -1.1 && X > DOOR[0] - .1 && X < DOOR[1] + .1) return 'Tapa la entrada'; if (this.S.dep && X < 1 && Z > GATE[0] - .1 && Z < GATE[1] + .1 && X > -1) return 'Tapa el depósito'; }
    const oB = this.B, oF = this.F; this.B = oB.slice(); this.F = new Map(); if (self) for (const i of this.cells(self)) this.B[i] = 0; for (const i of cs) this.B[i] = 1; let bad = null;
    const free = (g, a, b) => { const [X, Z] = rot(g, a, b); return this.walk(X, Z) && this.reach(X, Z); };
    for (const g of [...this.S.furn.filter(g => g !== self), f]) { const d = FURN[g.k]; if (d.deco) continue; const h = d.d * C / 2 + .25, xs = d.w > 2 ? [-.75, -.25, .25, .75] : [-.25, .25], fr = s => xs.some(a => free(g, a, s * h)); if (!fr(1) || ((g.k === 'doble' || (d.reg && !d.auto)) && !fr(-1))) { bad = g === f ? 'Necesita espacio libre al frente' : 'Bloquea a otro mueble'; break; } }
    this.B = oB; this.F = oF; return bad; }
  buyFurn(k, x, z, r) { const d = FURN[k]; if (this.S.lvl < d.lvl || this.S.money < d.cost || this.canPlace(k, x, z, r)) return null; this.pay(d.cost, 'muebles'); const f = this.add(k, x, z, r); this.layoutChanged(); this.emit('cash'); return f; }
  moveFurn(f, x, z, r) { if (this.canPlace(f.k, x, z, r, f)) return false; Object.assign(f, { x, z, r }); this.layoutChanged(); return true; }
  busy(f) { return this.cust.some(c => c.f === f || c.reg === f) || f.slots?.some(s => s.n) || this.S.boxes.some(b => b.at === 'r' && b.f === f.id); }
  sellFurn(f) { if (this.busy(f)) return 'Vacialo antes de venderlo'; if (FURN[f.k].reg && this.regs.length < 2) return 'Necesitás al menos una caja'; this.S.furn.splice(this.S.furn.indexOf(f), 1); this.earn(Math.round(FURN[f.k].cost * .5), 0); this.S.staff.forEach(s => { if (s.f === f.id) s.f = null; }); this.layoutChanged(); return null; }
  get regs() { return this.S.furn.filter(f => FURN[f.k].reg); }

  // ---------- dinero y nivel ----------
  pay(c, k) { this.S.money -= c; this.S.today['g_' + k] = (this.S.today['g_' + k] || 0) + c; }
  earn(c, rev = 1) { this.S.money += c; if (rev) { this.S.st.rev = (this.S.st.rev || 0) + c; this.S.today.rev = (this.S.today.rev || 0) + c; } }
  gain(x) { const S = this.S; S.xp += x; while (S.xp >= need(S.lvl)) { S.xp -= need(S.lvl); S.lvl++; this.emit('level', S.lvl); } if (S.lvl >= LAST && S.lic.length === LIC.length && S.exp === EXP.length && !S.won) { S.won = true; this.emit('win'); } }
  happy(d) { this.S.rep = clamp(this.S.rep + d, 0, 100); }
  goalVal(k) { const S = this.S; return k === 'revK' ? Math.floor((S.st.rev || 0) / 100) : k === 'lic' ? S.lic.length : k === 'furn' ? S.furn.length : k === 'staff' ? S.staff.length : k === 'exp' ? S.exp : k === 'days' ? S.day - 1 : S.st[k] || 0; }
  checkGoals() { GOALS.forEach(([t, k, g, r], i) => { if (!this.S.goals.includes(i) && this.goalVal(k) >= g) { this.S.goals.push(i); this.S.money += r * 100; this.emit('goal', { t, r }); } }); }

  // ---------- compras ----------
  buyLic(id) { const l = LIC.find(l => l.id === id), S = this.S; if (S.lic.includes(id) || S.lvl < l.lvl || S.money < l.cost) return false; this.pay(l.cost, 'licencias'); S.lic.push(id); this.gain(20 + l.lvl * 8); this.emit('lic', l); return true; }
  expand() { const S = this.S, e = EXP[S.exp]; if (!e || S.lvl < e.lvl || S.money < e.cost) return false; this.pay(e.cost, 'local'); S.exp++; this.layoutChanged(); this.emit('build'); this.gain(30); return true; }
  expandDepo() { const S = this.S, e = DEPO[S.dep]; if (!e || S.lvl < e.lvl || S.money < e.cost) return false;
    if (!S.dep) for (const f of [...S.furn]) if (this.cells(f).some(i => wx(i) < 1 && wz(i) > GATE[0] && wz(i) < GATE[1])) { this.emit('msg', 'Corré el mueble que tapa la pared del depósito (izquierda)'); return false; }
    this.pay(e.cost, 'local'); S.dep++; this.layoutChanged(); this.emit('build'); return true; }
  buyUpg(k) { const u = UPG[k], n = this.upg(k), c = this.upgCost(k); if (n >= u.max || this.S.lvl < u.lvl + n * 3 || this.S.money < c) return false; this.pay(c, 'mejoras'); this.S.upg[k] = n + 1; this.emit('cash'); return true; }
  upgCost(k) { return Math.round(UPG[k].cost * 2.1 ** this.upg(k) / 1000) * 1000; }
  hire(role) { const r = ROLES[role], S = this.S; if (S.lvl < r.lvl || S.money < r.hire || S.staff.filter(s => s.role === role).length >= r.max) return false; this.pay(r.hire, 'personal'); const s = { id: S.id++, role, name: NAMES[Math.floor(this.rng() * NAMES.length)], lvl: 1, x: 4, z: 1.5, seed: Math.floor(this.rng() * 1e6) }; S.staff.push(s); this.emit('hire', s); return true; }
  train(s) { const c = this.trainCost(s); if (s.lvl >= 5 || this.S.money < c) return false; this.pay(c, 'personal'); s.lvl++; this.emit('cash'); return true; }
  trainCost(s) { return Math.round(ROLES[s.role].hire * .7 * s.lvl); }
  wage(s) { return Math.round(ROLES[s.role].wage * (1 + .25 * (s.lvl - 1))); }
  fire(s) { this.release(s); this.S.staff.splice(this.S.staff.indexOf(s), 1); }
  loan(i) { const S = this.S, l = LOANS[i]; if (S.lvl < l.lvl || S.loans.some(x => x.i === i)) return false; S.loans.push({ i, left: 10, q: Math.round(l.amt * 1.15 / 10) }); S.money += l.amt; this.emit('cash'); return true; }
  cartCost(cart) { return Object.entries(cart).reduce((a, [id, n]) => a + this.cost(BY[id]) * BY[id].box * n, 0); }
  order(cart) { const c = this.cartCost(cart), n = Object.values(cart).reduce((a, b) => a + b, 0); if (!n || this.S.money < c) return false; if (Object.keys(cart).some(id => !this.S.lic.includes(BY[id].lic))) return false; this.pay(c, 'mercadería'); this.S.truck.push({ t: 14, cart: { ...cart } }); this.emit('truck'); return true; }

  // ---------- cajas de mercadería: at = f piso, r estantería, h mano del jugador, s empleado ----------
  dropBox(p, n) { const b = { id: this.S.id++, p, n, at: 'f' }; this.S.boxes.push(b); this.floorBox(b); return b; }
  floorBox(b) { b.at = 'f'; delete b.f; for (let y = 0; y < 5; y++) for (let k = 0; k < 24; k++) { const x = 6.3 + (k % 8) * .6, z = .75 + Math.floor(k / 8) * .5; if (!this.S.boxes.some(o => o !== b && o.at === 'f' && Math.abs(o.x - x) < .3 && Math.abs(o.z - z) < .3 && Math.abs(o.y - y * .32) < .1)) { Object.assign(b, { x, z, y: y * .32, r: 0 }); return; } } Object.assign(b, { x: 6, z: 2.5, y: 0, r: 0 }); }
  settle() { for (const b of this.S.boxes) if (b.at === 'f' && b.y > 0 && !this.S.boxes.some(o => o !== b && o.at === 'f' && Math.abs(o.x - b.x) < .4 && Math.abs(o.z - b.z) < .35 && Math.abs(o.y - (b.y - .32)) < .1)) b.y = Math.max(0, +(b.y - .32).toFixed(2)); }
  rackFree(f) { for (let i = 0; i < FURN[f.k].rack; i++) if (!this.S.boxes.some(b => b.at === 'r' && b.f === f.id && b.i === i)) return i; return -1; }
  putRack(b, f, i = this.rackFree(f)) { if (i < 0 || !FURN[f.k].rack) return false; b.at = 'r'; b.f = f.id; b.i = i; this.emit('boxes'); return true; }
  putFloor(b, x, z, on) { if (on) { x = on.x; z = on.z; let y = on.y; for (const o of this.S.boxes) if (o !== b && o.at === 'f' && Math.abs(o.x - x) < .4 && Math.abs(o.z - z) < .35) y = Math.max(y, o.y); if (y > 1.2) return false; b.y = y + .32; } else { if (!this.walk(x, z)) return false; b.y = 0; } b.at = 'f'; b.x = x; b.z = z; b.r ||= 0; delete b.f; this.emit('boxes'); return true; }
  take(b, who = 'h') { b.at = who; delete b.f; this.settle(); this.emit('boxes'); }
  empty(b) { if (b.n > 0) return false; this.S.boxes.splice(this.S.boxes.indexOf(b), 1); this.emit('recycle', b); return true; }
  cap(f, k, p) { return layout(p, FURN[f.k].slots[k]).cap; }
  fits(f, k, id) { const p = BY[id], s = f.slots?.[k]; if (!s) return 'Eso no va acá'; if (FURN[f.k].keep !== p.keep) return `${p.name} va en: ${{ seco: 'góndola', frio: 'heladera', congelado: 'freezer', fresco: 'exhibidor de frescos' }[p.keep]}`; if (s.n && s.p !== id) return 'Ese espacio tiene otro producto'; if (s.n >= this.cap(f, k, p) && s.p === id) return 'Espacio lleno'; return null; }
  put(f, k, id) { if (this.fits(f, k, id)) return false; const s = f.slots[k], nw = s.p !== id; s.p = id; s.n++; this.emit(nw ? 'tags' : 'items', { f, k }); return true; }
  pull(f, k) { const s = f.slots?.[k]; if (!s?.n) return null; s.n--; this.emit('items', { f, k }); return s.p; }
  stockOf(id) { let n = 0; for (const f of this.S.furn) for (const s of f.slots || []) if (s.p === id) n += s.n; return n; }
  boxedOf(id) { return this.S.boxes.reduce((a, b) => a + (b.p === id ? b.n : 0), 0) + this.S.truck.reduce((a, t) => a + (t.cart[id] || 0) * BY[id].box, 0); }

  // ---------- jornada ----------
  open() { if (this.S.phase !== 'pre') return false; this.S.phase = 'open'; this.spawnT = 2; this.emit('open'); return true; }
  newDay(first) {
    const S = this.S; S.t = OPEN; S.phase = 'pre'; S.today = {}; this.cust = []; this.foes = []; this.raid = null; const boss = S.day % 10 === 0 && S.lvl >= 8; S.raidAt = !first && S.lvl >= 5 && (boss || this.rng() < .34) ? OPEN + 120 + Math.floor(this.rng() * 480) : 0; S.raidBoss = boss;
    if (!first) for (const p of PROD) { S.mk[p.id] = clamp(S.mk[p.id] + (this.rng() - .5) * .16 + (1 - S.mk[p.id]) * .12, .78, 1.28); }
    const es = EVENTS.filter(e => e.lvl <= S.lvl); S.event = es.length && this.rng() < .42 ? es[Math.floor(this.rng() * es.length)] : null;
    S.orders = []; if (S.furn.some(f => FURN[f.k].online)) { const n = 1 + Math.floor(this.rng() * (1 + S.lvl / 14)); for (let i = 0; i < n; i++) this.newOrder(); }
    this.emit('day'); }
  newOrder() { const S = this.S, ps = this.products, o = { id: S.id++, name: NAMES[Math.floor(this.rng() * NAMES.length)], items: [] }, n = 2 + Math.floor(this.rng() * Math.min(5, 1 + S.lvl / 9)); for (let i = 0; i < n; i++) { const p = ps[Math.floor(this.rng() * ps.length)]; if (!o.items.some(q => q.p === p.id)) o.items.push({ p: p.id, n: 1 + Math.floor(this.rng() * 4), d: 0 }); } o.pay = Math.round(o.items.reduce((a, q) => a + q.n * this.market(BY[q.p]), 0) * 1.4 + 500); S.orders.push(o); }
  fillOrder(id) { for (const o of this.S.orders) for (const q of o.items) if (q.p === id && q.d < q.n) { q.d++; if (o.items.every(q => q.d >= q.n)) { this.S.orders.splice(this.S.orders.indexOf(o), 1); this.earn(o.pay); this.stat('online'); this.gain(20 + Math.round(o.pay / 200)); this.happy(1); this.emit('online', o); } else this.emit('orderstep'); return true; } return false; }
  bills() { const S = this.S, { W, D } = this.dim, pw = S.furn.reduce((a, f) => a + (FURN[f.k].power || 0), 0) * (1 - .12 * this.upg('energia')) * (1 - Math.max(0, ...S.furn.map(f => FURN[f.k].saves || 0))); return { alquiler: Math.round(W * D * 22 + (S.dep ? DEPO[S.dep - 1].d * 5 * 18 : 0)), luz: Math.round(400 + pw), sueldos: S.staff.reduce((a, s) => a + this.wage(s), 0), cuotas: S.loans.reduce((a, l) => a + l.q, 0) }; }
  endDay() {
    const S = this.S; if (S.phase !== 'closed') return null; const b = this.bills(), t = S.today; for (const k in b) this.pay(b[k], k); S.loans = S.loans.filter(l => --l.left > 0); for (const o of S.orders) this.happy(-1);
    const cogs = t.cogs || 0, exp = Object.values(b).reduce((a, c) => a + c, 0), r = { day: S.day, rev: t.rev || 0, cogs, exp, net: (t.rev || 0) - cogs - exp, cust: t.cust || 0, units: t.units || 0, lost: t.lost || 0, pricey: t.pricey || 0, missing: t.missing || 0, bills: b, rep: Math.round(S.rep) };
    if (S.money < (r.net < 0 ? 0 : -1e9) || (S.money < 4000 && !S.boxes.length && !S.furn.some(f => f.slots?.some(q => q.n)))) { r.help = true; S.money = 30000; this.happy(-8); [...S.staff].filter((s, i) => i % 2 && this.wage(s)).forEach(s => this.fire(s)); } // red de seguridad: una mala racha cuesta empleados y fama, pero siempre hay salida
    S.hist.push(r); if (S.hist.length > 30) S.hist.shift(); S.day++; this.newDay(); this.checkGoals(); return r; }

  // ---------- clientes ----------
  rate() { const S = this.S, h = (S.t - OPEN) / (CLOSE - OPEN), curve = .65 + .75 * Math.exp(-(((h - .32) / .13) ** 2)) + .9 * Math.exp(-(((h - .8) / .14) ** 2)); let v = new Set(); for (const f of S.furn) for (const s of f.slots || []) if (s.n) v.add(s.p); return (24 + S.lvl * 2.1 + v.size * .6) * (.45 + S.rep / 95) * (1 + .06 * this.upg('publicidad')) * (S.event?.all || 1) * (1 + this.ambience / 400) * curve / DAY; }
  spawn() {
    const S = this.S, r = this.rng, ps = this.products, w = ps.map(p => (S.event?.m[p.lic] || 1) * (p.keep === 'fresco' ? 1.3 : 1) / (1 + p.cost / 900)), tw = w.reduce((a, b) => a + b, 0), list = [], n = 1 + Math.floor(r() * Math.min(7.5, 2.7 + S.lvl / 9) * (1 + .06 * this.upg('fidelidad')));
    for (let i = 0; i < n; i++) { let q = r() * tw, j = 0; while (j < ps.length - 1 && (q -= w[j]) > 0) j++; const p = ps[j]; if (!list.some(l => l.p === p.id)) list.push({ p: p.id, n: 1 + Math.floor(r() * r() * (p.cost < 60 ? 6 : 3.8 + S.lvl / 40)) }); }
    const left = r() < .5, thief = S.lvl >= 9 && r() < .035 * (1 - .15 * this.upg('alarma'));
    const c = { id: S.id++, seed: Math.floor(r() * 1e6), x: left ? -7 : 21, z: 1.6 + r() * 1.6, ang: 0, st: 'in', list, cart: [], w: 0, sp: 1.05 + r() * .4, thief, mood: 0 }; this.cust.push(c); return c; }
  say(c, t) { c.say = t; c.sayT = 3.5; }
  find(id, c) { let best = null, bd = 1e9; for (const f of this.S.furn) if (f.slots) f.slots.forEach((s, k) => { if (s.p !== id || s.n < 1) return; const p = this.stand(f, k); if (!p) return; const d = Math.hypot(p[0] - c.x, p[1] - c.z) + this.rng() * 2; if (d < bd) { bd = d; best = { f, k, p }; } }); return best; }
  stepCust(c, dt) {
    if (c.sayT) { c.sayT -= dt; if (c.sayT <= 0) { c.say = null; c.sayT = 0; } } const S = this.S; c.fear = !!this.raid && this.foes.some(f => f.z < 1.5) && c.st !== 'out' && c.st !== 'flee' && c.z < 0; if (c.fear) { c.mov = false; return; }
    switch (c.st) {
      case 'in': if (this.go(c, 4 + (c.seed % 10 - 4.5) * .08, -.7, c.sp, dt, .45)) { c.st = 'next'; this.emit('chime'); } break;
      case 'next': {
        const q = c.list[0]; if (!q) { if (c.thief && c.cart.length) { c.st = 'flee'; this.say(c, '...'); break; } if (!c.cart.length) { c.st = 'out'; if (!c.mood) this.happy(.02); break; } c.st = 'queue'; c.reg = null; c.w = 0; break; }
        const h = this.find(q.p, c); if (!h) { this.say(c, `No hay ${BY[q.p].name.toLowerCase()}`); this.stat('missing'); this.happy(-.1); c.mood--; c.list.shift(); break; }
        c.f = h.f; c.k = h.k; c.to = h.p; c.st = 'goto'; break; }
      case 'goto': if (!S.furn.includes(c.f) || c.f.slots[c.k].p !== c.list[0].p || !c.f.slots[c.k].n) { c.f = null; c.st = 'next'; break; } c.to = this.stand(c.f, c.k); if (!c.to) { c.f = null; c.st = 'next'; break; } if (this.go(c, c.to[0], c.to[1], c.sp, dt, .22)) { c.st = 'pick'; c.w = .7 + this.rng() * .8; const [a, b] = rot(c.f, FURN[c.f.k].slots[c.k].x, 0); c.ang = Math.atan2(a - c.x, b - c.z); } break;
      case 'pick': if ((c.w -= dt) > 0) break; { const q = c.list[0], p = BY[q.p], s = c.f.slots[c.k];
        if (!c.took && !c.thief && this.rng() > this.want(p)) { this.say(c, `${p.name}: ¡qué caro!`); this.stat('pricey'); this.happy(-.06); c.mood--; c.list.shift(); c.f = null; c.st = 'next'; break; }
        if (s.p === q.p && s.n > 0) { s.n--; this.emit('items', { f: c.f, k: c.k }); const e = c.cart.find(e => e.p === q.p); e ? e.n++ : c.cart.push({ p: q.p, n: 1, price: S.price[q.p] }); c.took = true; if (S.price[q.p] < this.market(p) * .96) this.happy(.03); q.n--; } else q.n = 0;
        if (q.n > 0) c.w = .35; else { c.took = false; c.list.shift(); c.f = null; c.st = 'next'; } } break;
      case 'queue': {
        const rs = this.regs; if (!c.reg) { let b = 1e9; for (const r of rs) { const L = (r._q || []).length + (FURN[r.k].auto || r._man || r._me ? 0 : 6); if (L < b) { b = L; c.reg = r; } } if (!c.reg) break; (c.reg._q ||= []).push(c); }
        const r = c.reg; if (!S.furn.includes(r)) { c.reg = null; break; } const i = r._q.indexOf(c), au = FURN[r.k].auto; let [x, z] = rot(r, (au ? 0 : .35) - i * .62, (au ? .8 : .8)); if (!this.walk(x, z) || !this.link(cz(z) * NX + cx(x), cz(z) * NX + cx(x))) { const j = Math.min(i, 2); [x, z] = rot(r, (au ? 0 : .35) - j * .5, .8 + (i - j) * .12); if (!this.walk(x, z)) { x = c.x; z = c.z; } }
        const at = this.go(c, x, z, c.sp, dt); if (at) { const [a, b] = i ? rot(r, .35 - (i - 1) * .62, .8) : [r.x, r.z]; c.ang = Math.atan2(a - c.x, b - c.z); }
        c.w += dt; const lim = 100 * (1 + .12 * this.upg('comodidad') + this.ambience / 200); if (c.w > lim * .6 && !c.warn) { c.warn = 1; this.say(c, '¡Cuánta demora!'); this.happy(-.15); }
        if (c.w > lim && i > 0) { this.say(c, '¡Me voy!'); this.stat('lost'); this.happy(-.7); r._q.splice(i, 1); this.restock(c.cart); c.cart = []; c.reg = null; c.st = 'out'; break; }
        if (at && i === 0 && !r._c) { r._c = c; c.w = 0; r._items = c.cart.flatMap(e => Array.from({ length: e.n }, () => ({ p: e.p, price: e.price, ok: false }))); r._phase = 'scan'; r._t = 0; c.st = 'pay'; this.emit('belt', r); } break; }
      case 'pay': c.w += dt; if (c.w > 120 && !c.warn) { c.warn = 1; this.say(c, '¿Me cobrás?'); this.happy(-.2); } break;
      case 'out': case 'flee': if (c.st === 'flee' && !c.alarm && c.z > -1.2) { c.alarm = true; this.emit('thief', c); } if (this.go(c, c.seed % 2 ? -7.4 : 22, 2 + c.seed % 3 * .4, c.st === 'flee' ? (c.alarm ? 1.5 : 1.7) : c.sp, dt, .5)) c.gone = true; if (c.gone && c.st === 'flee') { this.stat('stolen', c.cart.reduce((a, e) => a + e.n * BY[e.p].cost, 0)); this.emit('stolen'); } break;
    }
    if (c.mov && c.z < 0 && c.x > .3 && this.rng() < dt * .0022 && S.dirt.length < 12) { S.dirt.push({ id: S.id++, x: c.x, z: c.z, s: 1, k: c.seed % 3 }); this.emit('dirt'); } }
  restock(cart) { for (const e of cart) for (const f of this.S.furn) f.slots?.forEach((s, k) => { while (e.n > 0 && s.p === e.p && s.n < this.cap(f, k, BY[e.p])) { s.n++; e.n--; } }); this.emit('items'); }
  catchThief(c) { if (c.st !== 'flee') return false; this.restock(c.cart); c.cart = []; c.st = 'out'; this.say(c, '¡Perdón!'); this.stat('caught'); this.gain(25); this.happy(.6); this.emit('caught'); return true; }
  cleanDirt(d, a) { d.s -= a; if (d.s > 0) return false; const i = this.S.dirt.indexOf(d); if (i >= 0) this.S.dirt.splice(i, 1); this.stat('clean'); this.gain(4); this.emit('clean'); return true; }

  // ---------- asaltos y bichos ----------
  startRaid() { const S = this.S, n = Math.min(12, 2 + Math.floor(S.lvl / 5)); S.raidAt = 0; this.raid = { wait: 9, left: n, n, boss: S.raidBoss, lost: 0 }; S.raidBoss = false; this.emit('raid', this.raid); }
  addFoe(kind) { const S = this.S, l = this.rng() < .5, bug = kind === 'bug', { W, D } = this.dim, p = bug ? this.near(1 + this.rng() * (W - 2), -2 - this.rng() * (D - 3)) : [l ? -7 : 21, 1.6 + this.rng() * 1.4], hp = bug ? 1 : kind === 'boss' ? 14 + Math.floor(S.lvl / 2) : 2 + Math.floor(S.lvl / 14); const f = { id: S.id++, seed: Math.floor(this.rng() * 1e6), kind, x: p[0], z: p[1], ang: 0, hp, max: hp, st: 'come', loot: [], t: 0 }; this.foes.push(f); return f; }
  hit(f, dmg = 1, by) { if (f.st === 'down' || f.gone) return false; f.hp -= dmg; f.hurt = .35; this.emit('hit', f); if (f.hp > 0) return true; f.st = 'down'; f.t = 1.6; this.restock(f.loot); f.loot = []; const S = this.S, bug = f.kind === 'bug'; this.stat(bug ? 'bugs' : 'caught'); this.gain(bug ? 3 : f.kind === 'boss' ? 120 + S.lvl * 4 : 14); if (!bug) this.earn(f.kind === 'boss' ? 12000 + S.lvl * 900 : 400 + S.lvl * 40, 0); this.emit('down', f); return true; }
  stepFoe(f, dt) { const S = this.S; f.t -= dt; if (f.hurt > 0) f.hurt -= dt; if (f.st === 'down') { if (f.t <= 0) f.gone = true; return; }
    if (f.kind === 'bug') { if (!f.to || this.go(f, f.to[0], f.to[1], 1.5, dt, .1)) { f.to = this.near(1 + this.rng() * (this.dim.W - 2), -1 - this.rng() * (this.dim.D - 2)); } this.happy(-dt * .003); return; }
    const boss = f.kind === 'boss', v = (boss ? .75 : 1.5) * (f.hurt > 0 ? .3 : 1);
    if (f.st === 'come') { if (this.go(f, 4 + (f.seed % 10 - 4.5) * .08, -.8, v, dt, .45)) { f.st = 'loot'; f.t = 2.5; } }
    else if (f.st === 'loot') { if (boss) { const r = this.regs[0], [x, z] = rot(r, .35, .9), p = this.near(x, z); if (!this.go(f, p[0], p[1], v, dt, .3)) { f.t = 3; return; } if (f.t <= 0) { const c = Math.round(Math.max(0, S.money) * .06); this.pay(c, 'asaltos'); this.raid && (this.raid.lost += c); f.st = 'run'; this.emit('robbed', c); } return; }
      if (!f.f || !S.furn.includes(f.f)) { const o = []; for (const g of S.furn) g.slots?.forEach((s, k) => { if (s.n && this.stand(g, k)) o.push([g, k]); }); if (!o.length) { f.st = 'run'; return; } [f.f, f.k] = o[Math.floor(this.rng() * o.length)]; }
      const p = this.stand(f.f, f.k), s = f.f.slots[f.k]; if (!p) { f.f = null; return; } if (!this.go(f, p[0], p[1], v, dt, .25)) { f.t = 2; return; } f.ang = Math.atan2(f.f.x - f.x, f.f.z - f.z); f.work = true; if (f.t <= 0) { const n = Math.min(6, s.n); if (n) { s.n -= n; f.loot.push({ p: s.p, n }); this.emit('items'); } f.st = 'run'; f.work = false; } }
    else if (this.go(f, f.seed % 2 ? -7.4 : 22, 2, v * 1.15, dt, .5)) { f.gone = true; for (const l of f.loot) { const c = l.n * BY[l.p].cost; if (this.raid) this.raid.lost += c; this.stat('stolen', c); } } }
  stepFoes(dt) { const S = this.S, R = this.raid; if (!R && S.phase === 'open') { if (S.raidAt && S.t >= S.raidAt) this.startRaid(); else if (S.lvl >= 3 && this.foes.length < 5 && this.rng() < dt * .004 * (1 + S.dirt.length)) this.addFoe('bug'); }
    if (R && (R.wait -= dt) <= 0 && R.left > 0) { R.wait = 1.6; R.left--; this.addFoe(R.boss && R.left === 0 ? 'boss' : 'raider'); }
    for (const f of this.foes) this.stepFoe(f, dt); this.foes = this.foes.filter(f => !f.gone); const T = this.foes.filter(f => f.st !== 'down'); 
    if (R) for (const g of S.furn) { const d = FURN[g.k]; if (!d.turret) continue; const o = T.find(f => f.kind !== 'bug' && f.st !== 'down' && Math.hypot(f.x - g.x, f.z - g.z) < d.turret); g._aim = o ? Math.atan2(o.x - g.x, o.z - g.z) : null; g._cd = (g._cd || 0) - dt; if (o && g._cd <= 0) { g._cd = 1.5; this.emit('shot', { a: [g.x, 1.15, g.z], b: [o.x, 1.1, o.z] }); this.hit(o, 1); } }
    if (R && !R.left && !this.foes.some(f => f.kind !== 'bug')) { this.raid = null; const won = !R.lost; if (won) { this.stat('raids'); this.happy(3); this.gain(30 + S.lvl * 4); } else this.happy(-1.5); this.emit('raidend', { won, lost: R.lost }); this.checkGoals(); } }

  // ---------- caja registradora ----------
  scan(r, i, by) { const it = r._items?.[i]; if (r._phase !== 'scan' || !it || it.ok) return false; it.ok = true; if (by === 'yo') this.stat('scanned'); this.emit('beep', r); if (r._items.every(q => q.ok)) this.askPay(r); return true; }
  total(r) { return (r._items || []).reduce((a, q) => a + (q.ok ? q.price : 0), 0); }
  askPay(r) { const t = this.total(r), card = this.rng() < .5; let given = t; if (!card) { const o = [t, ...[500, 1000, 2000, 5000, 10000].map(b => Math.ceil(t / b) * b)].filter(v => v >= t && v <= Math.max(1000, t * 3)); given = o[Math.floor(this.rng() * o.length)]; } r._phase = 'pay'; r._pay = { card, total: t, given, due: given - t, typed: 0, back: 0 }; this.emit('pay', r); }
  charge(r) { const p = r._pay; if (r._phase !== 'pay' || !p) return 'nada'; if (p.card) { if (p.typed !== p.total) { this.emit('error'); return 'El importe no coincide'; } } else { if (p.back < p.due) { this.emit('error'); return 'Falta vuelto'; } if (p.back > p.due) this.pay(p.back - p.due, 'vueltos'); else if (p.due) { this.stat('exact'); this.gain(1); } } this.finish(r); return null; }
  finish(r) { const c = r._c, t = this.total(r), n = r._items.length; for (const q of r._items) { this.S.today.cogs = (this.S.today.cogs || 0) + this.cost(BY[q.p]); } this.earn(t); this.stat('units', n); this.stat('cust'); this.gain(2 + n + Math.floor(t / 400)); this.happy(c.mood < -1 ? 0 : c.w > 90 ? .05 : .28); if (c.mood >= 0 && this.rng() < .16) this.say(c, ['¡Gracias!', '¡Qué buen súper!', 'Vuelvo mañana', '¡Todo fresquito!'][c.seed % 4]); c.st = 'out'; c.bag = true; r._q.splice(r._q.indexOf(c), 1); r._c = r._items = r._pay = null; r._phase = 'idle'; this.emit('sold', { r, t }); this.checkGoals(); }
  autoCash(r, dt, speed) { // cajero o caja automática
    if (!r._c) return; r._t = (r._t || 0) + dt; if (r._phase === 'scan') { if (r._t > speed) { r._t = 0; this.scan(r, r._items.findIndex(q => !q.ok)); } } else if (r._phase === 'pay' && r._t > speed * 3) { r._t = 0; this.finish(r); } }

  // ---------- empleados ----------
  release(s) { if (s._b) { this.putFloor(s._b, s.x, s.z) || this.floorBox(s._b); s._b = null; } s._job = null; if (s.f) { const f = this.S.furn.find(f => f.id === s.f); if (f) f._man = null; s.f = null; } }
  jobStock() { // la mercadería más urgente que tenga caja disponible
    let best = null, bs = .72; const taken = new Set(this.S.staff.map(s => s._job && s._job.f.id + ':' + s._job.k)); for (const f of this.S.furn) f.slots?.forEach((s, k) => { if (!s.p || taken.has(f.id + ':' + k)) return; const q = s.n / this.cap(f, k, BY[s.p]); if (q >= bs || !this.stand(f, k)) return; const b = this.S.boxes.find(b => b.p === s.p && (b.at === 'r' || b.at === 'f')); if (b) { bs = q; best = { f, k, b }; } });
    if (best) return best; // si no falta nada: asignar productos sin lugar a espacios vacíos
    for (const b of this.S.boxes) { if (b.at !== 'r' && b.at !== 'f' || this.S.furn.some(f => f.slots?.some(s => s.p === b.p))) continue; for (const f of this.S.furn) if (FURN[f.k].keep === BY[b.p].keep) for (let k = 0; k < f.slots.length; k++) { const s = f.slots[k]; if ((!s.p || (!s.n && !this.boxedOf(s.p))) && !taken.has(f.id + ':' + k) && this.stand(f, k)) return { f, k, b }; } } return null; }
  boxPos(b) { if (b.at === 'r') { const f = this.S.furn.find(f => f.id === b.f); return f && this.stand(f, 0); } return this.near(b.x, b.z); }
  near(x, z) { for (const [a, b] of [[0, 0], [0, .5], [0, -.5], [.5, 0], [-.5, 0], [0, 1]]) if (this.walk(x + a, z + b) && this.reach(x + a, z + b)) return [x + a, z + b]; return [4, 1.5]; }
  stepStaff(s, dt) {
    const S = this.S, v = 1.15 + s.lvl * .1 + (s.role === 'repositor' ? .08 * this.upg('logistica') : 0);
    if (s.role === 'cajero') { let f = S.furn.find(f => f.id === s.f); if (!f || (f._man && f._man !== s)) { f = this.regs.filter(r => !FURN[r.k].auto && !r._man).at(-1); s.f = f?.id; if (f) f._man = s; } if (f && !f._q?.length) { const o = this.regs.find(r => !FURN[r.k].auto && !r._man && !r._me && r._q?.length); if (o) { f._man = null; f = o; s.f = o.id; } } if (!f) { this.go(s, 4, -2.3, v, dt); return; } f._man = s; const [x, z] = rot(f, .35, -.8), n = this.near(x, z); if (this.go(s, n[0], n[1], v, dt)) { s.ang = Math.atan2(f.x - s.x, f.z - s.z); this.autoCash(f, dt, (1.5 - s.lvl * .16) * (1 - .07 * this.upg('lector'))); s.work = !!f._c; } return; }
    if (s.role === 'limpieza') { const d = S.dirt[0]; s.work = false; const g = !d && this.foes.find(f => f.kind === 'bug' && f.st !== 'down'); if (g) { if (this.go(s, g.x, g.z, v * 1.5, dt, .5)) this.hit(g); return; } if (!d) { this.idle(s, v, dt); return; } if (this.go(s, d.x, d.z + .01, v, dt)) { s.work = true; this.cleanDirt(d, dt * (.25 + s.lvl * .12)); } return; }
    if (s.role === 'guardia') { s._cd = (s._cd || 0) - dt; const e = this.foes.filter(f => f.kind !== 'bug' && f.st !== 'down').sort((a, b) => Math.hypot(a.x - s.x, a.z - s.z) - Math.hypot(b.x - s.x, b.z - s.z))[0]; s.aim = !!e; if (e) { const d = Math.hypot(e.x - s.x, e.z - s.z); if (d > 4.5) this.go(s, 4, -1.4, v * 1.5, dt, .2); s.ang = Math.atan2(e.x - s.x, e.z - s.z); if (d < 6 && s._cd <= 0) { s._cd = 1.9 - s.lvl * .2; this.emit('shot', { a: [s.x, 1.3, s.z], b: [e.x, 1.1, e.z] }); this.hit(e, 1); } return; } const c = this.cust.find(c => c.st === 'flee'); if (c) { this.go(s, c.x, c.z, v * 1.75, dt); if (Math.hypot(c.x - s.x, c.z - s.z) < .9) this.catchThief(c); } else this.go(s, 2.4 + (s.id % 2) * 3.1, -.7, v, dt); return; }
    if (s.role === 'compras') { s._t = (s._t || 0) - dt; if (s._t <= 0) { s._t = 25; this.autoOrder(); } this.idle(s, v, dt); return; }
    // repositor
    let j = s._job; if (!j) { s._t = (s._t || 0) - dt; if (s._t > 0) { this.idle(s, v, dt); return; } s._t = 1.2; j = s._job = this.jobStock(); if (!j) { const b = S.boxes.find(b => b.at === 'f' && b.z > 0), r = b && S.furn.find(f => FURN[f.k].rack && this.rackFree(f) >= 0 && this.stand(f, 0)); if (b && r && !S.staff.some(o => o._job?.b === b)) j = s._job = { f: r, k: 0, b, store: true }; } if (!j) return; j.st = 'box'; }
    if (!S.furn.includes(j.f) || !S.boxes.includes(j.b) || j.b.at === 'h') { const b = s._b; s._b = null; s._job = null; if (b && S.boxes.includes(b) && b.at === 's') this.putFloor(b, s.x, s.z) || this.floorBox(b); return; }
    if (j.st === 'box') { if (j.b.at === 's' && s._b !== j.b) { s._job = null; return; } const p = this.boxPos(j.b); if (!p) { s._job = null; return; } if (this.go(s, p[0], p[1], v, dt)) { this.take(j.b, 's'); s._b = j.b; j.st = 'shelf'; } }
    else if (j.st === 'shelf') { const p = this.stand(j.f, j.k); if (!p) { this.release(s); return; } if (this.go(s, p[0], p[1], v, dt)) { s.ang = Math.atan2(j.f.x - s.x, j.f.z - s.z); if (j.store) { if (!this.putRack(j.b, j.f)) this.putFloor(j.b, s.x, s.z) || this.floorBox(j.b); s._b = s._job = null; return; }
        s._w = (s._w || 0) + dt; s.work = true; if (s._w < .42 - s.lvl * .05) return; s._w = 0; if (j.b.n && this.put(j.f, j.k, j.b.p)) j.b.n--; else { s.work = false; if (this.empty(j.b)) { s._b = s._job = null; return; } const o = S.furn.flatMap(f => (f.slots || []).map((q, k) => ({ f, k, q }))).find(o => o.q.p === j.b.p && o.q.n < this.cap(o.f, o.k, BY[o.q.p]) * .7 && this.stand(o.f, o.k)); if (o) { j.f = o.f; j.k = o.k; } else j.st = 'back'; } } }
    else { const r = S.furn.find(f => FURN[f.k].rack && this.rackFree(f) >= 0 && this.stand(f, 0)), p = r ? this.stand(r, 0) : [7, 1.6]; if (this.go(s, p[0], p[1], v, dt)) { if (r) this.putRack(j.b, r); else this.floorBox(j.b); this.emit('boxes'); s._b = s._job = null; } } }
  idle(s, v, dt) { s._i = (s._i || 0) - dt; if (s._i <= 0 || !s._p) { s._i = 6 + this.rng() * 8; const { W, D } = this.dim; s._p = this.near(1 + this.rng() * (W - 2), -1 - this.rng() * (D - 2)); } this.go(s, s._p[0], s._p[1], v * .6, dt); }
  autoOrder(days = 1.4) { // compra lo que falta, dejando reserva para gastos
    const S = this.S, cart = {}; let left = S.money * .7 - Object.values(this.bills()).reduce((a, b) => a + b, 0); const free = S.furn.reduce((a, f) => a + (FURN[f.k].rack || 0), 0) + 14 - S.boxes.length; let n = 0;
    const ps = this.products.map(p => [p, (this.stockOf(p.id) + this.boxedOf(p.id)) / p.box]).filter(e => e[1] < days).sort((a, b) => a[1] - b[1]); for (const [p] of ps) { const c = this.cost(p) * p.box; if (c > left || n >= free) continue; cart[p.id] = 1; left -= c; n++; } return n ? this.order(cart) : false; }

  // ---------- paso ----------
  tick(dt) {
    const S = this.S; for (const t of [...S.truck]) if ((t.t -= dt) <= 0) { S.truck.splice(S.truck.indexOf(t), 1); for (const [id, n] of Object.entries(t.cart)) for (let i = 0; i < n; i++) this.dropBox(id, BY[id].box); this.emit('delivered'); this.emit('boxes'); }
    if (S.phase === 'open') { S.t += dt * (CLOSE - OPEN) / DAY; if (S.t >= CLOSE) { S.t = CLOSE; S.phase = 'closing'; this.emit('closing'); } else if ((this.spawnT = (this.spawnT ?? 2) - dt) <= 0) { this.spawnT = Math.min(30, -Math.log(1 - this.rng()) / this.rate()); if (this.cust.length < MAXC && !this.raid) this.spawn(); } }
    for (const c of this.cust) this.stepCust(c, dt); this.cust = this.cust.filter(c => !c.gone);
    this.stepFoes(dt); if (S.phase === 'closing' && !this.cust.length && !this.raid) { S.phase = 'closed'; this.emit('closed'); }
    for (const s of S.staff) this.stepStaff(s, dt); for (const r of this.regs) if (FURN[r.k].auto) this.autoCash(r, dt, 1.9 * (1 - .07 * this.upg('lector')));
    if (S.phase === 'open') this.happy((52 - S.rep) * dt * .0004 - S.dirt.length * dt * .0012); // la reputación tiende al medio; la mugre la baja
    const L = this.cust; for (let i = 0; i < L.length; i++) for (let j = i + 1; j < L.length; j++) { const a = L[i], b = L[j]; if (a.st === 'pay' || b.st === 'pay' || a.st === 'pick' || b.st === 'pick') continue; const x = a.x - b.x, z = a.z - b.z, d = x * x + z * z; if (d > .16 || d < 1e-6) continue; const l = Math.sqrt(d), k = (.4 - l) * .5 * Math.min(1, dt * 6); for (const [o, s] of [[a, k], [b, -k]]) { const nx = o.x + x / l * s, nz = o.z + z / l * s; if (this.link(cz(o.z) * NX + cx(o.x), cz(nz) * NX + cx(nx)) || cz(o.z) * NX + cx(o.x) === cz(nz) * NX + cx(nx)) { o.x = nx; o.z = nz; } } } }
}
const DIRS = [[1, 0, 5], [-1, 0, 5], [0, 1, 5], [0, -1, 5], [1, 1, 7], [1, -1, 7], [-1, 1, 7], [-1, -1, 7]];
const DOORCELL = cz(1.6) * NX + cx(4);
