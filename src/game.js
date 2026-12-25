// Reglas del juego (sin gráficos): economía, sobrevivientes, defensas, oleadas, tecnología, eventos y poderes.
import { W, D, H, G, NW, ND, RUIN, AIR, RUBBLE, PREFAB, rotated, Vox, idx, inside, cellOf, isGround, DIRT } from './vox.js';
import { Physics, Body } from './phys.js';
import { Society, mind } from './mind.js';

export const B = { // construcciones
  core: { name: 'Núcleo', cost: 0, power: 3, info: 'El corazón de la colonia. Si cae, se terminó.' },
  shelter: { name: 'Refugio', cost: 25, pop: 3, info: 'Techo para 3 personas más.' },
  farm: { name: 'Huerto', cost: 20, jobs: 1, info: 'Da comida. Usa agua y 1 persona.' },
  water: { name: 'Purificador', cost: 25, power: -1, info: 'Da agua potable. Usa energía.' },
  gen: { name: 'Reactor', cost: 30, power: 5, info: 'Da 5 de energía. Explota si lo destruyen.' },
  workshop: { name: 'Taller', cost: 35, power: -1, jobs: 1, info: 'Fabrica chatarra. Usa 1 persona.' },
  lab: { name: 'Laboratorio', cost: 45, power: -2, jobs: 1, info: 'Da chips para tecnología. Usa 1 persona.' },
  clinic: { name: 'Clínica', cost: 40, power: -1, info: 'Cura a toda la colonia de a poco.' },
  antenna: { name: 'Antena', cost: 60, power: -2, info: 'Atrae gente y mercenarios cada mañana.' },
  wall: { name: 'Muro', cost: 2, line: true, info: 'Pellizcá y arrastrá para trazarlo.' },
  gate: { name: 'Portón', cost: 14, info: 'Tu gente pasa. El enemigo no.' },
  turret: { name: 'Torreta', cost: 30, power: -1, range: 26, info: 'Dispara rápido a lo más cercano.' },
  tesla: { name: 'Bobina', cost: 55, chips: 4, power: -2, range: 15, info: 'Rayo que salta entre enemigos.' },
  mortar: { name: 'Mortero', cost: 50, chips: 2, power: -1, range: 46, info: 'Explosivo de largo alcance.' },
  hangar: { name: 'Hangar', cost: 70, chips: 8, power: -3, info: 'Mantiene 2 drones aliados en el aire.' },
  solar: { name: 'Panel solar', cost: 22, power: 2, info: 'Da 2 de energía. No explota.' },
  cantina: { name: 'Cantina', cost: 35, info: 'La gente se junta, charla y se anima.' },
  silo: { name: 'Lanzamisiles', cost: 60, chips: 3, power: -2, range: 50, info: 'Dos misiles guiados por andanada.' },
  flamer: { name: 'Lanzallamas', cost: 34, power: -1, range: 12, info: 'Fuego corto que alcanza a varios.' },
  kennel: { name: 'Perrera robot', cost: 40, chips: 3, power: -1, info: 'Un sabueso aliado defiende la base.' },
  decoy: { name: 'Señuelo', cost: 10, info: 'Atrae a los enemigos lejos del Núcleo.' },
  mine: { name: 'Mina', cost: 8, info: 'Explota cuando la pisan.' },
};
export const POWERS = {
  hand: { name: 'Mano libre', cost: 0, info: 'Agarrá, lanzá y golpeá con el puño.' },
  orbital: { name: 'Rayo orbital', cost: 55, info: 'Tocá el suelo: columna de plasma.' },
  repair: { name: 'Nanobots', cost: 25, info: 'Tocá un edificio: lo reconstruye.' },
  shield: { name: 'Domo', cost: 40, info: 'Tocá: escudo de 12 segundos.' },
  emp: { name: 'Pulso EMP', cost: 35, info: 'Tocá: paraliza todo 6 segundos.' },
  drop: { name: 'Suministros', cost: 60, info: 'Tocá: cae una caja del cielo.' },
  scrap: { name: 'Desarmar', cost: 0, info: 'Tocá un edificio tuyo: lo recicla.' },
};
// se arrojan con la mano (throw) o se marcan con el dedo
export const ITEMS = {
  grenade: { name: 'Granada', cost: 6, throw: 1, info: 'Pellizcá para sacar una y lanzala.' },
  bomb: { name: 'Bomba pesada', cost: 18, throw: 1, info: 'Enorme. Derrumba edificios en ruinas.' },
  napalm: { name: 'Incendiaria', cost: 14, throw: 1, info: 'Deja fuego 8 segundos.' },
  cryo: { name: 'Criogénica', cost: 12, throw: 1, info: 'Congela y frena a todos 7 segundos.' },
  gravity: { name: 'Agujero negro', cost: 22, chips: 2, throw: 1, info: 'Chupa todo y después explota.' },
  cluster: { name: 'Racimo', cost: 16, throw: 1, info: 'Se abre en seis explosiones.' },
  missile: { name: 'Misil', cost: 15, info: 'Tocá el blanco con el índice.' },
  barrage: { name: 'Lluvia de misiles', cost: 45, chips: 3, info: 'Tocá: diez misiles sobre la zona.' },
};
export const TECH = {
  ballistics: { name: 'Balística', cost: 8, info: '+40 % de daño en armas y torretas.' },
  plating: { name: 'Blindaje', cost: 10, info: 'Tus paredes resisten el doble.' },
  fusion: { name: 'Fusión', cost: 10, info: 'Cada reactor da +3 de energía.' },
  hydro: { name: 'Hidroponía', cost: 8, info: '+60 % de comida y agua.' },
  nano: { name: 'Autoreparación', cost: 14, info: 'Todo se repara solo, de a poco.' },
  cyber: { name: 'Cibernética', cost: 12, info: 'Tu gente: +60 % de vida y velocidad.' },
  over: { name: 'Sobrecarga', cost: 12, info: 'El pulso de tu mano carga el doble.' },
  sat: { name: 'Satélite', cost: 18, info: 'Rayo orbital más ancho y barato.' },
};
export const FOE = {
  scav: { hp: 30, speed: 6, dmg: 5, reach: 3.2, rate: .9, r: 1.2 }, hound: { hp: 22, speed: 11, dmg: 4, reach: 3.2, rate: .6, r: 1.3 },
  gunner: { hp: 40, speed: 5, dmg: 5, reach: 17, rate: 1.1, r: 1.2, shot: 1 }, drone: { hp: 26, speed: 8, dmg: 4, reach: 13, rate: .8, r: 1.2, fly: 13, shot: 1 },
  brute: { hp: 190, speed: 3.6, dmg: 22, reach: 4, rate: 1.6, r: 2, carve: 2 }, colossus: { hp: 1100, speed: 2.6, dmg: 40, reach: 24, rate: 2.6, r: 4, carve: 3, shot: 1, boss: true },
};
export const FOENAME = { scav: 'carroñeros', hound: 'sabuesos', gunner: 'pistoleros', drone: 'zánganos', brute: 'brutos', colossus: 'COLOSO' };
const NAMES = ['Vera', 'Rex', 'Nadia', 'Tano', 'Ciro', 'Ivy', 'Moss', 'Lena', 'Dax', 'Kira', 'Bruno', 'Zoe', 'Ulises', 'Mara', 'Gael', 'Runa', 'Teo', 'Sol', 'Axel', 'Noa'];
const TRAITS = [['Mecánica', { build: 1.6 }], ['Tirador', { aim: 1.6 }], ['Veloz', { speed: 1.35 }], ['Granjera', { farm: 1.6 }], ['Duro', { hp: 1.5 }], ['Científica', { lab: 1.7 }], ['Chatarrero', { scav: 1.7 }]];
export const DAYLEN = 170, DUSK = .62, WIN = 10, MAXPOP = 24;
export const MISSIONS = [
  ['Mirá la palma de tu mano izquierda: ahí está tu terminal', g => g.flags.menu], ['Construí un Refugio', g => g.has('shelter')], ['Construí un Huerto', g => g.has('farm')], ['Construí un Purificador', g => g.has('water')],
  ['Arrancá un pedazo de ruina con los dedos', g => g.flags.tear], ['Soltá escombros o autos sobre el Núcleo para reciclarlos', g => g.flags.recycle], ['Poné una Torreta', g => g.has('turret')], ['Sobreviví la primera noche', g => g.night >= 1],
  ['Lanzá una bomba o un misil', g => g.flags.bomb], ['Tocá a alguien con el índice para escucharlo', g => g.flags.asked],
  ['Construí un Laboratorio', g => g.has('lab')], ['Investigá una tecnología', g => Object.keys(g.tech).length > 0], ['Levantá una Antena para atraer gente', g => g.has('antenna')], ['Agarrá un enemigo y lanzalo', g => g.flags.throw], ['Llegá a 12 habitantes', g => g.crew.length >= 12], ['Vencé al Coloso de la noche 5', g => g.night >= 5], ['Sobreviví 10 noches', g => g.night >= WIN],
];
export const EVENTS = [
  { t: 'Una caravana ofrece comida.', a: ['30 chatarra por 30 comida', g => g.res.scrap >= 30 && (g.res.scrap -= 30, g.res.food += 30, true)], b: ['Dejarla pasar', () => true] },
  { t: 'Un grupo herido pide asilo.', a: ['Recibirlos: 2 personas', g => { g.join(2); g.res.food = Math.max(0, g.res.food - 12); return true; }], b: ['Darles agua y seguir', g => { g.res.water = Math.max(0, g.res.water - 8); return true; }] },
  { t: 'Detectamos una señal en las ruinas.', a: ['Explorar: chips o emboscada', g => { if (g.rnd() < .65) { g.res.chips += 6; g.say('Encontramos 6 chips.'); } else g.spawn('scav', 4); return true; }], b: ['Ignorarla', () => true] },
  { t: 'Un mercenario busca trabajo.', a: ['25 chatarra: defiende la base', g => g.res.scrap >= 25 && (g.res.scrap -= 25, g.merc(), true)], b: ['No, gracias', () => true] },
  { t: 'Se acerca una tormenta radiactiva.', a: ['Sellar todo: 20 chatarra', g => g.res.scrap >= 20 && (g.res.scrap -= 20, true)], b: ['Aguantar: daña a la gente', g => { g.crew.forEach(u => u.hp -= 25); return true; }] },
  { t: 'Un hacker vende un algoritmo.', a: ['40 chatarra por 8 chips', g => g.res.scrap >= 40 && (g.res.scrap -= 40, g.res.chips += 8, true)], b: ['Es una trampa', () => true] },
];
const MONSTER = { scav: 'un carroñero', hound: 'un sabueso', gunner: 'un pistolero', drone: 'un zángano', brute: 'un bruto', colossus: 'el Coloso' };
const hyp = Math.hypot, HARD = .16;

