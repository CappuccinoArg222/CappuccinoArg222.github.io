// node test.mjs — juega partidas enteras sin gráficos y verifica lo importante.
import assert from 'node:assert';
import { Game, B, DAYLEN, FOE } from './src/game.js';
import { PREFAB, Vox, G, RUIN, idx, W, D, H, isGround, STEEL } from './src/vox.js';
const rng = s => () => (s = (s * 1664525 + 1013904223) >>> 0) / 2 ** 32;
for (const [t, p] of Object.entries(PREFAB)) { // cada edificio es de una sola pieza y apoya en el suelo
  const k = new Set(p.vox.map(v => v.slice(0, 3).join())), q = p.vox.filter(v => v[1] === 0).map(v => v.slice(0, 3)), seen = new Set(q.map(v => v.join()));
  for (const v of q) for (const [a, b, c] of [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]]) { const n = [v[0] + a, v[1] + b, v[2] + c], s = n.join(); if (k.has(s) && !seen.has(s)) { seen.add(s); q.push(n); } }
  assert.equal(seen.size, k.size, `${t}: ${k.size - seen.size} vóxeles sueltos`); assert(p.vox.every(v => v[0] >= 0 && v[0] < p.w && v[2] >= 0 && v[2] < p.d), t);
}
{ // derrumbe: cortar la base de una columna suelta lo de arriba
  const v = new Vox(rng(1)); for (let x = 0; x < W; x++) for (let z = 0; z < D; z++) for (let y = 0; y < G; y++) v.set(x, y, z, 1); for (let y = G; y < G + 20; y++) v.set(40, y, 40, STEEL, RUIN); v.carve(40.5, G + 3, 40.5, 1.2); assert(v.falls.length === 1 && v.falls[0].length > 10);
}
const run = (g, s, dt = .05) => { for (let i = 0; i < s / dt; i++) { g.tick(dt); if (g.event) g.choose('b'); g.ev.length = 0; } };
const plan = [['shelter', 34, 50], ['farm', 56, 40], ['water', 34, 40], ['turret', 52, 32], ['turret', 60, 56], ['gen', 30, 60], ['turret', 34, 34], ['lab', 56, 62], ['workshop', 44, 62], ['antenna', 62, 48], ['tesla', 66, 40], ['mortar', 46, 30], ['clinic', 28, 48], ['shelter', 24, 38], ['hangar', 60, 26], ['farm', 40, 26]];
for (const seed of [1, 2, 3, 4]) {
  const g = new Game(null, rng(seed)), t0 = performance.now(); let k = 0, saved = false; assert.equal(g.crew.length, 5);
  for (let s = 0; s < DAYLEN * 6 && g.over !== 'lose'; s += 2) { run(g, 2); if (k < plan.length && g.canPay(plan[k][0]) && ![...g.b.values()].some(b => !b.done)) { const why = g.blocked(...plan[k], 0); if (why) console.log(plan[k][0], why); g.place(...plan[k]); k++; }
    if (g.pulse > 80 && g.foes.length) { const f = g.foes[0]; if (!f.fly) g.use('orbital', f.x, f.y, f.z); } if (g.res.chips > 12) for (const t of ['ballistics', 'plating', 'hydro']) g.research(t); if (!g.isNight && g.phys.bodies.some(b => b.kind === 'car')) { const b = g.phys.bodies.find(b => b.kind === 'car'); b.held = true; b.p = [48, 30, 48]; g.release({ body: b }, [0, 0, 0]); }
    if (!saved && g.night === 2) { saved = true; const h = new Game(g.save(), rng(5)); assert.deepEqual(h.world.m, g.world.m); assert.equal(h.b.size, g.b.size); assert.equal(h.crew.length, g.crew.length); run(h, 5); }
    for (const b of g.b.values()) { const n = b.vox.reduce((a, v) => a + (g.world.own[idx(v[0], v[1], v[2])] === b.id), 0); assert.equal(n, b.alive, `${b.type} mal contado`); }
    for (const u of [...g.crew, ...g.foes]) assert([u.x, u.y, u.z, u.hp].every(Number.isFinite), u.kind); }
  console.log(`semilla ${seed}: noche ${g.night}, ${g.over || 'viva'}, gente ${g.crew.length}/${g.cap}, bajas enemigas ${g.kills}, edificios ${g.b.size}, energía ${g.power}, misión ${g.mission}`, Object.fromEntries(Object.entries(g.res).map(([k, v]) => [k, v | 0])), Math.round(performance.now() - t0) + ' ms', Math.round(g.save().length / 1024) + ' KB');
}
{ // sin defensa se pierde; con la mano se puede agarrar, lanzar y romper
  const g = new Game(null, rng(9)); g.spawn('scav', 1); const f = g.foes[0]; f.x = 60; f.z = 60; f.y = G; const h = g.grabAt(60, G + 3, 60); assert.equal(h.unit, f); f.y = 40; g.release(h, [60, 10, 0]); run(g, 3); assert(f.dead || f.hp < f.max, 'caída con daño'); assert(g.flags.throw);
  let r; for (let i = 0; i < g.world.m.length && !r; i++) if (g.world.own[i] === RUIN && (i / (W * D) | 0) === G + 4) r = [i % W, G + 4, (i / W | 0) % D]; const t = g.grabAt(...r); assert(t.body && g.flags.tear); t.body.p = [48, 34, 48]; const s0 = g.res.scrap; g.release(t, [0, 0, 0]); assert(g.res.scrap > s0);
  g.pulse = 100; const n = g.world.m.reduce((a, m) => a + (m > 0), 0); g.use('orbital', 81, 20, 38); run(g, 4); assert(g.world.m.reduce((a, m) => a + (m > 0), 0) < n - 80); assert(g.placeWall(30, 64, 40, 64) >= 5);
  const q = new Game(null, rng(3)); q.night = 9; q.crew = []; run(q, DAYLEN * 1.6); assert.equal(q.over, 'lose');
}
{ // una obra sin empezar no traba al enemigo y la noche siempre termina
  const g = new Game(null, rng(2)); g.night = 4; g.time = DAYLEN * .9; g.crew = []; g.res.scrap = 200; g.place('tesla', 66, 40); g.spawn('colossus', 1); Object.assign(g.foes[0], { x: 73, z: 60, y: G }); run(g, 200); assert(g.over === 'lose' || g.night > 4, 'noche eterna');
}
console.log('TODO OK');
