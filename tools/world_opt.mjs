import {NodeIO} from '@gltf-transform/core';
import {flatten, join, weld, simplify, prune, dedup} from '@gltf-transform/functions';
import {MeshoptSimplifier} from 'meshoptimizer';
import fs from 'fs';
await MeshoptSimplifier.ready;
const io = new NodeIO();
const args = process.argv.slice(2);
// usage: node world_opt.mjs <in> <out> [ratio] [error]
const [inp, out, ratioS, errS] = args;
const ratio = ratioS ? parseFloat(ratioS) : 1.0;
const err = errS ? parseFloat(errS) : 0.01;
const doc = await io.read(inp);
let tris0 = 0;
for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) tris0 += (p.getIndices()?.getCount() ?? p.getAttribute('POSITION').getCount())/3;
const steps = [flatten(), join({keepNamed: false}), dedup(), prune()];
await doc.transform(...steps);
if (ratio < 1.0) {
  const before = doc.getRoot().listMeshes().map(m => m.listPrimitives().map(p => (p.getIndices()?.getCount() ?? p.getAttribute('POSITION').getCount())/3));
  await doc.transform(weld(), simplify({simplifier: MeshoptSimplifier, ratio, error: err, lockBorder: false}), prune());
}
let tris1 = 0;
for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) tris1 += (p.getIndices()?.getCount() ?? p.getAttribute('POSITION').getCount())/3;
await io.write(out, doc);
console.log(out.split(/[\\/]/).pop(), 'tris', Math.round(tris0), '->', Math.round(tris1), 'nodes', doc.getRoot().listNodes().length, 'meshes', doc.getRoot().listMeshes().length, 'size', Math.round(fs.statSync(out).size/1024)+'KB');