export class Game {
  constructor(save, rnd = Math.random) {
    this.rnd = rnd; this.world = new Vox(rnd); this.phys = new Physics(this.world); this.ev = []; this.b = new Map(); this.gates = new Map(); this.crew = []; this.foes = []; this.drones = []; this.shells = []; this.shields = [];
    this.res = { scrap: 90, food: 45, water: 45, chips: 2 }; this.tech = {}; this.flags = {}; this.time = DAYLEN * .06; this.night = 0; this.mission = 0; this.pulse = 100; this.nextId = 1; this.over = null; this.msgs = []; this.event = null; this.queue = []; this.navT = 0; this.thinkT = 0; this.power = [0, 0]; this.kills = 0; this.late = 0; this.zones = []; this.heat = new Float32Array(NW * ND); this.soc = new Society(this);
    this.phys.onImpact = (b, v) => this.impact(b, v); this.phys.onSettle = (b, left) => this.ev.push(['dust', left]);
    if (save) this.load(save); else this.fresh();
    this.world.nav(this.gates); this.reflow(); this.census();
  }
  fresh() {
    const spots = this.world.generate(); this.place('core', 42, 42, 0, true);
    spots.forEach(([x, z], i) => this.prop(['car', 'barrel', 'truck', 'barrel', 'car', 'barrel'][i % 6], x, z)); this.world.falls.length = 0;
    for (let k = 0; k < 5; k++) this.addCrew(44 + k * 2, 57); this.say('La ciudad cayó. Ustedes no.');
  }
  prop(type, x, z, y) { const v = rotated(type, this.rnd() * 4 | 0).vox, g = y ?? Math.max(...v.map(q => this.world.top(x + q[0], z + q[2]))); const b = new Body(v.map(([a, b, c, m]) => [x + a, g + b, z + c, m]), type); this.phys.add(b); return b; }
  say(m, loud) { this.msgs.push(m); if (this.msgs.length > 4) this.msgs.shift(); this.ev.push(['msg', m, loud]); }
  has(t) { for (const b of this.b.values()) if (b.type === t && b.done) return true; return false; }
  count(t) { let n = 0; for (const b of this.b.values()) n += b.type === t; return n; }
  get t() { return (this.time % DAYLEN) / DAYLEN; }
  get isNight() { return this.t > DUSK; }
  get day() { return Math.floor(this.time / DAYLEN) + 1; }
  get cap() { let n = 5; for (const b of this.b.values()) if (b.done) n += B[b.type].pop || 0; return Math.min(MAXPOP, n); }

  // ---------- construir ----------
  // Devuelve null si entra, o el motivo por el que no.
  blocked(type, x, z, r) {
    const p = rotated(type, r); if (x < 1 || z < 1 || x + p.w > W - 1 || z + p.d > D - 1) return 'Fuera del mapa';
    let lo = 99, hi = 0; for (let i = 0; i < p.w; i++) for (let k = 0; k < p.d; k++) { const g = this.world.ground(x + i, z + k); lo = Math.min(lo, g); hi = Math.max(hi, g); for (let y = g; y < g + 8; y++) { const c = idx(x + i, y, z + k), m = this.world.m[c]; if (m && !isGround(m)) return this.world.own[c] === RUIN ? 'Hay ruinas: despejá primero' : 'Ya hay algo ahí'; } }
    if (hi - lo > 4) return 'Muy desparejo'; return null;
  }
  price(type) { const c = B[type]; if (!c.range && type !== 'gen' && type !== 'hangar') return c.cost; let n = 0; for (const b of this.b.values()) n += b.type === type; return Math.round(c.cost * (1 + n * .22)); } // repetir sale cada vez más caro
  canPay(type) { return this.res.scrap >= this.price(type) && this.res.chips >= (B[type].chips || 0); }
  place(type, x, z, r = 0, free) {
    if (!free) { const why = this.blocked(type, x, z, r) || (!this.canPay(type) && 'Falta chatarra o chips'); if (why) { this.ev.push(['deny', why]); return null; } this.res.scrap -= this.price(type); this.res.chips -= B[type].chips || 0; }
    const p = rotated(type, r), id = this.nextId++; const hs = []; for (let i = 0; i < p.w; i++) for (let k = 0; k < p.d; k++) hs.push(this.world.ground(x + i, z + k)); hs.sort((a, b) => a - b); const y = hs[hs.length >> 1];
    for (let i = 0; i < p.w; i++) for (let k = 0; k < p.d; k++) { for (let j = this.world.ground(x + i, z + k); j < y; j++) this.world.set(x + i, j, z + k, DIRT); for (let j = y; j < y + 8; j++) if (isGround(this.world.get(x + i, j, z + k))) this.world.set(x + i, j, z + k, AIR); }
    return this.register(id, type, x, y, z, r, p.vox.map(v => [x + v[0], y + v[1], z + v[2], v[3]]), free);
  }
  register(id, type, x, y, z, r, vox, full) {
    const p = rotated(type, r), b = { id, type, x, y, z, r, vox, w: p.w, d: p.d, cx: x + p.w / 2, cz: z + p.d / 2, h: Math.max(...vox.map(v => v[1])) - y + 1, alive: 0, next: 0, done: !!full, cd: 0, yaw: 0, eff: 0, staff: 0, stun: 0, cells: [], glow: 0 };
    if (full) { for (const v of vox) this.world.set(...v, id); b.alive = vox.length; }
    if (type === 'gate') for (let i = 0; i < p.w; i += 2) for (let k = 0; k < p.d; k += 2) { const mid = r & 1 ? k > 1 && k < p.d - 2 : i > 1 && i < p.w - 2; if (mid) b.cells.push(cellOf(x + i, z + k)); }
    this.b.set(id, b); if (type === 'gate') this.gates.set(id, b); this.ev.push(['placed', b]); return b;
  }
  site(type) { // lugar libre cerca del Núcleo, dejando pasillo
    const p = PREFAB[type], c = this.corePos(); for (let r = 12; r < 32; r += 2) for (let k = 0, o = this.rnd() * 6.3; k < 14; k++) { const a = o + k * .449, x = Math.round(48 + Math.cos(a) * r - p.w / 2) & ~1, z = Math.round(48 + Math.sin(a) * r - p.d / 2) & ~1; if (Math.hypot(x + p.w / 2 - c[0], z + p.d / 2 - c[1]) < 6 || [...this.b.values()].some(b => x < b.x + b.w + 3 && x + p.w + 3 > b.x && z < b.z + b.d + 3 && z + p.d + 3 > b.z) || this.blocked(type, x, z, 0)) continue; return [x, z, 0]; } return null; }
  wallCells(x0, z0, x1, z1) { // tramo recto sobre la grilla de 2
    x0 &= ~1; z0 &= ~1; x1 &= ~1; z1 &= ~1; const n = Math.max(Math.abs(x1 - x0), Math.abs(z1 - z0)) / 2, out = []; let lx, lz;
    for (let i = 0; i <= n; i++) { const x = Math.round((x0 + (x1 - x0) * (n ? i / n : 0)) / 2) * 2, z = Math.round((z0 + (z1 - z0) * (n ? i / n : 0)) / 2) * 2; if (i && x !== lx && z !== lz) out.push([x, lz]); out.push([x, z]); lx = x; lz = z; }
    return out;
  }
  placeWall(x0, z0, x1, z1) { let n = 0; for (const [x, z] of this.wallCells(x0, z0, x1, z1)) if (!this.blocked('wall', x, z, 0) && this.canPay('wall')) { this.place('wall', x, z); n++; } if (!n) this.ev.push(['deny', 'No entra o falta chatarra']); return n; }
  missing(b) { for (let k = 0; k < b.vox.length; k++) { const v = b.vox[(b.next + k) % b.vox.length]; if (this.world.own[idx(v[0], v[1], v[2])] !== b.id) { b.next = (b.next + k) % b.vox.length; return v; } } return null; }
  buildUp(b, n) { // agrega vóxeles que falten, de abajo hacia arriba; así se construye y se repara
    if (!b.done || b.alive < b.vox.length * .5) b.next = 0;
    let made = 0; for (; n > 0; n--) { const v = this.missing(b); if (!v) { if (!b.done) { b.done = true; this.census(); this.ev.push(['built', b]); this.say(`${B[b.type].name} listo.`); if (b.type !== 'wall') for (const u of this.crew) if (u.post === b.id) { this.soc.remember(u, 'built', { x: B[b.type].name }); this.soc.feel(u, 5); } } break; } const m = this.world.get(...v); if (m && !isGround(m) && this.world.own[idx(v[0], v[1], v[2])] !== b.id) { b.next++; if (b.next > b.vox.length * 2) break; } this.world.set(...v, b.id); b.alive++; made++; if (this.rnd() < .25) this.ev.push(['weld', v]); }
    return made;
  }
  lose(list) { // descuenta a sus dueños los vóxeles arrancados
    const hit = new Set(); for (const v of list) if (v[4] && v[4] !== RUIN) { const b = this.b.get(v[4]); if (b) { b.alive--; hit.add(b); } }
    for (const b of hit) if (b.alive < b.vox.length * (b.done ? .4 : 0)) this.collapse(b);
  }
  collapse(b) {
    if (!this.b.has(b.id)) return; this.b.delete(b.id); this.gates.delete(b.id); const cells = []; for (const v of b.vox) { const i = idx(v[0], v[1], v[2]); if (this.world.own[i] === b.id) cells.push(i); } if (cells.length) this.world.drop(cells);
    this.ev.push(['collapse', b.cx, b.y + 2, b.cz, b.w]); this.census(); for (const u of this.crew) if (u.post === b.id) { u.post = 0; u.act = 'idle'; }
    if (b.type === 'gen' && b.done) this.blast(b.cx, b.y + 2, b.cz, 6, 60);
    if (b.type === 'core') { this.over = 'lose'; this.say('El Núcleo cayó. La colonia se apaga.', true); this.ev.push(['over', 'lose']); } else if (b.type !== 'wall' && b.type !== 'mine') this.say(`Perdimos: ${B[b.type].name}.`);
  }
  recycle(b) { if (b.type === 'core') return false; const v = Math.round(B[b.type].cost * .6 * b.alive / b.vox.length); this.res.scrap += v; this.b.delete(b.id); this.gates.delete(b.id); for (const q of b.vox) if (this.world.own[idx(q[0], q[1], q[2])] === b.id) this.world.set(q[0], q[1], q[2], AIR); this.census(); this.ev.push(['dust', b.vox.filter(() => this.rnd() < .3)]); this.say(`Reciclado: +${v} chatarra.`); return true; }
  owned = own => own && own !== RUIN;
  census() { let up = 0, use = 0; for (const b of this.b.values()) if (b.done) { const p = B[b.type].power || 0; if (p > 0) up += p + (b.type === 'gen' && this.tech.fusion ? 3 : 0); else use -= p; } this.power = [use, up]; this.pf = use ? Math.min(1, up / use) : 1; }

