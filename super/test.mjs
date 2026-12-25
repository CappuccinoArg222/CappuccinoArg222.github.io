// node super/test.mjs — reglas básicas y una campaña entera jugada por un robot, para medir la duración.
import assert from 'node:assert';
import { Sim, DAY, snap } from './src/sim.js';
import { PROD, LIC, FURN, BY, EXP, DEPO, UPG, ROLES, layout, size } from './src/data.js';
const rng = s => () => (s = (s * 1664525 + 1013904223) >>> 0) / 2 ** 32;
assert(PROD.length >= 90 && LIC.length === 17 && new Set(PROD.map(p => p.id)).size === PROD.length);
for (const p of PROD) { const f = Object.values(FURN).find(f => f.keep === p.keep); assert(p.cost > 0 && p.box > 0 && layout(p, f.slots[0]).cap >= 2 && p.h <= .35, p.id); assert(LIC.some(l => l.id === p.lic)); }
{ // reponer, vender, cobrar, guardar
  const s = new Sim(null, rng(3)), g = s.S.furn[1]; assert(s.put(g, 0, 'arroz')); assert(!s.put(g, 0, 'fideos')); assert(!s.put(g, 1, 'leche')); assert.equal(s.stockOf('arroz'), 1);
  for (const f of s.S.furn) if (f.slots) f.slots.forEach((_, k) => assert(s.stand(f, k), 'espacio inicial inalcanzable'));
  for (let k = 0; k < 4; k++) while (s.put(g, k, ['arroz', 'fideos', 'yerba', 'aceite'][k]));
  s.open(); let r; for (let t = 0; t < 6000 && !(r = s.regs[0])._c; t++) s.tick(.05); assert(r._c, 'nadie llegó a la caja'); const m = s.S.money; r._items.forEach((_, i) => s.scan(r, i, 'yo')); const p = r._pay, T = p.total;
  if (p.card) { p.typed = T + 1; assert(s.charge(r)); p.typed = T; } else { p.back = -1; assert(s.charge(r)); p.back = p.due; } assert.equal(s.charge(r), null); assert.equal(s.S.money, m + T);
  s.take(s.S.boxes[0]); const b = new Sim(s.save(), rng(1)); assert.equal(b.S.money, s.S.money); assert(b.S.boxes.every(b => b.at === 'f')); assert(!s.save().includes('"_')); assert.throws(() => new Sim('{"v":9}'));
  assert(s.canPlace('gondola', 4, -.25, 0)); assert(s.canPlace('gondola', 1, -7.75, 0)); const th = s.spawn(); th.st = 'flee'; assert(s.catchThief(th));
}
{ // asalto sin defensa: roban; con defensa: se rechaza y nadie queda trabado
  for (const fight of [0, 1]) { const s = new Sim(null, rng(5)), g = s.S.furn[1]; s.S.lvl = 12; s.S.raidBoss = true; for (let k = 0; k < 4; k++) while (s.put(g, k, ['arroz', 'fideos', 'yerba', 'aceite'][k])); s.open(); const m = s.S.money; s.startRaid(); let n = 0; while (s.raid && n++ < 6000) { s.tick(.05); if (fight && n % 5 === 0) { const f = s.foes.find(f => f.st !== 'down'); if (f) s.hit(f); } } assert(!s.raid, 'el asalto no termina'); if (fight) assert.equal(s.S.st.raids, 1); else assert(s.S.st.stolen > 0 && s.S.money < m); assert(!s.save().includes('"_')); } }
