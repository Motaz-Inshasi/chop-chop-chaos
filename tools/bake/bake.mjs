// Exports the web game's art and sound for the Godot version.
// Needs: the game served at URL (default http://127.0.0.1:8767/) and a headless Edge/Chrome with
// --remote-debugging-port=9333. Writes godot/assets/sprites/*.png + manifest.json and godot/assets/audio/*.wav.
//   node tools/bake/bake.mjs [art|audio|all] [url]
//   node tools/bake/bake.mjs bullets <weapons.json from dump_weapons.gd> [url]   (adds pb_* sprites to the manifest)
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
const what = process.argv[2] || 'all';
const url = process.argv[what === 'bullets' ? 4 : 3] || 'http://127.0.0.1:8767/?bake=' + Date.now();
const root = new URL('../../godot/assets/', import.meta.url);
const spriteDir = new URL('sprites/', root), audioDir = new URL('audio/', root);
mkdirSync(spriteDir, { recursive: true }); mkdirSync(audioDir, { recursive: true });

const target = await (await fetch('http://127.0.0.1:9333/json/new?about:blank', { method: 'PUT' })).json();
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener('open', r, { once: true }));
let id = 0; const pend = new Map();
ws.addEventListener('message', e => { const m = JSON.parse(e.data); if (pend.has(m.id)) { pend.get(m.id)(m); pend.delete(m.id); } });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async x => {
  const r = await send('Runtime.evaluate', { expression: x, awaitPromise: true, returnByValue: true });
  if (r.result && r.result.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails).slice(0, 600));
  return r.result.result.value;
};
await send('Page.enable');
await send('Page.navigate', { url });
await new Promise(r => setTimeout(r, 4000));
await ev(readFileSync(new URL('./bake_page.js', import.meta.url), 'utf8') + '\n;1');

if (what === 'art' || what === 'all') {
  const t0 = Date.now();
  console.log('drawing', JSON.stringify(await ev('BAKE.art()')));
  const names = await ev('BAKE.names()');
  for (let i = 0; i < names.length; i += 25) {
    const batch = await ev('BAKE.take(' + JSON.stringify(names.slice(i, i + 25)) + ')');
    for (const n in batch) writeFileSync(new URL(n + '.png', spriteDir), Buffer.from(batch[n], 'base64'));
  }
  writeFileSync(new URL('manifest.json', spriteDir), JSON.stringify(await ev('BAKE.manifest()'), null, 1));
  console.log('sprites:', names.length, 'in', ((Date.now() - t0) / 1000).toFixed(1) + 's');
}
if (what === 'bullets') {
  const names = await ev('BAKE.bulletsFor(' + readFileSync(process.argv[3], 'utf8') + ')');
  const batch = await ev('BAKE.take(' + JSON.stringify(names) + ')');
  for (const n in batch) writeFileSync(new URL(n + '.png', spriteDir), Buffer.from(batch[n], 'base64'));
  const manPath = new URL('manifest.json', spriteDir), man = JSON.parse(readFileSync(manPath, 'utf8'));
  Object.assign(man, await ev('BAKE.manifest()'));
  writeFileSync(manPath, JSON.stringify(man, null, 1));
  console.log('bullets:', names.length);
}
if (what === 'audio' || what === 'all') {
  const t0 = Date.now();
  for (const part of ['sfx', 'menu', 'diner', 'pantry', 'grill', 'banquet', 'cabbage', 'sundae', 'chili', 'fromage']) {
    const res = await ev('BAKE.audio(' + JSON.stringify(part) + ')');
    for (const n in res) {
      if (n.endsWith('_meta')) writeFileSync(new URL(n + '.json', audioDir), Buffer.from(res[n], 'base64'));
      else writeFileSync(new URL(n + '.wav', audioDir), Buffer.from(res[n], 'base64'));
    }
    console.log('audio', part, Object.keys(res).length, 'files');
  }
  console.log('audio done in', ((Date.now() - t0) / 1000).toFixed(1) + 's');
}
ws.close();
process.exit(0);
