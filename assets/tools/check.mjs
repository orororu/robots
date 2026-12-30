// Checks the sprite descriptions in assets/ against each other and against
// the texture table. Prints every problem; exits 1 if there are any.
//
//   node assets/tools/check.mjs
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const problems = [];
const bad = (file, msg) => problems.push(`${file}: ${msg}`);
const read = f => JSON.parse(readFileSync(join(root, f), 'utf8'));
const list = d => readdirSync(join(root, d)).filter(n => n.endsWith('.json')).sort().map(n => `${d}/${n}`);

const tex = read('textures.json');
for (const p of tex.pages) if (!existsSync(join(root, p.file))) bad('textures.json', `missing page ${p.file}`);
const isPoint = v => Array.isArray(v) && v.length === 2 && v.every(Number.isFinite);
const isRect = v => Array.isArray(v) && v.length === 4 && v.every(Number.isFinite);
function texture(file, name, nullable = false) {
  if (name === null && nullable) return;
  if (typeof name !== 'string' || !tex.frames[name]) bad(file, `unknown texture ${JSON.stringify(name)}`);
}
const SIZES = ['S', 'M', 'L'];
const ids = new Set();
function uniqueId(file, kind, id, want) {
  if (id !== want) bad(file, `id "${id}" should match the file name "${want}"`);
  if (ids.has(kind + ':' + id)) bad(file, `duplicate id ${id}`);
  ids.add(kind + ':' + id);
}

for (const f of list('chassis')) {
  const c = read(f);
  if (c.schema !== 'robots/chassis@1') bad(f, `schema ${c.schema}`);
  uniqueId(f, 'chassis', c.id, f.split('/')[1].replace('.json', ''));
  if (!isPoint(c.canvas) || !isPoint(c.origin)) bad(f, 'canvas and origin are [x, y]');
  const joints = new Map((c.joints || []).map(j => [j.id, j]));
  const parents = new Set(['hull', ...joints.keys()]);
  for (const j of joints.values()) {
    if (j.id === 'hull') bad(f, 'a joint cannot be called hull');
    if (!parents.has(j.parent) || j.parent === j.id) bad(f, `joint ${j.id}: unknown parent ${j.parent}`);
    if (!isPoint(j.pivot)) bad(f, `joint ${j.id}: pivot is [x, y]`);
    if (j.arc !== null && !(isPoint(j.arc) && j.arc[0] < j.arc[1])) bad(f, `joint ${j.id}: arc is null or [min, max] degrees`);
  }
  const place = (what, x) => {
    if (!parents.has(x.parent)) bad(f, `${what} ${x.id}: unknown parent ${x.parent}`);
    if (x.at !== undefined && !isPoint(x.at)) bad(f, `${what} ${x.id}: at is [x, y]`);
    if (!Number.isFinite(x.z)) bad(f, `${what} ${x.id}: z is a number`);
  };
  for (const l of c.layers || []) { place('layer', l); texture(f, l.texture); }
  const seen = new Set();
  for (const m of c.mounts || []) {
    place('mount', m);
    if (!m.at) bad(f, `mount ${m.id}: needs at`);
    if (!SIZES.includes(m.size)) bad(f, `mount ${m.id}: size is S, M or L`);
    if (seen.has(m.id)) bad(f, `duplicate mount ${m.id}`); seen.add(m.id);
  }
  for (const s of c.sockets || []) {
    place('socket', s);
    if (seen.has(s.id)) bad(f, `duplicate socket ${s.id}`); seen.add(s.id);
  }
  if (c.battery) place('battery', { id: 'battery', ...c.battery });
  const L = c.locomotion;
  if (!L || !['tracks', 'wheels', 'legs', 'hop', 'hover', 'rotors'].includes(L.kind)) bad(f, 'locomotion.kind is tracks, wheels, legs, hop, hover or rotors');
  else if (L.kind === 'tracks') {
    if (!(L.gauge > 0)) bad(f, 'tracks need a gauge');
    const pod = L.pod || {}, t = pod.tread || {};
    texture(f, pod.texture);
    const size = tex.frames[pod.texture]?.size;
    if (!isRect(t.rect)) bad(f, 'pod.tread.rect is [x, y, w, h]');
    else {
      if (size && (t.rect[0] < 0 || t.rect[1] < 0 || t.rect[0] + t.rect[2] > size[0] || t.rect[1] + t.rect[3] > size[1])) bad(f, 'pod.tread.rect must lie inside the pod texture');
      if (!(t.pitch > 0)) bad(f, 'pod.tread.pitch > 0');
      if (t.cell < t.rect[1] || t.cell + t.pitch > t.rect[1] + t.rect[3]) bad(f, 'pod.tread.cell: one whole link must lie inside rect');
    }
    if (!Array.isArray(L.pods) || !L.pods.length) bad(f, 'tracks need pods');
    for (const p of L.pods || []) {
      if (!['left', 'right'].includes(p.side)) bad(f, `pod ${p.id}: side is left or right`);
      if (!isPoint(p.at)) bad(f, `pod ${p.id}: at is [x, y]`);
    }
  }
  else if (L.kind === 'legs') {
    if (!(L.stride > 0)) bad(f, 'legs need a stride (px of travel per walk cycle)');
    if (!(L.gauge > 0)) bad(f, 'legs need a gauge (for stepping while turning on the spot)');
    if (!Array.isArray(L.feet) || !L.feet.length) bad(f, 'legs need feet');
    for (const ft of L.feet || []) {
      texture(f, ft.texture);
      if (!isPoint(ft.travel)) bad(f, `foot ${ft.id}: travel is [x, y]`);
      if (ft.at !== undefined && !isPoint(ft.at)) bad(f, `foot ${ft.id}: at is [x, y]`);
    }
  }
  else if (L.kind === 'hop') {
    if (!(L.stride > 0) || !(L.gauge > 0)) bad(f, 'hop needs a stride and a gauge');
    if (!(L.hop?.duration > 0) || !(L.hop?.height >= 0)) bad(f, 'hop.duration > 0 and hop.height >= 0');
    if (!isPoint(L.air) || !(0 <= L.air[0] && L.air[0] < L.air[1] && L.air[1] <= 1)) bad(f, 'air is [from, to] within 0..1');
    const keys = L.keys || [];
    if (keys.length < 2 || keys[0].t !== 0 || keys[keys.length - 1].t !== 1 || keys.some((k, i) => i && !(k.t > keys[i - 1].t))) bad(f, 'keys run from t 0 to t 1, in order');
    for (const k of keys) for (const n of ['hip', 'shin', 'shift']) if (!Number.isFinite(k[n])) bad(f, `key at t ${k.t}: ${n} is a number`);
    if (!Array.isArray(L.legs) || !L.legs.length) bad(f, 'hop needs legs');
    for (const g of L.legs || []) {
      for (const p of ['hip', 'knee', 'ankle']) if (!isPoint(g[p])) bad(f, `leg ${g.id}: ${p} is [x, y]`);
      for (const p of ['thigh', 'shin', 'foot']) { texture(f, g[p]?.texture); if (!Number.isFinite(g[p]?.z)) bad(f, `leg ${g.id}: ${p}.z is a number`); }
    }
  }
  for (const tier of ['light', 'heavy']) texture(f, c.armor?.[tier] ?? null, true);
}