  // ---------- daño ----------
  blast(x, y, z, r, dmg, { soft = false, mine = false } = {}) { // explosión: rompe, empuja y lastima
    const keep = mine ? this.owned : null; const tough = this.tech.plating ? .45 : .8;
    const cut = this.world.carve(x, y, z, r, { keep: o => (keep && keep(o)) || (this.owned(o) && this.rnd() > tough) || this.shielded(x, y, z, o), ground: !soft }); this.lose(cut); this.ev.push(['blast', x, y, z, r, cut]);
    for (const u of [...this.foes, ...(mine ? [] : [...this.crew, ...this.drones])]) { const d = hyp(u.x - x, u.y + 2 - y, u.z - z); if (d < r * 2.2) { this.hurt(u, dmg * Math.max(.25, 1 - d / (r * 2.2))); if (!u.boss && !u.held) { const k = (1 - d / (r * 2.2)) * 26; u.air = [(u.x - x) / (d + 1) * k, 9 + k * .6, (u.z - z) / (d + 1) * k]; } } }
    for (const b of this.phys.bodies) { const d = hyp(b.p[0] - x, b.p[1] - y, b.p[2] - z); if (d < r * 2.4 + b.r && !b.held) { b.kick([x, y, z], 60 * (1 - d / (r * 2.4 + b.r)) + 8); if (b.kind === 'barrel' && d < r * 1.6 && !b.fuse) b.fuse = .12 + this.rnd() * .2; } }
    this.reclaim(); return cut;
  }
  reclaim() { for (const p of this.world.falls.splice(0)) { this.lose(p); const b = new Body(p); if (b.n < 5) { this.ev.push(['dust', p]); continue; } b.w = [0, 1, 2].map(() => (this.rnd() - .5) * 2); this.phys.add(b); } }
  shielded(x, y, z, o) { return this.owned(o) && this.shields.some(s => hyp(s.x - x, s.y - y, s.z - z) < s.r + 3); }
  hurt(u, n) { if (u.dead) return; u.hp -= n; u.flash = .12; if (u.hp <= 0) { u.dead = true; this.ev.push(['die', u]); if (u.foe) { this.kills++; if (!u.fly) this.warm(u.x, u.z, u.boss ? 0 : 5); if (hyp(u.x - 48, u.z - 48) < 40) for (const c of this.crew) if (hyp(c.x - u.x, c.z - u.z) < 16) this.soc.remember(c, 'fight', { x: MONSTER[u.kind] }); this.res.scrap += u.boss ? 80 : u.kind === 'brute' ? 8 : 2; if (u.boss) this.res.chips += 15; else if (this.rnd() < .12) this.res.chips++; } else if (u.name) { this.say(`${u.name} murió.`); this.soc.died(u); } } }
  warm(x, z, n) { const c = cellOf(x, z), cx = c % NW, cz = c / NW | 0; for (let i = -3; i <= 3; i++) for (let k = -3; k <= 3; k++) { const X = cx + i, Z = cz + k; if (X >= 0 && Z >= 0 && X < NW && Z < ND) this.heat[X + Z * NW] = Math.min(30, this.heat[X + Z * NW] + n / (1 + Math.hypot(i, k))); } this.heatNew = true; } // los enemigos aprenden dónde mueren y buscan otra ruta
  impact(b, v) {
    this.ev.push(['thud', b.p, v, b.n]); if (b.kind === 'barrel' && v > 20) b.fuse = .01; if (ITEMS[b.kind] && b.fuse) b.fuse = .001;
    for (const u of this.foes) if (hyp(u.x - b.p[0], u.y + 1.5 - b.p[1], u.z - b.p[2]) < b.r + u.r + 1) this.hurt(u, Math.min(120, v * Math.sqrt(b.n) * .22));
    if (v > 26 && b.n > 60 && !b.soft) { this.lose(this.world.carve(...b.p, Math.min(4, b.r * .7), { chance: .5, keep: this.owned, ground: false })); this.reclaim(); }
  }