// ---------- robot: un jugador que hace una cosa por vez ----------
const place = (s, k) => { const { W, D } = s.dim, d = FURN[k]; for (const r of d.reg && !d.auto ? [3, 1] : k === 'doble' ? [1, 0] : [0, 1, 3, 2]) for (let z = -D + .25; z < 0; z += .5) for (let x = .25; x < W; x += .5) { const [a, b] = snap(k, r, x, z); if (!s.canPlace(k, a, b, r)) return s.buyFurn(k, a, b, r); } return null; };
export function campaign(seed, days) {
  const s = new Sim(null, rng(seed)), S = s.S; let sec = 0; const log = [];
  s.S.staff.push({ id: 1, role: 'cajero', name: 'robot', lvl: 1, x: 4, z: 1, seed: 1, bot: 1 }, { id: 2, role: 'repositor', name: 'robot', lvl: 1, x: 4, z: 1, seed: 2, bot: 1 }); s.wage = x => x.bot ? 0 : Math.round(ROLES[x.role].wage * (1 + .25 * (x.lvl - 1)));
  const manage = () => { let g = 0; const save = () => Object.values(s.bills()).reduce((a, b) => a + b, 0) + s.products.length * 1500;
    while (g++ < 30) { const left = S.money - save(); if (left < 0) break; const l = LIC[S.lic.length], keeps = {}; for (const p of s.products) keeps[p.keep] = (keeps[p.keep] || 0) + 1; const has = {}; for (const f of S.furn) if (f.slots) has[FURN[f.k].keep] = (has[FURN[f.k].keep] || 0) + f.slots.length;
      let short = Object.keys(keeps).find(k => (has[k] || 0) < keeps[k] * (1 + Math.min(.8, S.lvl / 45))); if (short) { const k = { seco: S.lvl >= 12 ? 'doble' : 'gondola', frio: 'heladera', congelado: 'freezer', fresco: 'verduleria' }[short]; if (FURN[k].cost > left) break; if (place(s, k)) continue; if (!s.expand()) { if (S.lvl >= EXP[S.exp]?.lvl) break; } else continue; }
      if (l && S.lvl >= l.lvl) { if (l.cost < left) { s.buyLic(l.id); continue; } break; }
      const c = Object.keys(ROLES).find(r => S.lvl >= ROLES[r].lvl && S.staff.filter(x => x.role === r && !x.bot).length < Math.min(ROLES[r].max, 1 + Math.floor((S.lvl - ROLES[r].lvl) / 9)) && ROLES[r].hire * 1.5 < left); if (c && s.hire(c)) continue;
      if (s.regs.length < Math.min(6, S.staff.filter(x => x.role === 'cajero').length) && S.lvl >= 5 && 45000 < left && place(s, 'caja')) continue; if (S.furn.filter(f => f.k === 'rack').length < S.lvl / 5 && 9000 < left && place(s, 'rack')) continue;
      if (s.expand()) continue; if (DEPO[S.dep] && s.expandDepo()) continue; const u = Object.keys(UPG).find(u => s.upgCost(u) * 1.5 < left && s.upg(u) < 5 && S.lvl >= UPG[u].lvl + s.upg(u) * 3); if (u && s.buyUpg(u)) continue; const t = S.staff.find(x => x.lvl < 5 && s.trainCost(x) * 2 < left); if (t && s.train(t)) continue; break; } };
  while (S.day <= days && !S.won) { for (const p of s.products) s.setPrice(p.id, s.market(p) * 1.08); s.autoOrder(1.6); for (let i = 0; i < 900; i++) s.tick(.1); sec += 150; // compras, orden y lectura del menú antes de abrir
    s.open(); let g = 0; while (S.phase !== 'closed') { s.tick(.1); sec += .1; if (++g % 1200 === 0) s.autoOrder(1.2); if (g % 300 === 0 && S.dirt[0]) s.cleanDirt(S.dirt[0], 9); if (g % 9 === 0 && s.foes[0]) s.hit(s.foes.find(f => f.st !== 'down') || s.foes[0]); if (g > 12000) throw Error('el día ' + S.day + ' no termina: ' + s.cust.map(c => c.st) + JSON.stringify([s.regs.map(r => [r.x, r.z, r.r, r._man?.id, r._phase, r._q?.length]), S.staff.map(x => [x.id, x.role, x.f, x.x, x.z])])); if (g % 50 === 0) s.ev.length = 0; }
    sec += 60; const r = s.endDay(); s.ev.length = 0; manage(); if (S.day % 10 === 1) log.push(`día ${S.day - 1}: nivel ${S.lvl}, ${S.lic.length} lic, ${S.exp} ampl, ${S.furn.length} muebles, ${S.staff.length - 2} empl, caja $${Math.round(S.money / 100)}, ventas $${Math.round(r.rev / 100)}, neto $${Math.round(r.net / 100)}, ${r.cust} cli, perdidos ${r.lost}, faltan ${r.missing}, rep ${r.rep}, ${(sec / 3600).toFixed(1)} h`); }
  return { s, sec, log }; }
const full = process.argv.includes('--campana'), { s, sec, log } = campaign(7, full ? 260 : 12); console.log(log.join('\n')); if (full) { console.log(s.S.won ? `Campaña completa en ${s.S.day - 1} días y ${(sec / 3600).toFixed(1)} h` : 'No llegó al final'); assert(s.S.won && sec > 30 * 3600); } else assert(s.S.lvl >= 4 && s.S.money > 0);
console.log('Todo bien');