for (const f of list('weapons')) {
  const w = read(f);
  if (w.schema !== 'robots/weapon@1') bad(f, `schema ${w.schema}`);
  uniqueId(f, 'weapon', w.id, f.split('/')[1].replace('.json', ''));
  if (!SIZES.includes(w.size)) bad(f, 'size is S, M or L');
  texture(f, w.texture, true); texture(f, w.icon, true);
  if (!isPoint(w.anchor)) bad(f, 'anchor is [x, y]');
  if (!Array.isArray(w.muzzles) || !w.muzzles.every(isPoint)) bad(f, 'muzzles is a list of [x, y]');
  if (!w.fire || typeof w.fire.kind !== 'string') bad(f, 'fire.kind is needed');
}

for (const f of list('components')) {
  const c = read(f);
  if (c.schema !== 'robots/component@1') bad(f, `schema ${c.schema}`);
  uniqueId(f, 'component', c.id, f.split('/')[1].replace('.json', ''));
  if (!['module', 'battery', 'armor'].includes(c.kind)) bad(f, 'kind is module, battery or armor');
  texture(f, c.texture, true); texture(f, c.icon, true);
  if (!isPoint(c.anchor)) bad(f, 'anchor is [x, y]');
}

if (problems.length) { console.log(problems.join('\n')); process.exit(1); }
console.log(`ok: ${list('chassis').length} chassis, ${list('weapons').length} weapons, ${list('components').length} components, ${Object.keys(tex.frames).length} textures`);