  // ---------- la mano ----------
  itemOk(k) { const c = ITEMS[k]; return this.res.scrap >= c.cost && this.res.chips >= (c.chips || 0); }
  payItem(k) { if (!this.itemOk(k)) { this.ev.push(['deny', 'Falta chatarra o chips']); return false; } this.res.scrap -= ITEMS[k].cost; this.res.chips -= ITEMS[k].chips || 0; return true; }
  take(k, x, y, z) { if (!this.payItem(k)) return null; const p = PREFAB[k], b = new Body(p.vox.map(([a, c, d, m]) => [x - p.w / 2 + a, y - 1 + c, z - p.d / 2 + d, m]), k); b.held = true; this.phys.add(b); return { body: b }; }
  detonate(b) { // el arsenal de la mano respeta lo propio
    const [x, y, z] = b.p, own = { mine: true }; if (!ITEMS[b.kind]) return this.blast(x, y, z, 4.6, 55); this.flags.bomb = true;
    if (b.kind === 'grenade') this.blast(x, y, z, 4.6, 65, own); if (b.kind === 'bomb') this.blast(x, y, z, 9, 190, own); if (b.kind === 'napalm') { this.blast(x, y, z, 3, 25, own); this.zones.push({ k: 'fire', x, z, y: this.world.ground(x, z), r: 9, t: 8 }); } if (b.kind === 'cryo') { this.zones.push({ k: 'ice', x, z, y: this.world.ground(x, z), r: 13, t: 1 }); this.ev.push(['ice', x, y, z]); for (const f of this.foes) if (hyp(f.x - x, f.z - z) < 13) { f.slow = f.boss ? 3.5 : 7; this.hurt(f, 12); } }
    if (b.kind === 'gravity') this.zones.push({ k: 'hole', x, z, y: Math.max(y, this.world.ground(x, z) + 5), r: 18, t: 1.9 }); if (b.kind === 'cluster') { this.blast(x, y, z, 3, 40, own); for (let i = 0; i < 6; i++) { const a = i * 1.047, X = x + Math.cos(a) * 7, Z = z + Math.sin(a) * 7; this.queue.push([.12 + i * .09, () => this.blast(X, this.world.top(X, Z), Z, 3.6, 50, own)]); } }
  }
  strike(x, y, z, late = 0) { this.queue.push([late, () => { this.shells.push({ x: x + this.rnd() * 30 - 15, y: 95, z: z + 50, to: { pt: [x, y, z] }, dmg: 95, side: 'ally', sp: 88, missile: 5, t: 0, d0: 0 }); this.ev.push(['shot', x, 60, z + 30, 'ally', 'missile']); }]); }
  spend(n) { if (this.pulse < n) { this.ev.push(['deny', 'Pulso insuficiente']); return false; } this.pulse -= n; return true; }
  grabAt(x, y, z) { // lo que hay entre los dedos: persona, enemigo, objeto o un pedazo de ruina
    let best = null, bd = 3.4; for (const u of [...this.foes, ...this.crew]) { if (u.boss || u.dead || u.held) continue; const d = Math.max(0, hyp(u.x - x, u.y + (u.fly ? 0 : 3) - y, u.z - z) - u.r); if (d < bd) { bd = d; best = u; } }
    let body = null, bb = 3.2; for (const b of this.phys.bodies) { if (b.held) continue; const d = hyp(b.p[0] - x, b.p[1] - y, b.p[2] - z) - b.r * .8; if (d < bb) { bb = d; body = b; } }
    if (best && body && bb < bd) best = null; if (best) { if (best.foe && !this.spend(8)) return null; best.held = true; best.air = null; if (!best.foe) { const q = best.mind; this.soc.bark(best, 'held', { how: q.hand > 12 ? 'good' : q.hand < -8 ? 'bad' : 'x' }, 3); q.hand += q.nature === 'miedoso' ? -2 : 1; this.soc.remember(best, 'hand'); } best.act = best.foe ? 'walk' : 'idle'; best.path = []; return { unit: best }; }
    if (body) { body.held = true; this.phys.wake(body); body.age = 0; return { body }; }
    for (const r of [0, 1, 2]) { const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z); let hit = null; for (let i = -r; i <= r && !hit; i++) for (let j = -r; j <= r && !hit; j++) for (let k = -r; k <= r && !hit; k++) if (inside(X + i, Y + j, Z + k) && this.world.own[idx(X + i, Y + j, Z + k)] === RUIN && Y + j >= G) hit = [X + i, Y + j, Z + k];
      if (hit) { if (!this.spend(5)) return null; const cut = this.world.carve(hit[0] + .5, hit[1] + .5, hit[2] + .5, 3.2, { keep: o => o !== RUIN, ground: false }); if (cut.length < 3) return null; const b = new Body(cut); b.held = true; this.phys.add(b); this.reclaim(); this.flags.tear = true; this.ev.push(['tear', ...hit]); return { body: b }; } }
    return null;
  }
  release(h, vel) { // soltar o lanzar; vel en vóxeles por segundo
    const sp = hyp(...vel);
    if (h.unit) { const u = h.unit; u.held = false; u.air = vel.map(v => v * .8); if (u.foe) { if (sp > 25) this.flags.throw = true; } else { u.air = [0, 0, 0]; u.soft = true; const b = this.buildingAt(u.x, u.z, 3); if (b) { if (B[b.type].jobs || !b.done) { u.post = b.id; u.act = 'idle'; u.think = 0; u.fixed = true; this.say(`${u.name}: a ${B[b.type].name}.`); u.mind.why = `La Mano me trajo a: ${B[b.type].name}.`; this.soc.bark(u, 'post', {}, 0); } } else { u.post = 0; u.fixed = false; if (sp > 30) { u.mind.hand -= 8; this.soc.feel(u, -8); } this.soc.bark(u, 'down', {}, 2); } } return; }
    const b = h.body; b.held = false; b.v = vel.map(v => v * .9); b.w = [vel[2] * .08, 0, -vel[0] * .08]; b.age = 0; this.phys.wake(b); if (ITEMS[b.kind]) { b.fuse = 2.4; return; }
    const c = [...this.b.values()].find(q => q.type === 'core'); if (c && sp < 45 && Math.abs(b.p[0] - c.cx) < 9 && Math.abs(b.p[2] - c.cz) < 9 && b.p[1] > c.y + 3) { b.dead = true; this.phys.bodies = this.phys.bodies.filter(o => o !== b); const v = Math.max(1, Math.round(b.n * (b.kind === 'debris' ? .09 : .22))); this.res.scrap += v; if (b.kind === 'crate') { this.res.food += 25; this.res.water += 25; } this.flags.recycle = true; this.ev.push(['recycle', b.p, v, b.vox.map(q => [...b.p, q[3]]).slice(0, 40)]); this.say(`Reciclado: +${v} chatarra.`); }
  }
  buildingAt(x, z, pad = 0) { let best = null; for (const b of this.b.values()) if (x > b.x - pad && x < b.x + b.w + pad && z > b.z - pad && z < b.z + b.d + pad && (!best || b.type !== 'wall')) best = b; return best; }
  punch(x, y, z, v) { // puño en movimiento
    let hit = false; for (const u of this.foes) if (hyp(u.x - x, u.y + 2 - y, u.z - z) < u.r + 4) { if (!hit && !this.spend(6)) return false; hit = true; this.hurt(u, u.boss ? 30 : 45); if (!u.boss) u.air = [v[0] * .5, 14, v[2] * .5]; }
    if (!hit) { const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z); if (!inside(X, Y, Z) || this.world.own[idx(X, Y, Z)] !== RUIN || !this.spend(6)) return false; }
    const cut = this.world.carve(x, y, z, 4, { keep: this.owned, ground: false }); this.ev.push(['punch', x, y, z, cut]); this.res.scrap += cut.length * .03; const n = this.phys.bodies.length; this.reclaim(); for (const b of this.phys.bodies.slice(n)) b.kick([x - v[0] * .1, y, z - v[2] * .1], 30);
    return true;
  }
  use(power, x, y, z) {
    if (power === 'missile' || power === 'barrage') { if (!this.payItem(power)) return false; if (power === 'missile') this.strike(x, y, z); else for (let i = 0; i < 10; i++) { const a = this.rnd() * 6.3, r = Math.sqrt(this.rnd()) * 13, X = x + Math.cos(a) * r, Z = z + Math.sin(a) * r; this.strike(X, this.world.top(X, Z), Z, .1 + i * .19); } this.flags.bomb = true; return true; }
    const cost = power === 'orbital' && this.tech.sat ? 35 : POWERS[power].cost, b = this.buildingAt(x, z, 1);
    if (power === 'scrap') { if (!b) return false; return this.recycle(b); }
    if (power === 'repair' && !b) { this.ev.push(['deny', 'Tocá un edificio']); return false; }
    if (!this.spend(cost)) return false;
    if (power === 'orbital') { this.ev.push(['orbital', x, y, z]); this.queue.push([.55, () => { const R = this.tech.sat ? 8.5 : 6; for (let k = this.world.top(x, z); k > G + 3; k -= R) this.lose(this.world.carve(x, k, z, R)); this.blast(x, this.world.ground(x, z) + 2, z, R, 140); }]); }
    if (power === 'repair') { for (const o of this.b.values()) if (o.done && hyp(o.cx - b.cx, o.cz - b.cz) < 12) this.buildUp(o, 9999); if (!b.done) this.buildUp(b, 9999), this.buildUp(b, 1); this.ev.push(['heal', b.cx, b.y, b.cz]); for (const u of this.crew) if (hyp(u.x - x, u.z - z) < 20) { u.hp = u.max; u.mind.hand += 5; this.soc.bark(u, 'thanks'); } }
    if (power === 'shield') { this.shields.push({ x, y: this.world.ground(x, z), z, r: 13, t: 12 }); this.ev.push(['shield', x, y, z]); }
    if (power === 'emp') { for (const u of this.foes) if (hyp(u.x - x, u.z - z) < 22) { u.stun = 6; if (u.fly) { u.air = [0, 0, 0]; this.hurt(u, 20); } } this.ev.push(['emp', x, y, z]); }
    if (power === 'drop') { const c = this.prop('crate', Math.min(90, Math.max(2, Math.round(x) - 2)), Math.min(90, Math.max(2, Math.round(z) - 2)), 70); c.v = [0, -20, 0]; c.soft = true; this.ev.push(['drop', x, y, z]); this.say('Caja en camino. Llevala al Núcleo.'); }
    return true;
  }

  // ---------- gente ----------
  addCrew(x, z) { const [trait, mod] = TRAITS[this.rnd() * TRAITS.length | 0], used = new Set(this.crew.map(c => c.name)), pool = NAMES.filter(n => !used.has(n)); const max = 60 * (mod.hp || 1); const u = { id: this.nextId++, kind: 'crew', name: pool[this.rnd() * pool.length | 0] || 'Eco', trait, mod, x, z, y: this.world.ground(x, z), hp: max, max, r: 1.1, path: [], act: 'idle', think: this.rnd(), cd: 0, dir: 0, post: 0, look: this.rnd() * 1000 | 0, mind: mind(this.rnd) }; this.crew.push(u); return u; }
  join(n) { let k = 0; for (; k < n && this.crew.length < this.cap; k++) { const u = this.addCrew(46 + k * 2, 92); this.say(`${u.name} se une. Rasgo: ${u.trait}.`); } if (!k) this.say('No hay lugar. Hacen falta refugios.'); this.world.navDirty = true; }
  merc() { const u = this.addCrew(48, 92); u.name = 'Merc ' + u.name; u.merc = true; u.max = u.hp = 140; u.mod = { aim: 2.4 }; u.trait = 'Mercenario'; this.say(`${u.name} defiende la base.`); }
  spawn(kind, n) { const f = FOE[kind]; for (let k = 0; k < n; k++) { const s = this.rnd() * 3 | 0, a = this.rnd() * 6 - 3; const [x, z] = [[21 + a, 2], [94, 73 + a], [94, 21 + a]][f.boss ? 1 : s]; const u = { id: this.nextId++, kind, foe: true, ...f, hp: f.hp * (1 + this.night * HARD), x, z, y: this.world.ground(x, z) + (f.fly || 0), cd: this.rnd(), dir: 0, stun: 0, look: this.rnd() * 1000 | 0 }; u.max = u.hp; this.foes.push(u); } }
  wave() {
    const n = this.night + 1, w = [['scav', 2 + Math.floor(n * 1.7)]], f = Math.floor; if (n > 1) w.push(['hound', f(n * 1.3)]); if (n > 2) w.push(['gunner', f((n - 1) * 1.1)]); if (n > 3) w.push(['drone', f(n * .8)]); if (n > 5) w.push(['brute', f((n - 3) * .7)]); if (n % 5 === 0) w.push(['colossus', n / 5]);
    this.pending = w.reduce((s, q) => s + q[1], 0); let t = 0; for (const [k, c] of w) for (let i = 0; i < c; i++) this.queue.push([t += (1 + this.rnd()) * Math.min(1.3, 34 / this.pending), () => this.spawn(k, 1)]); 
    this.say(`NOCHE ${n}: ${w.map(([k, c]) => c + ' ' + FOENAME[k]).join(', ')}`, true); this.ev.push(['wave', n, n % 5 === 0]);
  }

  // ---------- bucle ----------
  tick(dt) {
    if (this.over === 'lose') { this.phys.step(dt); this.reclaim(); return; }
    const was = this.isNight; if (!(was && this.t > .985 && this.foes.length)) { this.time += dt; this.late = 0; } else if ((this.late += dt) > 120) { this.foes = []; this.say('Los últimos atacantes se retiran.'); } // el amanecer espera el final del combate, hasta 2 minutos
    if (!was && this.isNight) this.wave(); if (was && !this.isNight) this.dawn();
    for (const q of this.queue) q[0] -= dt; const due = this.queue.filter(q => q[0] <= 0); if (due.length) { this.queue = this.queue.filter(q => q[0] > 0); due.forEach(q => q[1]()); }
    this.phys.step(dt); for (const b of this.phys.bodies) if (b.fuse && (b.fuse -= dt) <= 0) { b.dead = true; this.detonate(b); } this.phys.bodies = this.phys.bodies.filter(b => !b.dead); this.reclaim();
    if ((this.navT -= dt) <= 0) { this.navT = .4; if (this.world.navDirty) { this.world.nav(this.gates); this.reflow(); } else if (this.heatNew) this.reflow(); }
    this.pulse = Math.min(100, this.pulse + dt * (this.tech.over ? 5 : 2.5)); for (const s of this.shields) s.t -= dt; this.shields = this.shields.filter(s => s.t > 0);
    this.economy(dt); for (const u of this.crew) this.live(u, dt); for (const f of this.foes) this.fight(f, dt); this.defend(dt); this.fly(dt); this.shoot(dt); this.burn(dt); this.spread(dt); this.soc.tick(dt);
    if (this.foes.some(f => f.dead)) this.foes = this.foes.filter(f => !f.dead); if (this.crew.some(f => f.dead)) this.crew = this.crew.filter(f => !f.dead); this.drones = this.drones.filter(f => !f.dead);
    const m = MISSIONS[this.mission]; if (m && m[1](this)) { this.mission++; this.res.scrap += 12; this.res.chips += 1; this.ev.push(['mission', m[0]]); this.say('Misión cumplida: +12 chatarra, +1 chip.'); }
    for (const k in this.res) this.res[k] = Math.max(0, Math.min(999, this.res[k]));
  }
  reflow() { const core = [...this.b.values()].find(b => b.type === 'core'); if (!core) return; const g = []; for (let x = core.x - 2; x <= core.x + core.w; x += 2) for (let z = core.z - 2; z <= core.z + core.d; z += 2) g.push(cellOf(x, z)); for (const b of this.b.values()) if (b.type === 'decoy' && b.done) g.push(cellOf(b.cx, b.cz)); this.heatNew = false; this.world.flow(g, this.heat); }
  burn(dt) { // zonas: fuego, hielo y agujero negro
    for (const q of this.zones) { q.t -= dt; if (q.k === 'fire') for (const f of this.foes) if (!f.fly && hyp(f.x - q.x, f.z - q.z) < q.r) { this.hurt(f, 15 * dt); f.flash = 0; }
      if (q.k === 'hole') { for (const f of this.foes) { const d = hyp(f.x - q.x, f.z - q.z); if (d < q.r && !f.boss && !f.held) f.air = [(q.x - f.x) * 3, (q.y + 2 - f.y) * 4, (q.z - f.z) * 3]; } for (const b of this.phys.bodies) { const d = hyp(b.p[0] - q.x, b.p[2] - q.z); if (d < q.r && !b.held) { this.phys.wake(b); b.v = [(q.x - b.p[0]) * 3, (q.y + 3 - b.p[1]) * 4, (q.z - b.p[2]) * 3]; } } if (q.t <= 0) this.blast(q.x, q.y, q.z, 7.5, 150, { mine: true }); } }
    this.zones = this.zones.filter(q => q.t > 0);
  }
  dawn() {
    for (let i = 0; i < this.heat.length; i++) this.heat[i] *= .6; for (const u of this.crew) { this.soc.feel(u, 6); if (this.rnd() < .4) this.soc.bark(u, 'dawn'); }
    this.night++; this.say(`Amanece. Noches sobrevividas: ${this.night}.`, true); this.ev.push(['dawn', this.night]); if (this.night === WIN && !this.over) { this.over = 'win'; this.ev.push(['over', 'win']); this.say('¡La ciudad vuelve a tener dueños! Podés seguir jugando.', true); }
    if (this.has('antenna') && this.res.food > 10) this.join(1 + (this.rnd() < .5)); else if (this.crew.length < 5) this.join(5 - this.crew.length);
    this.event = EVENTS[this.rnd() * EVENTS.length | 0]; this.ev.push(['event']);
  }
  choose(k) { const e = this.event; if (!e) return; const ok = e[k][1](this); if (ok === false) { this.ev.push(['deny', 'No alcanza']); return; } this.event = null; }
  research(k) { const t = TECH[k]; if (this.tech[k]) return; if (this.res.chips < t.cost) { this.ev.push(['deny', `Faltan ${Math.ceil(t.cost - this.res.chips)} chips`]); return; } this.res.chips -= t.cost; this.tech[k] = 1; if (k === 'cyber') for (const u of this.crew) { u.max *= 1.6; u.hp = u.max; } this.census(); this.say(`Tecnología: ${t.name}.`); this.ev.push(['tech']); }
  economy(dt) {
    const h = this.tech.hydro ? 1.6 : 1, r = this.res, n = this.crew.length, thirsty = r.water <= 0; r.food -= n * .018 * dt; r.water -= n * .014 * dt;
    for (const b of this.b.values()) b.staff = 0; for (const u of this.crew) if (u.act === 'work') { const b = this.b.get(u.post); if (b) b.staff += (b.type === 'farm' ? u.mod.farm : b.type === 'lab' ? u.mod.lab : b.type === 'workshop' ? u.mod.build : 1) || 1; }
    for (const b of this.b.values()) { if (!b.done) continue; const c = B[b.type], e = (c.power < 0 ? this.pf : 1) * (b.alive / b.vox.length); b.eff = e * (c.jobs ? Math.min(1.8, b.staff) : 1);
      if (b.type === 'farm' && !thirsty) { r.food += .17 * b.eff * h * dt; r.water -= .035 * b.eff * dt; } else if (b.type === 'water') r.water += .2 * b.eff * h * dt; else if (b.type === 'workshop') r.scrap += .22 * b.eff * dt; else if (b.type === 'lab') r.chips += .045 * b.eff * dt; else if (b.type === 'clinic') for (const u of this.crew) u.hp = Math.min(u.max, u.hp + .9 * b.eff * dt);
      if (this.tech.nano && b.alive < b.vox.length && this.rnd() < dt * 3) this.buildUp(b, 1); }
    if (r.food <= 0 || r.water <= 0) { for (const u of this.crew) this.hurt(u, dt * .55), u.flash = 0; this.warnT = (this.warnT || 0) - dt; if (this.warnT <= 0) { this.warnT = 25; this.say(r.food <= 0 ? 'No hay comida: la gente se debilita.' : 'No hay agua: la gente se debilita.', true); } }
    if (this.pf < 1) { this.lowT = (this.lowT || 0) - dt; if (this.lowT <= 0) { this.lowT = 40; this.say('Falta energía: construí un Reactor.'); } }
  }
  fall(u, dt) { // en el aire: lanzado, empujado o recién soltado
    u.x += u.air[0] * dt; u.y += u.air[1] * dt; u.z += u.air[2] * dt; u.air[1] -= 62 * dt; u.spin = (u.spin || 0) + (u.soft ? 0 : dt * 9);
    if (u.x < 1 || u.z < 1 || u.x > W - 1 || u.z > D - 1) { if (u.y < -14 || u.y < G - 6) { if (u.foe) this.hurt(u, 999); else { u.x = 48; u.z = 60; u.y = this.world.ground(48, 60); u.air = null; } } return; }
    const g = this.world.top(u.x, u.z), v = -u.air[1] + hyp(u.air[0], u.air[2]) * .6; const wall = this.world.get(u.x | 0, u.y + 1 | 0, u.z | 0);
    if (u.y <= g && u.air[1] < 0 && u.y > g - 4 || (wall && v > 22)) { if (v > 22 && !u.soft) { this.hurt(u, (v - 18) * 1.6); this.ev.push(['splat', u.x, u.y, u.z]); if (v > 40) { this.lose(this.world.carve(u.x, u.y + 1, u.z, 2.4, { chance: .7, keep: this.owned, ground: false })); this.reclaim(); } } if (wall) { u.air[0] *= -.2; u.air[2] *= -.2; } if (u.y <= g) { u.y = g; u.air = null; u.spin = 0; u.soft = false; u.path = []; if (u.fly) u.y = g + 1; } }
    if (u.y < 0) { u.y = this.world.top(u.x, u.z); u.air = null; u.spin = 0; }
  }
  step(u, tx, tz, sp, dt) { const dx = tx - u.x, dz = tz - u.z, d = hyp(dx, dz); if (d < .05) return true; u.dir = Math.atan2(dx, dz); const s = Math.min(d, sp * dt); u.x += dx / d * s; u.z += dz / d * s; const h = this.world.hgt[cellOf(u.x, u.z)] || G; u.y += (h - u.y) * Math.min(1, dt * 12); u.move = true; return d - s < .35; }
  follow(u, sp, dt) { if (!u.path.length) return true; const c = u.path[0]; if (this.world.pass[c] === 1 || this.world.pass[c] === 2) { u.path = []; return true; } if (this.step(u, c % NW * 2 + 1, (c / NW | 0) * 2 + 1, sp, dt)) u.path.shift(); return !u.path.length; }
  route(u, x, z, near) { let c = cellOf(u.x, u.z); if (this.world.pass[c] === 1 || this.world.pass[c] === 2) { const e = this.world.pass.reduce((b, p, i) => { if (p === 1 || p === 2) return b; const d = hyp(i % NW * 2 + 1 - u.x, (i / NW | 0) * 2 + 1 - u.z); return d < b[0] ? [d, i] : b; }, [1e9, c]); u.x = e[1] % NW * 2 + 1; u.z = (e[1] / NW | 0) * 2 + 1; c = e[1]; } const p = this.world.path(c, k => Math.max(Math.abs(k % NW * 2 + 1 - x), Math.abs((k / NW | 0) * 2 + 1 - z)) <= near); if (p) u.path = p; return !!p; }
  live(u, dt) {
    u.move = false; u.flash = Math.max(0, (u.flash || 0) - dt); u.cd -= dt; if (u.held) return; if (u.air) return this.fall(u, dt);
    const sp = 9 * (u.mod.speed || 1) * (this.tech.cyber ? 1.4 : 1); let foe = null, fd = 99, fs = 1e9; const m = u.mind, eye = u.merc ? 24 : 16; for (const f of this.foes) { const d = hyp(f.x - u.x, f.z - u.z), s = d + f.hp * .06; if (d < eye && s < fs) { fs = s; fd = d; foe = f; } } // coinciden en rematar al más débil y cercano
    if (foe && !u.merc && u.hp < u.max * (.75 - m.brave * .6)) { this.soc.bark(u, 'flee'); m.why = 'Me retiré para no morir.'; u.post = 0; u.act = 'idle'; if (!u.path.length) { const h = [...this.b.values()].find(b => b.type === 'clinic' && b.done), [x, z] = h ? [h.cx, h.cz] : this.corePos(); this.route(u, x, z, 5); } if (u.path.length) { this.follow(u, sp * 1.15, dt); if (u.cd <= 0 && fd < 9) { u.cd = 1.3; this.fire(u, foe, 4, 'ally'); } return; } }
    if (foe && u.act !== 'work') { this.soc.bark(u, 'foe', {}, 14); m.why = 'Hay que defender el Núcleo.'; u.dir = Math.atan2(foe.x - u.x, foe.z - u.z); if (u.cd <= 0) { u.cd = .9; this.fire(u, foe, 5 * (u.mod.aim || 1), 'ally'); } if (fd < 6 && !u.merc) { const b = this.corePos(); this.step(u, u.x + (b[0] - u.x) * .2 + (u.x - foe.x) * .4, u.z + (b[1] - u.z) * .2 + (u.z - foe.z) * .4, sp * .7, dt); u.x = Math.min(93, Math.max(2, u.x)); u.z = Math.min(93, Math.max(2, u.z)); u.path = []; } return; }
    if (u.merc) { if (!this.follow(u, sp * .6, dt)) return; if ((u.think -= dt) <= 0) { u.think = 3 + this.rnd() * 3; const a = this.rnd() * 6.3, [x, z] = this.corePos(); this.route(u, x + Math.cos(a) * 15, z + Math.sin(a) * 15, 2); } return; }
    if (u.talk && u.act === 'idle') { const o = u.talk.a === u ? u.talk.b : u.talk.a; u.path = []; u.dir = Math.atan2(o.x - u.x, o.z - u.z); return; }
    if (u.path.length) { this.follow(u, sp * (m.mood > 70 ? 1.1 : m.mood < 30 ? .8 : 1), dt); return; }
    if (u.act === 'rest') { u.hp = Math.min(u.max, u.hp + dt * 1.2); if (m.energy > 92 && u.hp > u.max * .7) { u.act = 'idle'; u.think = 0; } return; }
    if (u.act === 'aid') { const o = this.crew.find(c => c.id === u.aid); if (!o || o.hp > o.max * .8 || hyp(o.x - u.x, o.z - u.z) > 7) { u.act = 'idle'; return; } u.dir = Math.atan2(o.x - u.x, o.z - u.z); this.soc.bark(u, 'aid', { n: o.name }, 12); o.hp = Math.min(o.max, o.hp + dt * 7); this.soc.rel(o, u, dt * 4); if (this.rnd() < dt * 3) this.ev.push(['weld', [o.x, o.y + 3, o.z]]); return; }
    const b = this.b.get(u.post);
    if (u.act === 'work') { if (!b || !b.done) { u.act = 'idle'; u.post = 0; return; } u.dir = Math.atan2(b.cx - u.x, b.cz - u.z); return; }
    if (u.act === 'build') { if (!b || (b.done && b.alive >= b.vox.length)) { u.act = 'idle'; u.post = 0; u.think = 0; u.fixed = false; return; } u.dir = Math.atan2(b.cx - u.x, b.cz - u.z); u.acc = (u.acc || 0) + dt * 13 * (u.mod.build || 1); if (u.acc >= 1) { if (b.done) { if (this.res.scrap < .1) { u.act = 'idle'; u.post = 0; return; } this.res.scrap -= .06 * (u.acc | 0); } this.buildUp(b, u.acc | 0); if (b.alive >= b.vox.length) this.buildUp(b, 1); u.acc %= 1; } return; }
    if (u.act === 'scav') { const w = this.world, [x, z] = u.spot, y = w.top(x, z) - 1; if (y < G || w.own[idx(x, y, z)] !== RUIN || !this.near(u, x, z, 5)) { u.act = 'idle'; u.think = 0; return; } u.dir = Math.atan2(x - u.x, z - u.z); u.acc = (u.acc || 0) + dt * 1.5 * (u.mod.scav || 1); if (u.acc >= 1) { u.acc = 0; const m = w.get(x, y, z); w.set(x, y, z, AIR); this.res.scrap += .4; this.ev.push(['chip', x, y, z, m]); w.unsupported([[x, y, z]]); this.reclaim(); } return; }
    if ((u.think -= dt) > 0) return; u.think = .6 + this.rnd() * .6; this.pick(u);
  }
  spread(dt) { for (const l of [this.crew, this.foes]) for (let i = 0; i < l.length; i++) for (let k = i + 1; k < l.length; k++) { const a = l[i], b = l[k]; if (a.air || b.air || a.held || b.held || !a.fly !== !b.fly) continue; const dx = a.x - b.x, dz = a.z - b.z, d = hyp(dx, dz), m = a.r + b.r; if (d >= m) continue; const f = (m - d) * Math.min(1, dt * 5) / 2, ux = d > .01 ? dx / d : Math.cos(a.id), uz = d > .01 ? dz / d : Math.sin(a.id); for (const [u, s] of [[a, 1], [b, -1]]) { const x = u.x + ux * f * s, z = u.z + uz * f * s; if (x > 1 && z > 1 && x < W - 1 && z < D - 1 && this.world.pass[cellOf(x, z)] === 0 && Math.abs(this.world.hgt[cellOf(x, z)] - u.y) < 3) { u.x = x; u.z = z; } } } }
  near(u, x, z, d) { return Math.max(Math.abs(u.x - x), Math.abs(u.z - z)) <= d; }
  corePos() { for (const b of this.b.values()) if (b.type === 'core') return [b.cx, b.cz + 9]; return [48, 57]; }
  pick(u) { // elegir trabajo: puesto asignado a mano, obras, puestos libres, chatarra
    const count = id => this.crew.reduce((n, c) => n + (c !== u && c.post === id), 0), go = (b, act) => { if (!this.route(u, b.cx, b.cz, Math.max(b.w, b.d) / 2 + 2.5)) return false; u.post = b.id; u.act = act; return true; };
    const fix = this.b.get(u.post); if (u.fixed && fix) { if (go(fix, fix.done && fix.alive >= fix.vox.length && B[fix.type].jobs ? 'work' : 'build')) return; } u.fixed = false; u.post = 0;
    const m = u.mind, why = s => { m.why = s; }; // decide según lo que siente y lo que hace falta
    const hurt = !this.foes.length && m.nature !== 'gruñón' && this.crew.find(o => o !== u && !o.dead && o.hp < o.max * .5 && hyp(o.x - u.x, o.z - u.z) < 30 && !this.crew.some(c => c.act === 'aid' && c.aid === o.id)); if (hurt && this.route(u, hurt.x, hurt.z, 2.5)) { u.act = 'aid'; u.aid = hurt.id; return why(`${hurt.name} necesita ayuda.`); }
    const place = t => [...this.b.values()].find(b => b.type === t && b.done); if (u.hp < u.max * .45 || m.energy < 14) { const b = (u.hp < u.max * .45 && place('clinic')) || place('shelter'); if (!b) { u.act = 'rest'; return why('No doy más. Descanso acá mismo.'); } if (go(b, 'rest')) { u.post = 0; return why(u.hp < u.max * .45 ? 'Me duele todo. Necesito curarme.' : 'Estoy sin fuerzas. Voy a dormir un rato.'); } }
    if (m.social < 22 && !this.isNight && this.crew.length > 1) { const b = place('cantina'), o = this.crew.filter(c => c !== u && !c.held && !c.merc).sort((a, c) => (m.rel[c.id] || 0) - (m.rel[a.id] || 0))[0]; if (b ? go(b, 'idle') : o && this.route(u, o.x, o.z, 3)) { u.post = 0; m.cool = Math.min(m.cool, 1); u.think = 4; m.social += 12; return why(b ? 'Necesito charlar con alguien. Voy a la cantina.' : `Quiero hablar con ${o.name}.`); } }
    let best = null, bs = 1e9; for (const b of this.b.values()) { const need = !b.done || b.alive < b.vox.length * .97; if (!need || count(b.id) >= (b.type === 'wall' ? 1 : 3) || (b.done && this.res.scrap < 1)) continue; const s = hyp(b.cx - u.x, b.cz - u.z) + (b.done ? 30 : 0); if (s < bs) { bs = s; best = b; } } if (best && go(best, 'build')) return why(`${best.done ? 'Reparo' : 'Construyo'}: ${B[best.type].name}.`);
    const urge = { farm: 40 / (this.res.food + 5) + (u.mod.farm || 0), workshop: 45 / (this.res.scrap + 10) + (u.mod.build || 0) * .6, lab: .5 + (u.mod.lab || 0) }, REASON = { farm: this.res.food < 25 ? 'Queda poca comida. Voy al huerto.' : 'El huerto me calma.', workshop: 'Hace falta chatarra. Voy al taller.', lab: 'Quiero entender cómo funciona todo esto.' };
    for (const t of Object.keys(urge).sort((a, b) => urge[b] - urge[a])) for (const b of this.b.values()) if (b.type === t && b.done && count(b.id) < B[t].jobs && go(b, 'work')) return why(REASON[t]);
    if (this.res.scrap < 400 && !this.isNight) for (let k = 0; k < 5; k++) { const x = 2 + (this.rnd() * 92 | 0), z = 2 + (this.rnd() * 92 | 0), y = this.world.top(x, z) - 1; if (y < G || y > G + 18 || this.world.own[idx(x, y, z)] !== RUIN || hyp(x - u.x, z - u.z) > 45) continue; if (this.route(u, x, z, 4)) { u.act = 'scav'; u.spot = [x, z]; return why('Salgo a buscar chatarra en las ruinas.'); } }
    const [x, z] = this.corePos(); why(this.isNight ? 'Vigilo. No me gusta la oscuridad.' : `No hay tarea. Pienso en ${m.wish}.`); this.route(u, x + this.rnd() * 14 - 7, z + this.rnd() * 8 - 2, 1.5); u.think = 2 + this.rnd() * 3;
  }

  // ---------- combate ----------
  fire(from, to, dmg, side, o = {}) { const y = from.y + (from.fly ? 0 : from.boss ? 11 : 4); this.shells.push({ x: from.x, y: o.y ?? y, z: from.z, to, dmg: side === 'ally' && this.tech.ballistics ? dmg * 1.4 : dmg, side, sp: o.sp || 85, carve: o.carve || 0, lob: o.lob, missile: o.missile, t: 0, d0: 0 }); this.ev.push(['shot', from.x, o.y ?? y, from.z, side, o.missile ? 'missile' : o.lob ? 'mortar' : from.boss ? 'laser' : 'gun']); }
  shoot(dt) {
    for (const s of this.shells) { const T = s.to; s.t += dt; if (T.dead && !T.pt) T.pt = [T.x, T.y + 2, T.z]; const tx = T.pt ? T.pt[0] : T.x, ty = T.pt ? T.pt[1] : T.y + (T.fly ? 0 : T.boss ? 8 : 2.5), tz = T.pt ? T.pt[2] : T.z, dx = tx - s.x, dy = ty - s.y, dz = tz - s.z, d = hyp(dx, dy, dz), m = s.sp * dt; s.d0 ||= d; s.arc = s.lob || s.missile === 3.4 ? Math.sin(Math.min(1, Math.max(0, 1 - d / s.d0)) * Math.PI) * 16 : 0; s.dir = [dx / d, dy / d, dz / d];
      const dome = s.side === 'foe' && this.shields.find(q => hyp(q.x - s.x, q.y - s.y, q.z - s.z) < q.r); if (dome) { s.dead = true; this.ev.push(['spark', s.x, s.y, s.z]); continue; }
      if (d <= m || s.t > 4) { s.dead = true; if (s.missile) this.blast(tx, ty, tz, s.missile, s.dmg, { mine: true, soft: s.missile < 4 }); else if (s.lob) this.blast(tx, ty, tz, 3.6, s.dmg, { soft: true, mine: true }); else if (T.pt && !T.hp) this.damageAt(...T.pt, s.dmg, s.carve); else { this.hurt(T, s.dmg); this.ev.push(['spark', tx, ty, tz]); } } else { s.x += dx / d * m; s.y += dy / d * m; s.z += dz / d * m; } }
    this.shells = this.shells.filter(s => !s.dead);
  }
  damageAt(x, y, z, dmg, r = 0) { if (r) return this.blast(x, y, z, r, dmg, { soft: true }); const n = this.world.carve(x, y, z, 1.1 + dmg * .035, { chance: this.tech.plating ? .3 : .6, keep: o => !this.owned(o) || this.shielded(x, y, z, o), ground: false }); this.lose(n); this.reclaim(); this.ev.push(['bite', x, y, z, n]); }
  nearest(u, list, max) { let b = null, m = max; for (const o of list) { if (o.dead || o.held) continue; const d = hyp(o.x - u.x, o.z - u.z); if (d < m) { m = d; b = o; } } return b; }
  wallPoint(b, u) { // vóxel vivo del edificio más cercano al atacante
    let best = null, m = 1e9; for (let k = 0; k < 40; k++) { const v = b.vox[this.rnd() * b.vox.length | 0]; if (this.world.own[idx(v[0], v[1], v[2])] !== b.id) continue; const d = hyp(v[0] - u.x, (v[1] - u.y - 3) * .6, v[2] - u.z); if (d < m) { m = d; best = v; } } return best && [best[0] + .5, best[1] + .5, best[2] + .5]; }
  fight(f, dt) {
    f.move = false; f.flash = Math.max(0, (f.flash || 0) - dt); if (f.held) return; if (f.air) return this.fall(f, dt); if (f.stun > 0) { f.stun -= dt; return; } if (f.slow > 0) { f.slow -= dt; dt *= .3; } f.cd -= dt; f.hitT = Math.max(0, (f.hitT || 0) - dt);
    if ((f.kind === 'scav' || f.kind === 'gunner') && f.hp < f.max * .35 && !f.ran && this.foes.length > 2) { f.ran = true; f.back = 3.5; this.soc.enemy(f, 'back'); } // se repliega una vez, se cura un poco y vuelve
    if (f.back > 0) { f.back -= dt; f.hp = Math.min(f.max * .6, f.hp + dt * 4); const a = Math.atan2(f.x - 48, f.z - 48), x = f.x + Math.sin(a) * 4, z = f.z + Math.cos(a) * 4; if (x > 2 && z > 2 && x < W - 2 && z < D - 2 && this.world.pass[cellOf(x, z)] === 0) this.step(f, x, z, f.speed * 1.2, dt); return; }
    if (this.rnd() < dt * .05) this.soc.enemy(f, f.kind);
    if (f.kind !== 'drone') for (const b of this.b.values()) if (b.type === 'mine' && b.done && hyp(b.cx - f.x, b.cz - f.z) < 2.6) { this.collapse(b); this.blast(b.cx, b.y + 1, b.cz, 4, 75, { soft: true, mine: true }); return; }
    const melee = !f.shot; let prey = this.nearest(f, [...this.crew, ...this.drones.filter(d => f.shot || !d.fly)], f.reach + (f.shot ? 0 : 5)); if (f.kind === 'hound') { let s = 1e9; for (const c of this.crew) { const d = hyp(c.x - f.x, c.z - f.z); if (d < 13 && !c.held && d + c.hp * .25 < s) { s = d + c.hp * .25; prey = c; } } } // los sabuesos buscan al herido
    if (f.kind === 'gunner' && prey && hyp(prey.x - f.x, prey.z - f.z) < 7) { const a = Math.atan2(f.x - prey.x, f.z - prey.z), x = f.x + Math.sin(a) * 3, z = f.z + Math.cos(a) * 3; if (x > 2 && z > 2 && x < W - 2 && z < D - 2 && this.world.pass[cellOf(x, z)] === 0) this.step(f, x, z, f.speed * .8, dt); } // el pistolero mantiene distancia
    if (prey) { f.dir = Math.atan2(prey.x - f.x, prey.z - f.z); const d = hyp(prey.x - f.x, prey.z - f.z); if (d < f.reach) { if (f.cd <= 0) { f.cd = f.rate; f.hitT = .3; if (melee) { this.hurt(prey, f.dmg); this.ev.push(['bite', prey.x, prey.y + 3, prey.z, []]); } else this.fire(f, f.boss ? { pt: [prey.x, prey.y + 2, prey.z] } : prey, f.dmg, 'foe', { carve: f.carve }); } if (!f.boss) return; } else if (!f.fly && this.world.pass[cellOf(f.x + Math.sin(f.dir) * 2, f.z + Math.cos(f.dir) * 2)] === 0) { this.step(f, prey.x, prey.z, f.speed, dt); return; } }
    let tb = null, bd = f.reach + 1.5; for (const b of this.b.values()) { if (b.type === 'mine' || !b.alive) continue; const d = hyp(Math.max(b.x - f.x, 0, f.x - b.x - b.w), Math.max(b.z - f.z, 0, f.z - b.z - b.d)) + (b.type === 'wall' && f.shot ? 8 : 0); if (d < bd) { bd = d; tb = b; } }
    if (tb && f.cd <= 0 && (!prey || f.boss)) { const p = this.wallPoint(tb, f); if (p) { f.cd = f.rate; f.hitT = .3; f.dir = Math.atan2(p[0] - f.x, p[2] - f.z); if (melee) this.damageAt(...p, f.dmg, f.carve); else this.fire(f, { pt: p }, f.dmg, 'foe', { carve: f.carve }); } }
    if (f.fly) { const [x, z] = [48, 48], a = f.look + this.time * .4; if (!tb || bd > f.reach - 4) this.step(f, x + Math.cos(a) * 12, z + Math.sin(a) * 12, f.speed, dt); f.y += (this.world.top(f.x, f.z) + 7 - f.y) * Math.min(1, dt * 2); f.y = Math.max(f.y, G + 9); return; }
    if (tb && bd < (f.shot ? f.reach * .7 : 2.2)) return; // en posición de ataque
    const c = cellOf(f.x, f.z), x = c % NW, z = c / NW | 0, F = this.world.field; let n = c, q = F[c]; for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) { const X = x + a, Z = z + b; if (X < 0 || Z < 0 || X >= NW || Z >= ND) continue; if (a && b && (this.world.pass[X + z * NW] || this.world.pass[x + Z * NW])) continue; const k = X + Z * NW, v = F[k] + (a && b ? .4 : 0); if (v < q) { q = v; n = k; } }
    if (n === c) return; const p = this.world.pass[n];
    if (p && f.cd <= 0) { f.cd = f.rate; f.hitT = .3; const px = n % NW * 2 + 1, pz = (n / NW | 0) * 2 + 1, b = this.b.get(this.world.bid[n]); if (b) { const w = this.wallPoint(b, f); if (w) this.damageAt(...w, f.dmg * 1.3, f.carve); } else { this.world.carve(px, f.y + 3, pz, 3, { keep: this.owned, ground: false }); this.reclaim(); this.ev.push(['bite', px, f.y + 3, pz, []]); } return; }
    if (p === 3 && !this.b.has(this.world.bid[n])) { this.world.navDirty = true; } if (p) return;
    this.step(f, (n % NW) * 2 + 1 + (f.look % 7 - 3) * .15, (n / NW | 0) * 2 + 1 + (f.look % 5 - 2) * .2, f.speed, dt);
  }
  defend(dt) {
    for (const b of this.b.values()) { const c = B[b.type]; if (!c.range || !b.done) continue; b.glow = Math.max(0, b.glow - dt * 4); b.cd -= dt * this.pf * (b.alive / b.vox.length); const o = { x: b.cx, z: b.cz, y: b.y + 5 }; const t = this.nearest(o, this.foes, c.range); if (!t) { b.yaw += dt * .4; continue; }
      const want = Math.atan2(t.x - b.cx, t.z - b.cz); b.yaw += Math.atan2(Math.sin(want - b.yaw), Math.cos(want - b.yaw)) * Math.min(1, dt * 9); if (b.cd > 0) continue; b.glow = 1;
      if (b.type === 'turret') { b.cd = .32; this.fire(o, t, 7, 'ally', { y: b.y + 6 }); } else if (b.type === 'silo') { b.cd = 5; const L = this.foes.filter(f => hyp(f.x - b.cx, f.z - b.cz) < c.range).sort((p, q) => q.hp - p.hp); for (let i = 0; i < 2; i++) this.fire({ x: b.cx + (i ? 2 : -2), z: b.cz, y: b.y }, L[i % L.length], 48, 'ally', { y: b.y + 8, sp: 46, missile: 3.4 }); } else if (b.type === 'flamer') { b.cd = .12; this.ev.push(['flame', b.cx, b.y + 5, b.cz, b.yaw]); for (const f of this.foes) { const a = Math.atan2(f.x - b.cx, f.z - b.cz) - b.yaw; if (hyp(f.x - b.cx, f.z - b.cz) < c.range + 1 && Math.cos(a) > .8) this.hurt(f, 3 * (this.tech.ballistics ? 1.4 : 1)); } } else if (b.type === 'mortar') { if (hyp(t.x - b.cx, t.z - b.cz) < 9) continue; b.cd = 4.2; this.fire(o, { pt: [t.x, t.y + 1, t.z] }, 42, 'ally', { y: b.y + 7, sp: 34, lob: true }); }
      else { b.cd = 1.3; let a = { x: b.cx, y: b.y + 11, z: b.cz }; const done = new Set(); for (let k = 0; k < 4; k++) { const n = this.nearest(a, this.foes.filter(f => !done.has(f)), k ? 9 : c.range); if (!n) break; done.add(n); this.ev.push(['arc', a.x, a.y, a.z, n.x, n.y + 3, n.z]); this.hurt(n, 14 * (this.tech.ballistics ? 1.4 : 1)); a = { x: n.x, y: n.y + 3, z: n.z }; } } }
  }
  fly(dt) { // drones aliados
    const h = [...this.b.values()].filter(b => b.type === 'hangar' && b.done); this.droneT = (this.droneT || 0) - dt; const air = this.drones.filter(d => d.fly).length, K = [...this.b.values()].filter(b => b.type === 'kennel' && b.done), dogs = this.drones.length - air; if (dogs < K.length && this.droneT <= 0) { this.droneT = 9; const b = K[dogs]; this.drones.push({ id: this.nextId++, kind: 'hound', ally: true, x: b.cx, y: b.y, z: b.cz + 4, hp: 120, max: 120, r: 1.3, cd: 0, dir: 0, path: [], think: 0 }); }
    if (air < h.length * 2 && this.droneT <= 0) { this.droneT = 9; const b = h[air >> 1]; this.drones.push({ id: this.nextId++, kind: 'ally', x: b.cx, y: b.y + 6, z: b.cz, hp: 60, max: 60, r: 1, fly: 1, cd: 0, dir: 0, look: this.rnd() * 7, home: b }); }
    for (const d of this.drones) { d.flash = Math.max(0, (d.flash || 0) - dt); d.cd -= dt; if (d.ally) { d.move = false; if (d.air) { this.fall(d, dt); continue; } const f = this.nearest(d, this.foes.filter(q => !q.fly), 34), n = f && hyp(f.x - d.x, f.z - d.z); if (f && n < 3.4) { d.dir = Math.atan2(f.x - d.x, f.z - d.z); if (d.cd <= 0) { d.cd = .5; this.hurt(f, 13); this.ev.push(['bite', f.x, f.y + 2, f.z, []]); } continue; } if ((d.think -= dt) <= 0) { d.think = f ? .6 : 4; const [x, z] = f ? [f.x, f.z] : [this.corePos()[0] + this.rnd() * 24 - 12, this.corePos()[1] + this.rnd() * 14 - 7]; this.route(d, x, z, 1.5); } this.follow(d, f ? 14 : 6, dt); continue; } const f = this.nearest(d, this.foes, 60), a = d.look + this.time * .7, c = f || { x: 48, z: 48 }, R = f ? 8 : 16; const tx = c.x + Math.cos(a) * R, tz = c.z + Math.sin(a) * R; this.step(d, tx, tz, 17, dt); d.y += (this.world.top(d.x, d.z) + 8 - d.y) * Math.min(1, dt * 2.5); if (d.y < 4) d.y = 20; if (f) { d.dir = Math.atan2(f.x - d.x, f.z - d.z); if (d.cd <= 0 && hyp(f.x - d.x, f.z - d.z) < 18) { d.cd = .5; this.fire(d, f, 6, 'ally'); } } }
  }

  // ---------- guardar ----------
  save() {
    const rle = [], m = this.world.m, o = this.world.own; for (let i = 0; i < m.length;) { const v = m[i] | (o[i] === RUIN ? 128 : 0); let n = 1; while (n < 255 && i + n < m.length && (m[i + n] | (o[i + n] === RUIN ? 128 : 0)) === v) n++; rle.push(v, n); i += n; }
    let s = ''; for (let i = 0; i < rle.length; i += 8192) s += String.fromCharCode(...rle.slice(i, i + 8192));
    const pick = (u, ks) => Object.fromEntries(ks.map(k => [k, u[k]]));
    return JSON.stringify({ v: 2, w: btoa(s), res: this.res, tech: this.tech, flags: this.flags, time: this.isNight ? this.time - (this.t - DUSK + .03) * DAYLEN : this.time, night: this.night, mission: this.mission, pulse: this.pulse, over: this.over === 'win' ? 'win' : null, kills: this.kills,
      b: [...this.b.values()].map(b => pick(b, ['type', 'x', 'y', 'z', 'r', 'done', 'id'])), own: [...this.b.values()].map(b => b.vox.map(v => o[idx(v[0], v[1], v[2])] === b.id ? 1 : 0).join('')), crew: this.crew.map(u => pick(u, ['id', 'name', 'trait', 'mod', 'x', 'z', 'hp', 'max', 'look', 'merc', 'mind'])), props: this.phys.bodies.filter(b => b.kind !== 'debris' && !ITEMS[b.kind]).map(b => ({ kind: b.kind, vox: b.vox, p: b.p, q: b.q })) });
  }
  load(str) {
    const s = JSON.parse(str); if (s.v !== 2) throw new Error('partida incompatible'); const a = atob(s.w), w = this.world; let i = 0; for (let k = 0; k < a.length; k += 2) { const v = a.charCodeAt(k), n = a.charCodeAt(k + 1); for (let j = 0; j < n; j++, i++) { w.m[i] = v & 127; w.own[i] = v & 128 ? RUIN : 0; } } if (i !== w.m.length) throw new Error('partida dañada');
    for (const k of ['res', 'tech', 'flags', 'time', 'night', 'mission', 'pulse', 'over', 'kills']) this[k] = s[k];
    s.b.forEach((q, k) => { const p = rotated(q.type, q.r), b = this.register(q.id, q.type, q.x, q.y, q.z, q.r, p.vox.map(v => [q.x + v[0], q.y + v[1], q.z + v[2], v[3]])); b.done = q.done; b.vox.forEach((v, j) => { if (s.own[k][j] === '1') { w.own[idx(v[0], v[1], v[2])] = b.id; b.alive++; } }); this.nextId = Math.max(this.nextId, q.id + 1); });
    for (const c of s.crew) { const u = this.addCrew(c.x, c.z); Object.assign(u, c); this.nextId = Math.max(this.nextId, u.id + 1); } for (const p of s.props) { const b = new Body(p.vox, p.kind); b.p = p.p; b.q = p.q; b.sleep = true; this.phys.add(b); } this.ev.length = 0; this.say('Colonia recuperada.');
  }
}
