// node test.mjs — juega varios días sin gráficos y verifica lo importante.
import assert from 'node:assert';
import { Sim, W, D, CABIN, HARVEST, CROP, PLANK, BED, DOOR, ROOF, LOG, AIR, WATER, SOLID, xyz } from './sim.js';
const rng = s => () => (s = (s * 1664525 + 1013904223) >>> 0) / 2 ** 32;
const run = (s, secs) => { for (let i = 0; i < secs * 20; i++) s.tick(.05); };
const count = (s, t) => s.b.reduce((n, q) => n + (q === t), 0);
for (const seed of [1, 2, 3, 4, 5]) {
  const s = new Sim(null, rng(seed)), c = W / 2;
  assert.equal(s.colonists.length, 3);
  const trees = []; s.b.forEach((t, i) => { if (t === LOG) { const [x, y, z] = xyz(i); if (s.get(x, y - 1, z) !== LOG) trees.push([x, y, z]); } });
  trees.sort((a, b) => Math.hypot(a[0] - c, a[2] - c) - Math.hypot(b[0] - c, b[2] - c));
  const n0 = count(s, LOG);
  for (const t of trees.slice(0, 24)) s.order(s.plan(HARVEST, { x: t[0], y: t[1], z: t[2], n: [0, 1, 0], type: LOG }, t[0], t[2]));
  const g = s.surface(c - 5, c - 2) - 1, up = [0, 1, 0];
  s.order(s.plan(CROP, { x: c + 2, y: s.surface(c + 2, c - 4) - 1, z: c - 4, n: up, type: 1 }, c + 5, c - 1));
  s.order(s.plan(CABIN, { x: c - 5, y: g, z: c - 1, n: up, type: 1 }));
  run(s, 230);
  assert(count(s, LOG) < n0, 'talaron');
  assert.equal(count(s, BED), 2, `camas seed ${seed}: faltan ${s.jobs.size} ${JSON.stringify(s.res)}`);
  assert.equal(count(s, DOOR), 2); assert.equal(count(s, ROOF), 25);
  assert(count(s, CROP) > 0);
  const r = new Sim(s.save(), rng(9)); // guardar y cargar
  assert.deepEqual(r.b, s.b); assert.equal(r.colonists.length, s.colonists.length);
  run(s, 240 * 3);
  for (const k in s.res) assert(s.res[k] >= 0, k);
  for (const u of s.colonists) assert(s.stand(...s.cell(u)), 'pisa firme');
  console.log(`seed ${seed}: día ${s.day}, colonos ${s.colonists.length}, pendientes ${s.jobs.size}`, s.res, s.msgs.at(-1));
}
{ // zombis: aparecen de noche, no cruzan puertas, el rayo los mata, el sol los borra
  const s = new Sim(null, rng(7)); s.time = 240 * 1.759; run(s, 2); assert(s.enemies.length > 0);
  const e = s.enemies[0]; assert(s.strike(e.x, e.y, e.z)); assert(!s.strike(e.x, e.y, e.z), 'recarga'); s.tick(.05); assert(!s.enemies.includes(e));
  s.time = 479.9; run(s, 1); assert.equal(s.enemies.length, 0);
  s.colonists = []; s.time = 719.9; run(s, 1); assert.equal(s.colonists.length, 3, 'segunda oportunidad');
}
{ // rayo de selección y modo dios
  const s = new Sim(null, rng(3)); const h = s.raycast([10.5, 40, 10.5], [0, -1, 0]);
  assert(h && h.x === 10 && h.z === 10 && h.n[1] === 1); s.god = true; const w = { ...s.res };
  const cells = s.plan(PLANK, { x: 24, y: s.surface(24, 20) - 1, z: 20, n: [0, 1, 0], type: 1 }, 26, 20); assert.equal(cells.length, 3);
  s.order(cells); assert.equal(count(s, PLANK), 3); assert.deepEqual(s.res, w); assert.equal(s.jobs.size, 0);
}
let t = performance.now(); { const s = new Sim(null, rng(2)); run(s, 60); } console.log('60 s simulados en', Math.round(performance.now() - t), 'ms. TODO OK');
